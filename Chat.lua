local _, ns = ...

local Shop = ns.Shop
local reply = ns.Messages.Reply

local OFFER_GAP = 1800
local AD_CONTEXT = 900
local LOG_MAX = 100
local LOG_TEXT = 140
local GUID_ARG = 10

local offeredAt = {}

local function log(where, sender, message, result)
  local list = ns.db.log
  list[#list + 1] = {
    at = date("%H:%M:%S"),
    where = where,
    from = sender,
    text = string.sub(message, 1, LOG_TEXT),
    result = result,
  }
  while #list > LOG_MAX do table.remove(list, 1) end
end
ns.Log = log

local function outcomeText(outcome, customer)
  return outcome .. (customer.dest and (" " .. customer.dest) or "")
end

local function offeredCities(parsed)
  local wanted = {}
  for _, key in ipairs(parsed.list) do
    if Shop.offeredByKey[key] then wanted[#wanted + 1] = key end
  end
  return wanted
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
  if customer.asked and not customer.dest then
    if not customer.reasked then
      customer.reasked = true
      reply(customer, "which", 10)
    elseif not customer.unclear then
      customer.unclear = true
      Shop.SetNotice(customer.name .. ": city unclear. Click the city in the row.", "warn", 20)
      ns.PlayAlert()
    end
    return "unclear"
  end
  return "none"
end

local function confirm(customer, before)
  if not Shop.HasPaid(customer) then
    reply(customer, "confirm", 1)
  elseif before == nil and (ns.db.thank or Shop.PortalOpen(customer.dest)) then
    Shop.Thank(customer)
  else
    reply(customer, "confirmPaid", 1)
  end
end

local function readable(message, sender)
  message, sender = ns.Text(message), ns.Text(sender)
  if not message or not sender then return nil end
  local key = ns.Key(sender)
  if key == ns.playerKey or ns.db.blocked[key] then return nil end
  return message, sender, key
end

local function welcome(customer, outcome)
  if not ns.CanPort() then
    reply(customer, "noRunes", 60)
    Shop.Drop(customer)
    return
  end
  local held = Shop.Held(customer)
  if customer.dest then
    reply(customer, held and "quoteHeld" or "quote", 30)
  elseif outcome == "none" then
    customer.asked = true
    reply(customer, held and "askHeld" or "ask", 30)
  end
  Shop.Invite(customer)
end

local function onWhisper(message, sender, ...)
  if not ns.open or #Shop.offered == 0 then return end
  local key
  message, sender, key = readable(message, sender)
  if not message then return end
  local parsed = ns.Parse(message)
  local customer = Shop.Find(key)
  if not customer and ns.ClassOf((select(GUID_ARG, ...))) == "MAGE" then
    log("whisper", sender, message, "ignored: sender is a mage")
    return
  end
  local wanted = offeredCities(parsed)
  local advertised = GetTime() - Shop.lastAdAt < AD_CONTEXT
  local awaiting = customer ~= nil and customer.asked == true
  if not awaiting and not ns.IsWhisperRequest(parsed, customer ~= nil, advertised, #wanted) then
    log("whisper", sender, message, "ignored: no request")
    return
  end
  local fresh = customer == nil
  customer = customer or Shop.Add(sender, "whisper")
  local before = customer.dest
  local outcome
  if parsed.origin and parsed.origin ~= Shop.here then
    reply(customer, "elsewhere", 30)
    outcome = "refused"
    log("whisper", sender, message, "refused: starts in another city")
  else
    outcome = resolve(customer, parsed, wanted)
    log("whisper", sender, message, outcomeText(outcome, customer))
  end
  if outcome == "refused" then
    if fresh then Shop.Drop(customer) end
    ns.Changed()
    return
  end
  local status = customer.status
  if ns.db.autoInvite and (status == "lead" or status == "left" or status == "busy") then
    welcome(customer, outcome)
  else
    if ns.db.autoInvite and status == "invited" then Shop.Invite(customer) end
    if customer.dest and customer.dest ~= before then confirm(customer, before) end
  end
  ns.Changed()
end

local function onCustomerChat(customer, message, sender, where)
  if not ns.open then return end
  local parsed = ns.Parse(message)
  local wanted = offeredCities(parsed)
  local awaiting = customer.asked == true and not customer.dest
  if #wanted == 0 and not (awaiting and parsed.dest) then return end
  local before = customer.dest
  local outcome = resolve(customer, parsed, wanted)
  log(where, sender, message, outcomeText(outcome, customer))
  if customer.dest and customer.dest ~= before then confirm(customer, before) end
  ns.Changed()
end

local function onGroupChat(message, sender)
  message, sender = ns.Text(message), ns.Text(sender)
  if not message or not sender then return end
  local customer = Shop.Find(ns.Key(sender))
  if customer then onCustomerChat(customer, message, sender, "group") end
end

local ZONE_CHANNEL_ARG = 5
local CHANNEL_NAME_ARG = 7
local GENERAL_CHANNEL = 1

local function nearby(guid)
  if not UnitTokenFromGUID or ns.IsSecret(guid) or type(guid) ~= "string" or guid == "" then return false end
  local ok, unit = pcall(UnitTokenFromGUID, guid)
  return ok and ns.Text(unit) ~= nil
end

local function zoneChannel(...)
  local id = ns.Number((select(ZONE_CHANNEL_ARG, ...)))
  local name = ns.Text((select(CHANNEL_NAME_ARG, ...)))
  return id == GENERAL_CHANNEL or (name ~= nil and string.find(string.lower(name), "^general") ~= nil)
end

local function onPublic(heard, message, sender, ...)
  if #Shop.offered == 0 then return end
  local key
  message, sender, key = readable(message, sender)
  if not message then return end
  local known = Shop.Find(key)
  if known then
    if known.status ~= "lead" then onCustomerChat(known, message, sender, "chat") end
    return
  end
  if not ns.open or not ns.db.readChannels then return end
  local parsed = ns.Parse(message)
  if not ns.IsChannelRequest(parsed) then
    if parsed.portal then log("chat", sender, message, "ignored: not a request") end
    return
  end
  local guid = select(GUID_ARG, ...)
  if ns.ClassOf(guid) == "MAGE" then
    log("chat", sender, message, "ignored: sender is a mage")
    return
  end
  if parsed.origin and parsed.origin ~= Shop.here then
    log("chat", sender, message, "ignored: starts in another city")
    return
  end
  if parsed.dest and not Shop.offeredByKey[parsed.dest] then
    log("chat", sender, message, "ignored: city not offered")
    return
  end
  local customer = Shop.Add(sender, "channel")
  customer.dest = parsed.dest or customer.dest
  local now = GetTime()
  local result = "listed"
  local here = heard or parsed.origin ~= nil or zoneChannel(...) or nearby(guid)
  if ns.db.inviteChat and here and ns.CanPort() then
    welcome(customer, customer.dest and "set" or "none")
    result = "invited"
  elseif Shop.Paused() then
    result = "listed, offer waits: a portal is open"
  elseif (ns.db.autoOffer or ns.db.inviteChat) and ns.CanPort() and (not offeredAt[key] or now - offeredAt[key] > OFFER_GAP) then
    offeredAt[key] = now
    customer.offered = true
    reply(customer, customer.dest and "offer" or "offerAny", OFFER_GAP)
    result = "offer sent"
  end
  log("chat", sender, message, outcomeText(result, customer))
  ns.Changed()
end

local function onInvited(sender)
  if not ns.open or not ns.db.declineInvites or #Shop.offered == 0 then return end
  sender = ns.Text(sender)
  if not sender or not DeclineGroup then return end
  pcall(DeclineGroup)
  if StaticPopup_Hide then pcall(StaticPopup_Hide, "PARTY_INVITE") end
  local key = ns.Key(sender)
  if ns.db.blocked[key] or not ns.CanPort() then return end
  local customer = Shop.Find(key) or Shop.Add(sender, "invite")
  if customer.unit then return end
  reply(customer, Shop.Held(customer) and "mineHeld" or "mine", 60)
  Shop.Invite(customer)
  ns.Changed()
end

local function systemPattern(global)
  local text = _G[global]
  if type(text) ~= "string" or not string.find(text, "%s", 1, true) then return nil end
  text = string.gsub(text, "([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
  return "^" .. string.gsub(text, "%%s", "(.+)") .. "$"
end

local SYSTEM = {
  { pattern = systemPattern("ERR_ALREADY_IN_GROUP_S"), outcome = "busy" },
  { pattern = systemPattern("ERR_DECLINE_GROUP_S"), outcome = "declined" },
  { pattern = systemPattern("ERR_BAD_PLAYER_NAME_S"), outcome = "declined" },
}

local function onSystem(message)
  message = ns.Text(message)
  if not message then return end
  for _, rule in ipairs(SYSTEM) do
    local name = rule.pattern and string.match(message, rule.pattern)
    local customer = name and Shop.Find(ns.Key(name))
    if customer and customer.status == "invited" then
      if rule.outcome == "busy" then
        Shop.SetStatus(customer, "busy")
        customer.busySince = customer.busySince or GetTime()
        if ns.open then reply(customer, "busy", 120) end
      elseif customer.paid > 0 then
        Shop.SetStatus(customer, "left")
      else
        Shop.Drop(customer)
      end
      ns.Changed()
      return
    end
  end
end

local function hideRepeatBusy(_, _, message)
  message = ns.Text(message)
  local name = message and SYSTEM[1].pattern and string.match(message, SYSTEM[1].pattern)
  local customer = name and Shop.Find(ns.Key(name))
  return customer ~= nil and customer.busySince ~= nil and GetTime() - customer.busySince > 1
end

if ChatFrame_AddMessageEventFilter then ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", hideRepeatBusy) end

ns.On("CHAT_MSG_WHISPER", onWhisper)
ns.On("CHAT_MSG_CHANNEL", function(...) onPublic(false, ...) end)
ns.On("CHAT_MSG_SAY", function(...) onPublic(true, ...) end)
ns.On("CHAT_MSG_YELL", function(...) onPublic(true, ...) end)
ns.On("CHAT_MSG_PARTY", onGroupChat)
ns.On("CHAT_MSG_PARTY_LEADER", onGroupChat)
ns.On("CHAT_MSG_RAID", onGroupChat)
ns.On("CHAT_MSG_RAID_LEADER", onGroupChat)
ns.On("CHAT_MSG_SYSTEM", onSystem)
ns.On("PARTY_INVITE_REQUEST", onInvited)
