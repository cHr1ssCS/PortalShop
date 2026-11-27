local _, ns = ...

local L = ns.L
local Messages = ns.addon:NewModule("Messages", "AceTimer-3.0")
ns.Messages = Messages

local DEFAULT_WINDOW = 15
local WHISPER_GAP = 1.2

local WHISPERS = {
  quote = L["Portal to {city} is {price}. Inviting you now - trade me the {price} and I open it."],
  ask = L["Portals are {price}. Inviting you now - where to? {cities}"],
  quoteHeld = L["Portal to {city} is {price}. A portal is open right now - I invite you as soon as it closes."],
  askHeld = L["Portals are {price}. A portal is open right now - I invite you as soon as it closes. Where to? {cities}"],
  mineHeld = L["I keep the group so everyone gets the portal. A portal is open right now - I invite you when it closes. It is {price}."],
  askPaid = L["Got your {paid}, thanks! Where to? {cities}"],
  unknown = L["I can't open that one. I have: {cities}"],
  offer = L["Hi! I can open a portal from {where} to {city} for {price}. Whisper me 'inv' and I invite you."],
  offerAny = L["Hi! Mage in {where} - portals to {cities} for {price}. Whisper me the city and I invite you."],
  which = L["Which one - {options}?"],
  confirm = L["{city} it is - {price}, trade me and I open it."],
  confirmPaid = L["{city} it is."],
  mine = L["I keep the group so everyone gets the portal - inviting you instead. It is {price}."],
  elsewhere = L["I am in {where}, so I can only port from here. I have: {cities}"],
  short = L["Got {paid}, the portal is {price} - {missing} more please."],
  busy = L["You are in a group already. Leave it and I invite you again automatically."],
  busyAsk = L["You are in a group already. Leave it and whisper me, I invite you right away."],
  thanks = L["Thanks! Your portal to {city} opens in a moment."],
  thanksOpen = L["Thanks! The portal to {city} is open now - click it."],
  open = L["Portal to {city} is open. Safe travels!"],
  noRunes = L["Sorry, I am out of runes right now."],
  wrongCity = L["You are in {zone} and I am in {where}, so I can't port you from here. Please leave the group."],
}

local OPTIONAL = {
  quote = true, mine = true, confirm = true, confirmPaid = true, thanks = true, thanksOpen = true, open = true,
}

local ADS_ONE = {
  L["WTS Portal from {where} to {city} - {price}. Whisper me \"inv\" for an instant invite."],
  L["WTS Mage portal from {where} to {city} for {price}. /w me \"inv\", the invite is instant."],
  L["WTS Portal {where} > {city}, {price}. Whisper me \"inv\" and I invite you right away."],
}

local ADS_MANY = {
  L["WTS Portals from {where} to {cities} - {price} each. Whisper me the city for an instant invite."],
  L["WTS Mage portals from {where} to {cities}, {price} each. /w me the city, the invite is instant."],
  L["WTS Portals out of {where}: {cities}, {price} each. Whisper me the city and I invite you right away."],
}

local repliedAt = {}
local outbox = {}
local pumping = false

local function values(customer)
  local price = ns.db.profile.price
  local portal = ns.Portals:Get(customer.dest)
  return {
    price = ns.Money.Text(price),
    city = portal and portal.name or "",
    cities = ns.Portals:Cities(),
    options = ns.Portals:Choices(),
    where = ns.Portals:Where(),
    zone = customer.zone or "",
    paid = ns.Money.Text(customer.paid),
    missing = ns.Money.Text(price - customer.paid),
  }
end

local function custom()
  return ns.db.profile.whisperText
end

function Messages:Default(key)
  return WHISPERS[key]
end

function Messages:Text(key)
  return custom()[key] or WHISPERS[key]
end

function Messages:IsCustom(key)
  return custom()[key] ~= nil
end

function Messages:SetText(key, text)
  if not WHISPERS[key] then return end
  text = table.concat(ns.Templates.Lines(text), "\n")
  custom()[key] = (text ~= "" and text ~= WHISPERS[key]) and text or nil
end

local function silenced()
  return ns.db.profile.whisperOff
end

function Messages:CanTurnOff(key)
  return OPTIONAL[key] == true
end

function Messages:IsOn(key)
  return not OPTIONAL[key] or not silenced()[key]
end

function Messages:Turn(key, on)
  if OPTIONAL[key] then silenced()[key] = not on or nil end
end

function Messages:Pump()
  if not ns.Session:IsOpen() then outbox = {} end
  local item = table.remove(outbox, 1)
  if not item then
    pumping = false
    return
  end
  ns.SendWhisper(item.text, item.to)
  self:ScheduleTimer("Pump", WHISPER_GAP)
end

function Messages:Whisper(to, text)
  if not ns.Session:IsOpen() then return end
  outbox[#outbox + 1] = { to = to, text = text }
  if pumping then return end
  pumping = true
  self:Pump()
end

function Messages:Reply(customer, template, window)
  if not ns.Session:IsOpen() or not self:IsOn(template) then return end
  local id = customer.key .. ":" .. template
  local now = GetTime()
  if repliedAt[id] and now - repliedAt[id] < (window or DEFAULT_WINDOW) then return end
  repliedAt[id] = now
  local line = ns.Templates.Pick(self:Text(template))
  if line then self:Whisper(customer.name, ns.Templates.ChatLine(line, values(customer))) end
end

function Messages:Ad(index)
  local template = ns.db.profile.adText
  if ns.Templates.IsBlank(template) then
    local lines = ns.Portals:Count() == 1 and ADS_ONE or ADS_MANY
    template = lines[index % #lines + 1]
  end
  local first = ns.Portals:First()
  return ns.Templates.ChatLine(template, {
    price = ns.Money.Text(ns.db.profile.price),
    city = first and first.name or "",
    cities = ns.Portals:Cities(),
    where = ns.Portals:Where(),
  })
end
