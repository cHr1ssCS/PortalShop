local _, ns = ...

local Version = ns.Version

local Relay = ns.addon:NewModule("Relay", "AceTimer-3.0")
ns.Relay = Relay

local RELAY_VERSION = "4.5.0"
local PULL_CHECK = 60
local PULL_PEERS = 3
local PULL_EVERY = 3600
local PULL_WAIT = 120
local ANSWER_GAP = 600
local SWEEP_EVERY = 300
local NET_VERSION = "4.6.0"
local ASK_DELAY = 10
local ASK_GAP = 600
local ASK_TTL = 60
local ANSWER_FIRST = 0.5
local ANSWER_STEP = 2
local CHANNEL_PULL = "*channel"

local relayPeers = {}
local pending = {}
local pulledFrom = {}
local wantAnswered = {}
local roundAt = -PULL_EVERY
local started = false
local asks = {}
local askedAt = -ASK_GAP
local askAnswered = false

local function atLeast(version, floor)
  if type(version) ~= "string" then return false end
  local parsed = Version.Parse(version)
  return parsed == nil or parsed >= Version.Parse(floor)
end

local function relays(version)
  return atLeast(version, RELAY_VERSION)
end

local function askChannel()
  local id, now = ns.Sync.ChannelId(), GetTime()
  if not id or now - askedAt < ASK_GAP then return end
  if ns.Sync.Send("CHANNEL", id, "NORMAL", "want", ns.db.global.pulled[CHANNEL_PULL] or 0) then
    askedAt, askAnswered = now, false
  end
end

local function answerDelay(askerKey)
  local Sync, now = ns.Sync, GetTime()
  local mine, ahead = Sync.Rank(askerKey, ns.playerKey or ""), 0
  for key, peer in pairs(Sync.Peers()) do
    local able = now - peer.at <= Sync.PEER_TTL and Sync.SameSide(peer) and atLeast(peer.version, NET_VERSION)
    if key ~= askerKey and able and Sync.Rank(askerKey, key) < mine then ahead = ahead + 1 end
  end
  return ANSWER_FIRST + ahead * ANSWER_STEP
end

local function answerAsk(askerKey)
  local ask, id = asks[askerKey], ns.Sync.ChannelId()
  if not ask or ask.answered or not id then return end
  ask.answered = true
  wantAnswered[askerKey] = GetTime()
  local items, tombs, upto = ns.Reports.Relay(ask.since)
  ns.Sync.Send("CHANNEL", id, "BULK", "relay", upto, items, tombs, ask.name)
end

local function size(set)
  local total = 0
  for _ in pairs(set) do total = total + 1 end
  return total
end

local function pullCandidates(now)
  local list = {}
  for key, peer in pairs(relayPeers) do
    local fresh = now - peer.at <= ns.Sync.PEER_TTL and not pending[key] and not pulledFrom[key]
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
    ns.Sync.Send("WHISPER", list[i].name, "NORMAL", "want", ns.db.global.pulled[list[i].key] or 0)
  end
end

local function sweep()
  local now = GetTime()
  for key, peer in pairs(relayPeers) do
    if now - peer.at > ns.Sync.PEER_TTL then relayPeers[key] = nil end
  end
  for key, at in pairs(wantAnswered) do
    if now - at > ANSWER_GAP then wantAnswered[key] = nil end
  end
  for key, ask in pairs(asks) do
    if now - ask.at > ASK_TTL then asks[key] = nil end
  end
end

function Relay:AskSoon()
  if GetTime() - askedAt < ASK_TTL then return end
  askedAt = -ASK_GAP
  self:ScheduleTimer(askChannel, ASK_DELAY)
end

function Relay:Start()
  if started then return end
  started = true
  self:ScheduleRepeatingTimer(sweep, SWEEP_EVERY)
  self:ScheduleRepeatingTimer(pullRound, PULL_CHECK)
  self:AskSoon()
end

function Relay:OnChannelWant(sender, key, since)
  local now = GetTime()
  local old = asks[key]
  if old and now - old.at < ASK_TTL then return end
  local ask = { at = now, since = type(since) == "number" and since or 0, name = sender }
  asks[key] = ask
  if wantAnswered[key] and now - wantAnswered[key] < ANSWER_GAP then
    ask.answered = true
    return
  end
  self:ScheduleTimer(answerAsk, answerDelay(key), key)
end

function Relay:OnChannelRelay(sender, key, upto, items, tombs, forName)
  local forKey = type(forName) == "string" and ns.Key(forName) or nil
  local now = GetTime()
  if forKey and forKey == ns.playerKey then
    if now - askedAt > ASK_TTL then return end
    ns.Reports:ReceiveRelay(key, sender, items, tombs)
    if not askAnswered and type(upto) == "number" then ns.db.global.pulled[CHANNEL_PULL] = upto end
    askAnswered = true
    return
  end
  local ask = forKey and asks[forKey]
  if not ask or now - ask.at > ASK_TTL then return end
  ask.answered = true
  ns.Reports:ReceiveRelay(key, sender, items, tombs)
end

function Relay:Heard(key, name, version)
  if relays(version) then relayPeers[key] = { name = name, at = GetTime() } end
end

function Relay:Gone(key)
  pending[key], relayPeers[key] = nil, nil
end

function Relay:OnWant(sender, key, since)
  local now = GetTime()
  if wantAnswered[key] and now - wantAnswered[key] < ANSWER_GAP then return end
  wantAnswered[key] = now
  local items, tombs, upto = ns.Reports.Relay(since)
  ns.Sync.Send("WHISPER", sender, "BULK", "relay", upto, items, tombs)
end

function Relay:OnRelay(sender, key, upto, items, tombs)
  if not pending[key] then return end
  pending[key], pulledFrom[key] = nil, true
  ns.Reports:ReceiveRelay(key, sender, items, tombs)
  if type(upto) == "number" then ns.db.global.pulled[key] = upto end
end
