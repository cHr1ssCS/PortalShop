local _, ns = ...

local Shop = ns.Shop
local Messages = {}
ns.Messages = Messages

local CHAT_LIMIT = 255
local DEFAULT_WINDOW = 15

local WHISPERS = {
  quote = "Portal to {city} is {price}. Inviting you now - trade me the {price} and I open it.",
  ask = "Portals are {price}. Inviting you now - where to? {cities}",
  quoteHeld = "Portal to {city} is {price}. A portal is open right now - I invite you as soon as it closes.",
  askHeld = "Portals are {price}. A portal is open right now - I invite you as soon as it closes. Where to? {cities}",
  mineHeld = "I keep the group so everyone gets the portal. A portal is open right now - I invite you when it closes. It is {price}.",
  askPaid = "Got your {paid}, thanks! Where to? {cities}",
  unknown = "I can't open that one. I have: {cities}",
  offer = "Hi! I can open a portal from {where} to {city} for {price}. Whisper me 'inv' and I invite you.",
  offerAny = "Hi! Mage in {where} - portals to {cities} for {price}. Whisper me the city and I invite you.",
  which = "Which one - {options}?",
  confirm = "{city} it is - {price}, trade me and I open it.",
  confirmPaid = "{city} it is.",
  mine = "I keep the group so everyone gets the portal - inviting you instead. It is {price}.",
  elsewhere = "I am in {where}, so I can only port from here. I have: {cities}",
  short = "Got {paid}, the portal is {price} - {missing} more please.",
  busy = "You are in a group already. Leave it and I invite you again automatically.",
  thanks = "Thanks! Your portal to {city} opens in a moment.",
  thanksOpen = "Thanks! The portal to {city} is open now - click it.",
  open = "Portal to {city} is open. Safe travels!",
  noRunes = "Sorry, I am out of runes right now.",
  wrongCity = "You are in {zone} and I am in {where}, so I can't port you from here. Please leave the group.",
}

local ADS_ONE = {
  "WTS Portal from {where} to {city} - {price}. Whisper me \"inv\" for an instant invite.",
  "WTS Mage portal from {where} to {city} for {price}. /w me \"inv\", the invite is instant.",
  "WTS Portal {where} > {city}, {price}. Whisper me \"inv\" and I invite you right away.",
}

local ADS_MANY = {
  "WTS Portals from {where} to {cities} - {price} each. Whisper me the city for an instant invite.",
  "WTS Mage portals from {where} to {cities}, {price} each. /w me the city, the invite is instant.",
  "WTS Portals out of {where}: {cities}, {price} each. Whisper me the city and I invite you right away.",
}

local repliedAt = {}

local function values(customer)
  local price = ns.db.price
  local portal = customer.dest and Shop.offeredByKey[customer.dest]
  return {
    price = ns.Coins(price),
    city = portal and portal.name or "",
    cities = Shop.Cities(),
    options = Shop.Options(),
    where = Shop.Where(),
    zone = customer.zone or "",
    paid = ns.Coins(customer.paid),
    missing = ns.Coins(price - customer.paid),
  }
end

function Messages.Reply(customer, template, window)
  if not ns.open then return end
  local id = customer.key .. ":" .. template
  local now = GetTime()
  if repliedAt[id] and now - repliedAt[id] < (window or DEFAULT_WINDOW) then return end
  repliedAt[id] = now
  ns.Whisper(customer.name, ns.Fill(WHISPERS[template], values(customer)))
end

function Messages.Ad(index)
  local template = ns.db.adText
  if string.gsub(template, "%s+", "") == "" then
    local lines = #Shop.offered == 1 and ADS_ONE or ADS_MANY
    template = lines[index % #lines + 1]
  end
  local first = Shop.offered[1]
  local text = ns.Fill(template, {
    price = ns.Coins(ns.db.price),
    city = first and first.name or "",
    cities = Shop.Cities(),
    where = Shop.Where(),
  })
  return string.sub(text, 1, CHAT_LIMIT)
end
