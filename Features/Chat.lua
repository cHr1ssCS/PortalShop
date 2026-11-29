local _, ns = ...

local L = ns.L
local Chat = ns.addon:NewModule("Chat", "AceEvent-3.0")
ns.Chat = Chat

local Customers, Parser = ns.Customers, ns.Parser

local OFFER_GAP = 1800
local AD_CONTEXT = 900
local GUID_ARG = 10
local ZONE_CHANNEL_ARG = 5
local CHANNEL_NAME_ARG = 7
local GENERAL_CHANNEL = 1
local BUSY_REPEAT = 1

local offeredAt = {}

local function reply(customer, template, window)
  ns.Messages:Reply(customer, template, window)
end

local function log(where, sender, message, result)
  ns.Log.Add(where, sender, message, result)
end

local function outcomeText(outcome, customer)
  return outcome .. (customer.dest and (" " .. customer.dest) or "")
end

local function offeredCities(parsed)
  local wanted = {}
  for _, key in ipairs(parsed.list) do
    if ns.Portals:Get(key) then wanted[#wanted + 1] = key end
  end
  return wanted
end

local function stillUnclear(customer)
  if not customer.reasked then
    customer.reasked = true
    reply(customer, "which", 10)
  elseif not customer.unclear then
    customer.unclear = true
    ns.Notify(string.format(L["%s: city unclear. Click the city in the row."], customer.name), "warn", 20)
    ns.PlayAlert()
  end
  return "unclear"
end

local function resolve(customer, parsed, wanted)
  if #wanted == 1 or (#wanted > 1 and parsed.correction) then
    customer.dest = wanted[#wanted]
    customer.asked, customer.unclear = nil, nil
    return "set"
  end
  if #wanted > 1 then
    customer.dest = nil
    customer.asked = true
    reply(customer, "which", 10)
    return "asked"
  end
  if parsed.dest then
    reply(customer, "unknown", 30)
    return "refused"
  end
  if customer.asked and not customer.dest then return stillUnclear(customer) end
  return "none"
end

local function confirm(customer, before)
  if not Customers:HasPaid(customer) then
    reply(customer, "confirm", 1)
  elseif before == nil and (ns.Messages:IsOn("thanks") or ns.Portals:IsOpen(customer.dest)) then
    ns.Group:Thank(customer)
  else
    reply(customer, "confirmPaid", 1)
  end
end

local function fromElsewhere(parsed)
  return parsed.origin ~= nil and parsed.origin ~= ns.Portals:Here() and not ns.db.profile.pickUp
end

local function readable(message, sender)
  message, sender = ns.Text(message), ns.Text(sender)
  if not message or not sender then return nil end
  local key = ns.Key(sender)
  if key == ns.playerKey or ns.Group:IsBlocked(key) then return nil end
  return message, sender, key
end

local function welcome(customer, outcome)
  if not ns.Portals:CanPort() then
    reply(customer, "noRunes", 60)
    Customers:Drop(customer)
    return
  end
  if ns.Group:MustPayFirst(customer) then
    ns.Group:AskPayFirst(customer)
    return
  end
  local held = Customers:Held(customer)
  if customer.dest then
    reply(customer, held and "quoteHeld" or "quote", 30)
  elseif outcome == "none" then
    customer.asked = true
    reply(customer, held and "askHeld" or "ask", 30)
  end
  ns.Group:Invite(customer)
end

local function isMage(guid)
  return ns.ClassOf(guid) == "MAGE"
end

local function wantsPortal(parsed, customer, wanted)
  if customer ~= nil and customer.asked == true then return true end
  local advertised = GetTime() - ns.Ads:LastPostedAt() < AD_CONTEXT
  return Parser.IsWhisperRequest(parsed, customer ~= nil, advertised, #wanted)
end

local function followUp(customer, outcome, before)
  local status = customer.status
  local autoInvite = ns.db.profile.autoInvite
  if autoInvite and (status == "lead" or status == "left" or status == "busy" or status == "payfirst") then
    welcome(customer, outcome)
    return
  end
  if autoInvite and status == "invited" then ns.Group:Invite(customer) end
  if customer.dest and customer.dest ~= before then confirm(customer, before) end
end

local function supplyOnly(parsed)
  return parsed.supply ~= nil and not parsed.portal and not parsed.invite and parsed.dest == nil
end

local function addOrder(sender, parsed, guid, template)
  if not ns.Supplies:On() then return nil end
  local order = ns.Supplies:Add(sender, "whisper", ns.ClassOf(guid), parsed.supply)
  if order then reply(order, template, 10) end
  return order
end

local function supplyWhisper(customer, parsed, sender, message, guid)
  if not ns.Supplies:On() then
    log("whisper", sender, message, L["ignored: food and water are off"])
    return
  end
  local order = addOrder(sender, parsed, guid, customer and "supplyAdded" or "supplyQuote")
  log("whisper", sender, message, order and L["food and water order"] or L["ignored: too many food and water orders"])
  ns.Changed()
end

local function portalWhisper(customer, parsed, sender, message, guid)
  local wanted = offeredCities(parsed)
  if not wantsPortal(parsed, customer, wanted) then
    log("whisper", sender, message, L["ignored: no request"])
    return
  end
  local fresh = customer == nil
  customer = customer or Customers:Add(sender, "whisper", ns.ClassOf(guid))
  local before = customer.dest
  local outcome
  if fromElsewhere(parsed) then
    reply(customer, "elsewhere", 30)
    outcome = "refused"
    log("whisper", sender, message, L["refused: starts in another city"])
  else
    outcome = resolve(customer, parsed, wanted)
    log("whisper", sender, message, outcomeText(outcome, customer))
  end
  if outcome == "refused" then
    if fresh then Customers:Drop(customer) end
  else
    followUp(customer, outcome, before)
  end
  if parsed.supply then addOrder(sender, parsed, guid, outcome == "refused" and "supplyQuote" or "supplyAdded") end
  ns.Changed()
end

function Chat:CHAT_MSG_WHISPER(_, message, sender, ...)
  if not ns.Session:IsOpen() then return end
  local key
  message, sender, key = readable(message, sender)
  if not message then return end
  local parsed = Parser.Parse(message)
  local portals = ns.Portals:Any()
  if not portals and not parsed.supply then return end
  local customer = Customers:Find(key)
  local guid = select(GUID_ARG, ...)
  if not customer and isMage(guid) then
    log("whisper", sender, message, L["ignored: sender is a mage"])
    return
  end
  if parsed.supply and (supplyOnly(parsed) or not portals) then
    supplyWhisper(customer, parsed, sender, message, guid)
  else
    portalWhisper(customer, parsed, sender, message, guid)
  end
end

local function onCustomerChat(customer, message, sender, where)
  if not ns.Session:IsOpen() then return end
  local parsed = Parser.Parse(message)
  local wanted = offeredCities(parsed)
  local awaiting = customer.asked == true and not customer.dest
  if #wanted == 0 and not (awaiting and parsed.dest) then return end
  local before = customer.dest
  local outcome = resolve(customer, parsed, wanted)
  log(where, sender, message, outcomeText(outcome, customer))
  if customer.dest and customer.dest ~= before then confirm(customer, before) end
  ns.Changed()
end

function Chat:OnGroupChat(_, message, sender)
  message, sender = ns.Text(message), ns.Text(sender)
  if not message or not sender then return end
  local customer = Customers:Find(ns.Key(sender))
  if customer then onCustomerChat(customer, message, sender, "group") end
end

local function zoneChannel(...)
  local id = ns.Number((select(ZONE_CHANNEL_ARG, ...)))
  local name = ns.Text((select(CHANNEL_NAME_ARG, ...)))
  return id == GENERAL_CHANNEL or (name ~= nil and string.find(string.lower(name), "^general") ~= nil)
end

local function skipReason(parsed, guid)
  if isMage(guid) then return L["ignored: sender is a mage"] end
  if fromElsewhere(parsed) then return L["ignored: starts in another city"] end
  if parsed.dest and not ns.Portals:Get(parsed.dest) then return L["ignored: city not offered"] end
  return nil
end

local function approach(customer, key, nearby)
  local profile = ns.db.profile
  local now = GetTime()
  if profile.inviteChat and nearby and ns.Portals:CanPort() then
    welcome(customer, customer.dest and "set" or "none")
    return L["invited"]
  end
  if ns.Portals:Paused() then return L["listed, offer waits: a portal is open"] end
  local due = not offeredAt[key] or now - offeredAt[key] > OFFER_GAP
  if (profile.autoOffer or profile.inviteChat) and not profile.quiet and ns.Portals:CanPort() and due then
    offeredAt[key] = now
    customer.offered = true
    reply(customer, customer.dest and "offer" or "offerAny", OFFER_GAP)
    ns.Sync:Claim(key)
    return L["offer sent"]
  end
  return L["listed"]
end

local function take(request)
  local key, sender, message = request.key, request.sender, request.message
  if not ns.Session:IsOpen() or Customers:Find(key) then return end
  local claimer = ns.Sync:ClaimedBy(key)
  if claimer then
    log("chat", sender, message, string.format(L["ignored: %s has them"], claimer))
    return
  end
  local customer = Customers:Add(sender, "channel", request.class)
  customer.dest = request.dest or customer.dest
  if request.supply and ns.Supplies:On() then ns.Supplies:Add(sender, "channel", request.class, request.supply) end
  log("chat", sender, message, outcomeText(approach(customer, key, request.nearby), customer))
  ns.Changed()
end

local function later(fn, request)
  local delay = ns.Sync:Jitter()
  if delay == 0 then
    fn(request)
  else
    C_Timer.After(delay, function() fn(request) end)
  end
end

local function inStock(order)
  for _, kind in ipairs(ns.Conjured.KINDS) do
    if order[kind] and ns.Stock.Count(ns.Conjure.Promise(order, kind)) > 0 then return true end
  end
  return false
end

local function offerSupply(order, key)
  local profile = ns.db.profile
  if not inStock(order) then return L["listed, none in your bags"] end
  local id, now = ns.Sync.SupplyKey(key), GetTime()
  local offers = (profile.autoOffer or profile.inviteChat) and not profile.quiet
  if not offers or (offeredAt[id] and now - offeredAt[id] <= OFFER_GAP) then
    return L["listed"]
  end
  offeredAt[id] = now
  order.offered = true
  reply(order, "supplyOffer", OFFER_GAP)
  ns.Sync:Claim(id)
  return L["offer sent"]
end

local function takeSupply(request)
  local key, sender, message = request.key, request.sender, request.message
  if not ns.Session:IsOpen() or not ns.Supplies:On() or ns.Supplies:Find(key) then return end
  local claimer = ns.Sync:ClaimedBy(ns.Sync.SupplyKey(key))
  if claimer then
    log("chat", sender, message, string.format(L["ignored: %s has them"], claimer))
    return
  end
  local order = ns.Supplies:Add(sender, "channel", request.class, request.supply)
  if not order then return end
  log("chat", sender, message, offerSupply(order, key))
  ns.Changed()
end

local function supplyRequest(parsed, message, sender, key, guid)
  if isMage(guid) then
    log("chat", sender, message, L["ignored: sender is a mage"])
  elseif not ns.Supplies:On() then
    log("chat", sender, message, L["ignored: food and water are off"])
  elseif not ns.Supplies:Find(key) then
    local class = ns.ClassOf(guid)
    later(takeSupply, { message = message, sender = sender, key = key, supply = parsed.supply, class = class })
  end
end

local function portalRequest(heard, parsed, message, sender, key, ...)
  local guid = select(GUID_ARG, ...)
  local skip = skipReason(parsed, guid)
  if skip then
    log("chat", sender, message, skip)
    return
  end
  local nearby = heard or parsed.origin ~= nil or zoneChannel(...) or ns.IsNearby(guid)
  later(take, {
    message = message, sender = sender, key = key, dest = parsed.dest, nearby = nearby, class = ns.ClassOf(guid),
    supply = parsed.supply,
  })
end

local function onPublic(heard, message, sender, ...)
  local key
  message, sender, key = readable(message, sender)
  if not message then return end
  local portals = ns.Portals:Any()
  local known = portals and Customers:Find(key)
  if known then
    if known.status ~= "lead" then onCustomerChat(known, message, sender, "chat") end
    return
  end
  if not ns.Session:IsOpen() or not ns.db.profile.readChannels then return end
  local parsed = Parser.Parse(message)
  if portals and Parser.IsChannelRequest(parsed) then
    portalRequest(heard, parsed, message, sender, key, ...)
  elseif Parser.IsSupplyChannelRequest(parsed) then
    supplyRequest(parsed, message, sender, key, (select(GUID_ARG, ...)))
  elseif portals and parsed.portal then
    log("chat", sender, message, L["ignored: not a request"])
  end
end

function Chat:OnChannel(_, ...)
  if ns.Sync:FromOwnChannel(...) then return end
  onPublic(false, ...)
end

function Chat:OnHeard(_, ...)
  onPublic(true, ...)
end

function Chat:PARTY_INVITE_REQUEST(_, sender)
  if not ns.Session:IsOpen() or not ns.db.profile.declineInvites or not ns.Portals:Any() then return end
  sender = ns.Text(sender)
  if not sender then return end
  ns.DeclineInvite()
  local key = ns.Key(sender)
  if ns.Group:IsBlocked(key) or not ns.Portals:CanPort() then return end
  local customer = Customers:Find(key) or Customers:Add(sender, "invite")
  if customer.unit then return end
  if ns.Group:MustPayFirst(customer) then return ns.Group:AskPayFirst(customer) end
  reply(customer, Customers:Held(customer) and "mineHeld" or "mine", 60)
  ns.Group:Invite(customer)
  ns.Changed()
end

local function systemPattern(global)
  local text = _G[global]
  if type(text) ~= "string" or not string.find(text, "%s", 1, true) then return nil end
  text = string.gsub(text, "([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
  return "^" .. string.gsub(text, "%%s", "(.+)") .. "$"
end

local BUSY = systemPattern("ERR_ALREADY_IN_GROUP_S")
local SYSTEM = {
  { pattern = BUSY, outcome = "busy" },
  { pattern = systemPattern("ERR_DECLINE_GROUP_S"), outcome = "declined" },
  { pattern = systemPattern("ERR_BAD_PLAYER_NAME_S"), outcome = "declined" },
}

local function inviteFailed(customer, outcome)
  if outcome == "busy" then
    ns.Group:Busy(customer)
  elseif customer.paid > 0 then
    Customers:SetStatus(customer, "left")
  else
    Customers:Drop(customer, L["declined the invite"])
  end
  ns.Changed()
end

function Chat:CHAT_MSG_SYSTEM(_, message)
  message = ns.Text(message)
  if not message then return end
  for _, rule in ipairs(SYSTEM) do
    local name = rule.pattern and string.match(message, rule.pattern)
    local customer = name and Customers:Find(ns.Key(name))
    if customer and customer.status == "invited" then
      inviteFailed(customer, rule.outcome)
      return
    end
  end
end

local function hideRepeatBusy(_, _, message)
  message = ns.Text(message)
  local name = message and BUSY and string.match(message, BUSY)
  local customer = name and Customers:Find(ns.Key(name))
  return customer ~= nil and customer.busySince ~= nil and GetTime() - customer.busySince > BUSY_REPEAT
end

function Chat:OnEnable()
  self:RegisterEvent("CHAT_MSG_WHISPER")
  self:RegisterEvent("CHAT_MSG_CHANNEL", "OnChannel")
  self:RegisterEvent("CHAT_MSG_SAY", "OnHeard")
  self:RegisterEvent("CHAT_MSG_YELL", "OnHeard")
  self:RegisterEvent("CHAT_MSG_PARTY", "OnGroupChat")
  self:RegisterEvent("CHAT_MSG_PARTY_LEADER", "OnGroupChat")
  self:RegisterEvent("CHAT_MSG_RAID", "OnGroupChat")
  self:RegisterEvent("CHAT_MSG_RAID_LEADER", "OnGroupChat")
  self:RegisterEvent("CHAT_MSG_SYSTEM")
  self:RegisterEvent("PARTY_INVITE_REQUEST")
  ns.AddChatFilter("CHAT_MSG_SYSTEM", hideRepeatBusy)
end
