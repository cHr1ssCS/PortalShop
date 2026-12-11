local _, ns = ...

local L = ns.L
local Version = ns.Version

local Sync = ns.addon:NewModule("Sync", "AceEvent-3.0", "AceTimer-3.0", "AceComm-3.0", "AceSerializer-3.0")
ns.Sync = Sync

local PREFIX = "PortalShop"
local PROTOCOL = 1
local SESSION = string.format("%08x", math.random(0, 0x7fffffff))
local CLAIM_TTL = 120
local CLAIM_RESEND = 30
local CLAIM_LIMIT = 10
local CLAIM_WINDOW = 60
local KEY_MAX = 64
local PEER_TTL = 600
local HEARTBEAT = 300
local HELLO_GAP = 10
local JOIN_DELAY = 2
local SETTLE_DELAY = 15
local JITTER = 0.6
local FIRST_WAIT = 1.2
local RANK_MOD = 2147483647
local SUPPLY_PREFIX = "supply:"
local CATCH_UP_GAP = 3600
local REPORT_LIMIT = 5
local REPORT_WINDOW = 60
local RELAY_VERSION = "4.5.0"
local PULL_CHECK = 60
local PULL_PEERS = 3
local PULL_EVERY = 3600
local PULL_WAIT = 120
local ANSWER_GAP = 600
local CHANNEL_NAME_ARG = 4
local CHANNEL_BASE_ARG = 9
local GONE_WAIT = 30
local JOIN_NOTICES = { YOU_JOINED = true, YOU_CHANGED = true }
local ROUTINE_NOTICES = { YOU_JOINED = true, YOU_CHANGED = true, YOU_LEFT = true }
local HIDDEN_EVENTS = {
  "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER",
  "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE",
}

local claims = {}
local sentClaims = {}
local claimCounts = {}
local peers = {}
local answered = {}
local wanted = false
local greeted = false
local helloAt = -HELLO_GAP
local helloCity
local announced = false
local caughtUp = {}
local reportCounts = {}
local relayPeers = {}
local pending = {}
local pulledFrom = {}
local whispered = {}
local goneAt = {}
local wantAnswered = {}
local roundAt = -PULL_EVERY

local PICKUP_CLAIM = "*pickup"

local function city()
  return ns.Portals:Here()
end

function Sync:Owns(channel)
  if type(channel) ~= "string" then return false end
  local name = string.gsub(string.lower(channel), "^%d+%.%s*", "")
  return name == string.lower(ns.SYNC_CHANNEL)
end

function Sync:FromOwnChannel(...)
  return self:Owns(ns.Text((select(CHANNEL_BASE_ARG, ...)))) or self:Owns(ns.Text((select(CHANNEL_NAME_ARG, ...))))
end

local function sentPart(key)
  whispered[key] = GetTime()
end

local function send(distribution, target, priority, kind, ...)
  if ns.AddonMessagesHeld() then return false end
  local text = Sync:Serialize(kind, PROTOCOL, SESSION, ...)
  if distribution == "WHISPER" then
    local key = ns.Key(target)
    sentPart(key)
    Sync:SendCommMessage(PREFIX, text, distribution, target, priority, sentPart, key)
  else
    Sync:SendCommMessage(PREFIX, text, distribution, target, priority)
  end
  return true
end

local function notFound(message)
  message = ns.Text(message)
  local pattern = ns.SystemPattern("ERR_CHAT_PLAYER_NOT_FOUND_S")
  local name = message and pattern and string.match(message, pattern)
  if not name then return nil end
  local key = ns.Key(name)
  local at = whispered[key]
  if at and GetTime() - at <= GONE_WAIT then return key, name end
  return nil
end

local function channelId()
  return wanted and ns.ChannelId(ns.SYNC_CHANNEL) or nil
end

local function hello(distribution, target, open, priority)
  local faction, layer = ns.Faction(), ns.Layer.Current()
  send(distribution, target, priority or "NORMAL", "hello", ns.AddonVersion(), city(), open == true, faction, layer)
end

local function helloChannel()
  local id = channelId()
  if not id then return end
  local open = ns.Session:IsOpen()
  greeted, helloAt, helloCity = true, GetTime(), city()
  hello("CHANNEL", id, open, open and "NORMAL" or "ALERT")
end

