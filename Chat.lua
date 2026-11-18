local _, ns = ...

local Shop = ns.Shop
local reply = ns.Messages.Reply

local OFFER_GAP = 1800
local AD_CONTEXT = 900
local LOG_MAX = 100
local LOG_TEXT = 140
local GUID_ARG = 10
local WHO_GAP = 5
local WHO_WAIT = 60
local WHO_TRIES = 3

local offeredAt = {}
local checking = {}
local asking
local whoAt = -1000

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

local function confirm(customer)
  reply(customer, Shop.HasPaid(customer) and "confirmPaid" or "confirm", 1)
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
  if customer.dest then
    reply(customer, "quote", 30)
  elseif outcome == "none" then
    customer.asked = true
    reply(customer, "ask", 30)
  end
  Shop.Invite(customer)
end

local function onWhisper(message, sender)
  if not ns.open or #Shop.offered == 0 then return end
  local key
  message, sender, key = readable(message, sender)
  if not message then return end
  local parsed = ns.Parse(message)
  local customer = Shop.Find(key)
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
    if customer.dest and customer.dest ~= before then confirm(customer) end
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
  if customer.dest and customer.dest ~= before then confirm(customer) end
  ns.Changed()
end

local function onGroupChat(message, sender)
  message, sender = ns.Text(message), ns.Text(sender)
  if not message or not sender then return end
  local customer = Shop.Find(ns.Key(sender))
  if customer then onCustomerChat(customer, message, sender, "group") end
end

local function take(sender, key, message, parsed)
  local customer = Shop.Add(sender, "channel")
  customer.dest = parsed.dest or customer.dest
  local now = GetTime()
  local result = "listed"
  if ns.db.inviteChat and ns.CanPort() then
    welcome(customer, customer.dest and "set" or "none")
    result = "invited"
  elseif ns.db.autoOffer and ns.CanPort() and (not offeredAt[key] or now - offeredAt[key] > OFFER_GAP) then
    offeredAt[key] = now
    customer.offered = true
    reply(customer, customer.dest and "offer" or "offerAny", OFFER_GAP)
    result = "offer sent"
  end
  log("chat", sender, message, outcomeText(result, customer))
  ns.Changed()
end

local function nearby(guid)
  if not UnitTokenFromGUID or ns.IsSecret(guid) or type(guid) ~= "string" or guid == "" then return false end
  local ok, unit = pcall(UnitTokenFromGUID, guid)
  return ok and ns.Text(unit) ~= nil
end

local function onPublic(shared, message, sender, ...)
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
  if shared and not parsed.origin and not nearby(guid) and C_FriendList and C_FriendList.SendWho then
    if not checking[key] then
      checking[key] = { name = sender, message = message, parsed = parsed, at = GetTime(), tries = 0 }
      log("chat", sender, message, "checking where they are")
      ns.Changed()
    end
    return
  end
  take(sender, key, message, parsed)
end

local function sameName(found, key)
  return found == key or string.sub(key, 1, #found + 1) == found .. " "
end

local function friendsFrame(listen)
  if not FriendsFrame then return end
  if listen then
    C_Timer.After(0, function() pcall(FriendsFrame.RegisterEvent, FriendsFrame, "WHO_LIST_UPDATE") end)
  else
    pcall(FriendsFrame.UnregisterEvent, FriendsFrame, "WHO_LIST_UPDATE")
  end
end

function Shop.Checking()
  local count = 0
  for _ in pairs(checking) do count = count + 1 end
  return count
end

function Shop.CheckNext()
  if asking or not ns.open then return end
  local now = GetTime()
  if now - whoAt < WHO_GAP then return end
  local key, entry
  for name, item in pairs(checking) do
    if now - item.at > WHO_WAIT or item.tries >= WHO_TRIES then
      checking[name] = nil
      log("chat", item.name, item.message, "dropped: location unknown")
    elseif not entry or item.at < entry.at then
      key, entry = name, item
    end
  end
  if not entry then return end
  whoAt, asking = now, key
  entry.tries = entry.tries + 1
  if C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi, true) end
  friendsFrame(false)
  local first = string.match(entry.name, "^[^%s%-]+") or entry.name
  if not pcall(C_FriendList.SendWho, 'n-"' .. first .. '"') then
    asking = nil
    friendsFrame(true)
    return
  end
  C_Timer.After(WHO_GAP, function()
    if asking == key then
      asking = nil
      friendsFrame(true)
    end
  end)
end

local function onWho()
  local key = asking
  if not key then return end
  asking = nil
  friendsFrame(true)
  local entry = checking[key]
  checking[key] = nil
  if not entry or not ns.open then return end
  local area
  local total = ns.Number(C_FriendList.GetNumWhoResults and C_FriendList.GetNumWhoResults()) or 0
  for i = 1, total do
    local info = C_FriendList.GetWhoInfo(i)
    local name = info and ns.Text(info.fullName)
    if name and sameName(ns.Key(name), key) then area = ns.Text(info.area) end
  end
  if not area then
    log("chat", entry.name, entry.message, "ignored: not found by /who")
  elseif string.lower(area) ~= string.lower(Shop.Where()) then
    log("chat", entry.name, entry.message, "ignored: is in " .. area)
  elseif not Shop.Find(key) then
    take(entry.name, key, entry.message, entry.parsed)
  end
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
  reply(customer, "mine", 60)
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

ns.On("CHAT_MSG_WHISPER", onWhisper)
ns.On("CHAT_MSG_CHANNEL", function(...) onPublic(true, ...) end)
ns.On("CHAT_MSG_SAY", function(...) onPublic(false, ...) end)
ns.On("CHAT_MSG_YELL", function(...) onPublic(false, ...) end)
ns.On("WHO_LIST_UPDATE", onWho)
ns.On("CHAT_MSG_PARTY", onGroupChat)
ns.On("CHAT_MSG_PARTY_LEADER", onGroupChat)
ns.On("CHAT_MSG_RAID", onGroupChat)
ns.On("CHAT_MSG_RAID_LEADER", onGroupChat)
ns.On("CHAT_MSG_SYSTEM", onSystem)
ns.On("PARTY_INVITE_REQUEST", onInvited)
