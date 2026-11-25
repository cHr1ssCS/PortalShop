local _, ns = ...

local Shop = ns.Shop

local GAP_MIN = 30
local GAP_DEFAULT = 60
local RETRY = 10

local posted = 0
local triedAt = -1000

function Shop.AdText()
  return ns.Messages.Ad(posted)
end

function Shop.AdReadyIn()
  local gap = math.max(GAP_MIN, tonumber(ns.db.adEvery) or GAP_DEFAULT)
  return math.max(0, math.ceil(gap - (GetTime() - Shop.lastAdAt)))
end

function Shop.AutoAdArmed()
  return ns.open and ns.db.autoAd == true and Shop.AdReadyIn() == 0 and not Shop.Paused()
end

local function joined(id)
  if not GetChannelName then return true end
  local ok, number = pcall(GetChannelName, id)
  return not ok or ns.IsSecret(number) or (tonumber(number) or 0) > 0
end

local function channelKey(name)
  local lowered = string.lower(name)
  return string.match(lowered, "^(.-)%s+%-%s+") or lowered
end

local function usualChoice(key)
  if string.find(key, "service", 1, true) then return ns.db.adServices == true end
  if string.find(key, "^trade") then return ns.db.adTrade == true end
  if string.find(key, "^general") then return ns.db.adGeneral == true end
  return false
end

function Shop.AdChannelOn(name)
  local key = channelKey(name)
  local chosen = ns.db.adChannels[key]
  if chosen == nil then return usualChoice(key) end
  return chosen == true
end

function Shop.SetAdChannel(name, on)
  ns.db.adChannels[channelKey(name)] = on == true
end

function Shop.Channels()
  local list = { GetChannelList() }
  local channels = {}
  for i = 1, #list, 3 do
    local id, name, disabled = ns.Number(list[i]), ns.Text(list[i + 1]), list[i + 2]
    if id and name then
      channels[#channels + 1] = {
        id = id,
        name = name,
        on = Shop.AdChannelOn(name),
        here = disabled ~= true and joined(id),
      }
    end
  end
  return channels
end

local function wantedChannels()
  local ids = {}
  for _, channel in ipairs(Shop.Channels()) do
    if channel.on and channel.here then ids[#ids + 1] = channel.id end
  end
  return ids
end

function Shop.Advertise(quiet)
  if Shop.AdReadyIn() > 0 then return false end
  if Shop.Paused() then
    if not quiet then Shop.SetNotice("A portal is open. Ads wait until it closes.", "warn") end
    return false
  end
  if #Shop.offered == 0 then
    if not quiet then Shop.SetNotice("You know no portal spell on this character.", "bad") end
    return false
  end
  local text = Shop.AdText()
  local sent = 0
  for _, id in ipairs(wantedChannels()) do
    if ns.SendChannel(text, id) then sent = sent + 1 end
  end
  if ns.db.adYell and ns.Yell(text) then sent = sent + 1 end
  if sent == 0 then
    if not quiet then Shop.SetNotice("No channel to advertise in. Trade is only joined inside a city.", "bad") end
    return false
  end
  Shop.lastAdAt = GetTime()
  posted = posted + 1
  if not ns.open then Shop.SetOpen(true) end
  ns.Changed()
  return true
end

local function autoAd()
  if not Shop.AutoAdArmed() then return end
  local now = GetTime()
  if now - triedAt < RETRY then return end
  triedAt = now
  Shop.Advertise(true)
end

function Shop.Input()
  Shop.FlushKicks()
  autoAd()
end