local function sweep()
  local now = GetTime()
  for key, claim in pairs(claims) do
    if now - claim.at > CLAIM_TTL then claims[key] = nil end
  end
  for key, at in pairs(whispered) do
    if now - at > GONE_WAIT then whispered[key] = nil end
  end
  for key, at in pairs(goneAt) do
    if now - at > GONE_WAIT then goneAt[key] = nil end
  end
  for key, at in pairs(sentClaims) do
    if now - at > CLAIM_TTL then sentClaims[key] = nil end
  end
  for key, count in pairs(claimCounts) do
    if now - count.since > CLAIM_WINDOW then claimCounts[key] = nil end
  end
  for key, peer in pairs(peers) do
    if now - peer.at > PEER_TTL then peers[key] = nil end
  end
  for key, peer in pairs(relayPeers) do
    if now - peer.at > PEER_TTL then relayPeers[key] = nil end
  end
  for key, at in pairs(wantAnswered) do
    if now - at > ANSWER_GAP then wantAnswered[key] = nil end
  end
end

local function beat()
  sweep()
  helloChannel()
end

local function relays(version)
  if type(version) ~= "string" then return false end
  local parsed = Version.Parse(version)
  return parsed == nil or parsed >= Version.Parse(RELAY_VERSION)
end

local function size(set)
  local total = 0
  for _ in pairs(set) do total = total + 1 end
  return total
end

