local _, ns = ...

local Shop = ns.Shop

local FIGURES = { gold = 96500, count = 23, rate = 31200, adIn = 46 }
local NOTICE_SECONDS = 3600
local HISTORY_DAYS = 44
local CLOSED_DAYS = { [6] = true, [13] = true, [27] = true, [34] = true }
local CITY_WEIGHTS = { 0.54, 0.31, 0.15 }
local TIPS = { { 0.08, 1000 }, { 0.16, 500 }, { 0.18, 6000 } }
local TODAY_SALES = 23
local TODAY_OPEN = 185 * 60

local function random(seed)
  local state = seed
  return function()
    state = (state * 16807) % 2147483647
    return state / 2147483647
  end
end

local function pickCity(cities, roll)
  local reach = 0
  for i, key in ipairs(cities) do
    reach = reach + (CITY_WEIGHTS[i] or 0.1)
    if roll < reach then return key end
  end
  return cities[#cities]
end

local function pickTip(roll)
  for _, tip in ipairs(TIPS) do
    if roll < tip[1] then return tip[2] end
  end
  return 0
end

local function demoDay(ago, cities, now)
  local stamp = now - ago * 86400
  local parts = date("*t", stamp)
  local roll = random(ago * 7919 + 17)
  local busy = parts.wday == 1 or parts.wday == 6 or parts.wday == 7
  local midnight = stamp - parts.hour * 3600 - parts.min * 60 - parts.sec
  local start = midnight + math.floor((15.5 + roll() * 3.5) * 12) * 300
  local length = math.floor((1.6 + roll() * (busy and 3.4 or 2.4)) * 12) * 300
  local count = math.max(4, math.floor(length / 3600 * (busy and 8.5 or 6) * (0.75 + roll() * 0.5) + 0.5))
  if ago == 0 then
    start, length, count = now - TODAY_OPEN, TODAY_OPEN, TODAY_SALES
  end
  local times = {}
  for i = 1, count do times[i] = start + 120 + math.floor(roll() * (length - 240)) end
  table.sort(times)
  local day = { gold = 0, count = count, tips = 0, open = length, first = start, last = start + length, sales = {} }
  for i, at in ipairs(times) do
    local tip = pickTip(roll())
    local gold = ns.db.price + tip
    day.sales[i] = { at = at, city = pickCity(cities, roll()), gold = gold, tip = tip }
    day.gold = day.gold + gold
    day.tips = day.tips + tip
  end
  return ns.DayKey(stamp), day
end

local function history()
  local cities, days, now = {}, {}, time()
  for _, portal in ipairs(Shop.offered) do cities[#cities + 1] = portal.key end
  for ago = HISTORY_DAYS, 0, -1 do
    if not CLOSED_DAYS[ago] then
      local key, day = demoDay(ago, cities, now)
      days[key] = day
    end
  end
  return days
end

local CAST = {
  { name = "Mira Dawnfield", status = "paid", share = 1 },
  { name = "Torek Ashmane", status = "paid", share = 1.25 },
  { name = "Bexa Quill", status = "joined", share = 0.5 },
  { name = "Odran Vale", status = "joined", share = 0 },
  { name = "Sefi Marrow", status = "invited", share = 0 },
  { name = "Lun Faroe", status = "lead", share = 0, offered = true, other = true },
}

local function clear()
  for i = #Shop.queue, 1, -1 do
    if Shop.queue[i].demo then Shop.Drop(Shop.queue[i]) end
  end
  Shop.demo = nil
  Shop.SetNotice(nil)
end

local function stage()
  local first = Shop.offered[1]
  local second = Shop.offered[2] or first
  FIGURES.days = history()
  local today = FIGURES.days[ns.DayKey()]
  FIGURES.gold, FIGURES.count = today.gold, today.count
  Shop.demo = FIGURES
  for _, role in ipairs(CAST) do
    local customer = Shop.Add(role.name, "demo")
    customer.demo = true
    customer.dest = (role.other and second or first).key
    customer.paid = math.floor(ns.db.price * role.share)
    customer.offered = role.offered
    Shop.SetStatus(customer, role.status)
  end
  Shop.SetNotice("Bexa Quill offers " .. ns.Coins(ns.db.price / 2) .. " - " .. ns.Coins(ns.db.price / 2) .. " short.",
    "bad", NOTICE_SECONDS)
end

function Shop.ToggleDemo()
  if Shop.demo then
    clear()
    ns.Print("Demo off.")
  elseif #Shop.offered == 0 then
    ns.Print("The demo needs a character that knows a portal spell.")
  else
    stage()
    ns.Print("Demo on. Nothing is sent and the button casts nothing. /ps demo again to end it.")
  end
  ns.Changed()
end