local function pullCandidates(now)
  local list = {}
  for key, peer in pairs(relayPeers) do
    local fresh = now - peer.at <= PEER_TTL and not pending[key] and not pulledFrom[key]
    if fresh and not ns.Trust.Banned(key) and not ns.Trust.Away(key) then
      list[#list + 1] = { key = key, name = peer.name, trusted = ns.Trust.Trusted(key), days = ns.Trust.Days(key) }
    end
  end
  table.sort(list, function(a, b)
    if a.trusted ~= b.trusted then return a.trusted end
    if a.days ~= b.days then return a.days > b.days end
    return a.key < b.key
  end)
  return list
end

local function pullRound()
  local now = GetTime()
  for key, at in pairs(pending) do
    if now - at > PULL_WAIT then pending[key] = nil end
  end
  if now - roundAt >= PULL_EVERY then
    wipe(pulledFrom)
    roundAt = now
  end
  local asked = size(pulledFrom) + size(pending)
  if asked >= PULL_PEERS then return end
  local list = pullCandidates(now)
  for i = 1, math.min(#list, PULL_PEERS - asked) do
    pending[list[i].key] = now
    send("WHISPER", list[i].name, "NORMAL", "want", ns.db.global.pulled[list[i].key] or 0)
  end
end

local function join()
  if wanted then return end
  wanted = true
  if not channelId() and not ns.JoinHiddenChannel(ns.SYNC_CHANNEL) then
    wanted = false
    return
  end
  Sync:ScheduleTimer(helloChannel, JOIN_DELAY)
  Sync:ScheduleRepeatingTimer(beat, HEARTBEAT)
  Sync:ScheduleRepeatingTimer(pullRound, PULL_CHECK)
end

function Sync:Apply()
  join()
end

function Sync:OnOpenChanged()
  self:Apply()
  if greeted then helloChannel() end
end

local function noteVersion(theirs)
  local mine = ns.AddonVersion()
  if announced or not Version.Newer(theirs, mine) then return end
  announced = true
  local text = L["PortalShop %s is out, you have %s. Get it from CurseForge."]
  ns.Print(string.format(text, Version.Label(theirs), Version.Label(mine)))
end

local function sameSide(peer)
  return peer.faction == nil or peer.faction == ns.Faction()
end

local function openHere(peer, where)
  return peer ~= nil and peer.open and where ~= nil and peer.city == where and sameSide(peer)
end

local function answerGreeting(sender, key, version)
  if answered[key] or not Version.Newer(ns.AddonVersion(), version) then return end
  answered[key] = true
  hello("WHISPER", sender, ns.Session:IsOpen())
end

local function catchUp(sender, key)
  local now = GetTime()
  if caughtUp[key] and now - caughtUp[key] < CATCH_UP_GAP then return end
  local list = ns.Reports.Shared()
  if #list == 0 then return end
  caughtUp[key] = now
  send("WHISPER", sender, "BULK", "reports", list)
end

local function onHello(sender, key, distribution, version, where, open, faction, layer)
  noteVersion(version)
  ns.Trust.Heard(key, sender, faction, layer)
  catchUp(sender, key)
  if relays(version) then relayPeers[key] = { name = sender, at = GetTime() } end
  if distribution ~= "CHANNEL" then
    answerGreeting(sender, key, version)
    return
  end
  if type(where) ~= "string" then where = nil end
  if open == true and where then ns.Trust.SawShop(key, sender) end
  local fresh = open == true and where == city() and not openHere(peers[key], where)
  peers[key] = {
    name = sender, city = where, open = open == true, at = GetTime(), faction = ns.Trust.Faction(key),
    layer = ns.Trust.Layer(key),
  }
  if fresh and GetTime() - helloAt > HELLO_GAP then helloChannel() end
end

local function withinLimit(key)
  local now = GetTime()
  local count = claimCounts[key]
  if not count or now - count.since > CLAIM_WINDOW then
    count = { since = now, claims = 0 }
    claimCounts[key] = count
  end
  count.claims = count.claims + 1
  return count.claims <= CLAIM_LIMIT
end

local function dropTakenLead(customerKey)
  local customer = ns.Customers:Find(customerKey)
  if not customer or customer.offered or customer.paid > 0 then return end
  if customer.source == "channel" and customer.status == "lead" then
    ns.Customers:Drop(customer, L["another PortalShop mage has them"])
    ns.Changed()
  end
end

local function dropTakenOrder(customerKey)
  local key = string.match(customerKey, "^" .. SUPPLY_PREFIX .. "(.+)$")
  local order = key and ns.Supplies:Find(key)
  if order and order.source == "channel" and not order.offered then ns.Supplies:Remove(order) end
end

local function onClaim(sender, key, customerKey, where)
  if type(customerKey) ~= "string" or #customerKey > KEY_MAX then return end
  local peer = peers[key]
  local anywhere = where == PICKUP_CLAIM and peer ~= nil and peer.open
  if not anywhere and (where ~= city() or not openHere(peer, where)) then return end
  if not withinLimit(key) then return end
  peer.at = GetTime()
  claims[customerKey] = { name = sender, at = GetTime() }
  dropTakenLead(customerKey)
  dropTakenOrder(customerKey)
end

local function reportsAllowed(key)
  local now = GetTime()
  local count = reportCounts[key]
  if not count or now - count.since > REPORT_WINDOW then
    count = { since = now, messages = 0 }
    reportCounts[key] = count
  end
  count.messages = count.messages + 1
  return count.messages <= REPORT_LIMIT
end

local function onReports(sender, key, kind, list, distribution)
  if not reportsAllowed(key) then return end
  if kind == "reports" then
    ns.Reports:Receive(key, sender, list, distribution == "WHISPER")
  else
    ns.Reports:Withdraw(key, list, sender)
  end
end

local function onWant(sender, key, since)
  local now = GetTime()
  if wantAnswered[key] and now - wantAnswered[key] < ANSWER_GAP then return end
  wantAnswered[key] = now
  local items, tombs, upto = ns.Reports.Relay(since)
  send("WHISPER", sender, "BULK", "relay", upto, items, tombs)
end

local function onRelay(sender, key, upto, items, tombs)
  if not pending[key] then return end
  pending[key], pulledFrom[key] = nil, true
  ns.Reports:ReceiveRelay(key, sender, items, tombs)
  if type(upto) == "number" then ns.db.global.pulled[key] = upto end
end

function Sync:OnCommReceived(_, text, distribution, sender)
  sender = ns.Text(sender)
  if not sender or type(text) ~= "string" then return end
  local ok, kind, protocol, session, a, b, c, d, e = self:Deserialize(text)
  if not ok or type(protocol) ~= "number" or type(session) ~= "string" or session == SESSION then return end
  if distribution == "CHANNEL" and not wanted then return end
  local key = ns.Key(sender)
  if key == ns.playerKey then return end
  goneAt[key] = nil
  ns.Trust.Back(key)
  if distribution == "GUILD" then ns.Trust.SawGuild(key, sender) end
  if kind == "hello" then
    onHello(sender, key, distribution, a, b, c, d, e)
  elseif kind == "claim" and protocol == PROTOCOL then
    onClaim(sender, key, a, b)
  elseif kind == "reports" or kind == "unreport" then
    onReports(sender, key, kind, a, distribution)
  elseif kind == "want" and distribution == "WHISPER" then
    onWant(sender, key, a)
  elseif kind == "relay" and distribution == "WHISPER" then
    onRelay(sender, key, a, b, c)
  end
end

local function broadcast(kind, list)
  local sent, id = false, channelId()
  if id and send("CHANNEL", id, "BULK", kind, list) then sent = true end
  if ns.InGuild() and send("GUILD", nil, "BULK", kind, list) then sent = true end
  return sent
end

function Sync:SendReports(list)
  return broadcast("reports", list)
end

function Sync:WithdrawReports(keys)
  return broadcast("unreport", keys)
end

function Sync.SupplyKey(customerKey)
  return SUPPLY_PREFIX .. customerKey
end

function Sync:ClaimedBy(customerKey)
  local claim = claims[customerKey]
  if not claim or not wanted then return nil end
  if GetTime() - claim.at > CLAIM_TTL then
    claims[customerKey] = nil
    return nil
  end
  return claim.name
end

function Sync:Claim(customerKey, pickup)
  local id, here = channelId(), pickup and PICKUP_CLAIM or city()
  if not id or not here then return end
  local now = GetTime()
  if sentClaims[customerKey] and now - sentClaims[customerKey] < CLAIM_RESEND then return end
  sentClaims[customerKey] = now
  send("CHANNEL", id, "ALERT", "claim", customerKey, here)
end

function Sync:PeersHere()
  local here = city()
  if not here or not wanted then return 0 end
  local now, count = GetTime(), 0
  for _, peer in pairs(peers) do
    if now - peer.at <= PEER_TTL and openHere(peer, here) then count = count + 1 end
  end
  return count
end

local function rank(customerKey, mageKey)
  local text, hash = customerKey .. "\n" .. mageKey, 5381
  for i = 1, #text do hash = (hash * 33 + string.byte(text, i)) % RANK_MOD end
  return hash
end

function Sync:AnswersFirst(customerKey)
  local here = city()
  if not here or not wanted or type(customerKey) ~= "string" then return true end
  local now, mine = GetTime(), rank(customerKey, ns.playerKey or "")
  for key, peer in pairs(peers) do
    if now - peer.at <= PEER_TTL and openHere(peer, here) and rank(customerKey, key) < mine then return false end
  end
  return true
end

function Sync:Jitter(customerKey)
  if self:AnswersFirst(customerKey) then return 0 end
  return FIRST_WAIT + math.random() * JITTER
end

function Sync:OnPortalsChanged()
  if greeted and city() ~= helloCity then helloChannel() end
end

function Sync:OnLayerChanged()
  if greeted then helloChannel() end
end

function Sync:CHAT_MSG_CHANNEL_NOTICE(_, ...)
  if wanted and JOIN_NOTICES[(...)] and self:FromOwnChannel(...) then ns.HideChannel(ns.SYNC_CHANNEL) end
end

function Sync:Settle()
  self:Apply()
  if ns.InGuild() then hello("GUILD", nil, ns.Session:IsOpen()) end
end

function Sync:CHAT_MSG_SYSTEM(_, message)
  local key, name = notFound(message)
  if not key or goneAt[key] then return end
  goneAt[key] = GetTime()
  pending[key], relayPeers[key], peers[key] = nil, nil, nil
  ns.Trust.Gone(key, name)
end

local function hideOwnChannel(_, event, ...)
  if event == "CHAT_MSG_CHANNEL_NOTICE" and not ROUTINE_NOTICES[(...)] then return false end
  return Sync:FromOwnChannel(...)
end

local function hideNotFound(_, _, message)
  return notFound(message) ~= nil
end

function Sync:OnEnable()
  self:RegisterComm(PREFIX)
  self:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
  self:RegisterEvent("CHAT_MSG_SYSTEM")
  self:RegisterMessage(ns.OPEN_CHANGED, "OnOpenChanged")
  self:RegisterMessage(ns.PORTALS_CHANGED, "OnPortalsChanged")
  self:RegisterMessage(ns.LAYER_CHANGED, "OnLayerChanged")
  for _, event in ipairs(HIDDEN_EVENTS) do ns.AddChatFilter(event, hideOwnChannel) end
  ns.AddChatFilter("CHAT_MSG_SYSTEM", hideNotFound)
  self:ScheduleTimer("Settle", SETTLE_DELAY)
end
