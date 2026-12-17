local _, ns = ...

local L = ns.L
local Supplies = ns.addon:NewModule("Supplies", "AceTimer-3.0")
ns.Supplies = Supplies

local MAX_ORDERS = 10
local TICK_EVERY = 5
local EXPIRY = { whisper = 600, channel = 180 }
local DEFAULT_EXPIRY = 600
local SELLS = { water = "sellWater", food = "sellFood" }

local orders, byKey = {}, {}

function Supplies:Sells(kind)
  return ns.db.profile[SELLS[kind]] ~= false
end

function Supplies:On()
  return ns.db.profile.supplies == true and (self:Sells("water") or self:Sells("food"))
end

function Supplies:Keep(supply)
  if not supply then return nil end
  local kept, any, off = {}, false, nil
  for key, value in pairs(supply) do kept[key] = value end
  for _, kind in ipairs(ns.Conjured.KINDS) do
    if kept[kind] and not self:Sells(kind) then kept[kind], off = nil, kind end
    if kept[kind] then any = true end
  end
  if any or not off then return kept end
  return nil, off
end

function Supplies.OffText(kind)
  return kind == "water" and L["ignored: water is off"] or L["ignored: food is off"]
end

function Supplies:All()
  return orders
end

function Supplies:Visible()
  local list, demo = {}, ns.Demo:Active()
  for _, order in ipairs(orders) do
    if (order.demo == true) == demo and not ns.Customers:Find(order.key) then list[#list + 1] = order end
  end
  return list
end

function Supplies:Find(key)
  return key and byKey[key] or nil
end

local function fill(order, supply)
  local named = supply.levels or {}
  for _, kind in ipairs(ns.Conjured.KINDS) do
    if supply[kind] then
      order[kind] = math.min(ns.TRADE_SLOTS, supply[kind])
      local level = named[kind] or supply.level
      if level then
        order.levels = order.levels or {}
        order.levels[kind] = level
      end
    end
  end
  if supply.level then order.level = supply.level end
end

function Supplies.Level(order, kind)
  return order.levels and order.levels[kind] or order.level
end

function Supplies.Floor(kind, level)
  local offer = ns.Stock.Offer(kind, level)
  return offer and offer.level or 0
end

function Supplies:Add(name, source, class, supply)
  supply = self:Keep(supply)
  if not supply then return nil end
  local key = ns.Key(name)
  local order = byKey[key]
  if not order then
    if #orders >= MAX_ORDERS then return nil end
    order = { name = name, key = key, source = source, class = class, paid = 0 }
    byKey[key] = order
    orders[#orders + 1] = order
  end
  if source == "whisper" then order.source = source end
  fill(order, supply)
  order.since = GetTime()
  ns.Dispense:OrderChanged(order)
  return order
end

function Supplies:Drop(order)
  byKey[order.key] = nil
  for i = #orders, 1, -1 do
    if orders[i] == order then table.remove(orders, i) end
  end
end

function Supplies:Remove(order)
  self:Drop(order)
  ns.Changed()
end

function Supplies:Clear()
  orders, byKey = {}, {}
end

function Supplies:Price()
  if ns.TipsOnly() then return 0 end
  return ns.db.profile.supplyPrice
end

function Supplies:Stacks(order)
  local total = 0
  for _, kind in ipairs(ns.Conjured.KINDS) do total = total + (order[kind] or 0) end
  return total
end

function Supplies:Deliver(order, given)
  for _, kind in ipairs(ns.Conjured.KINDS) do
    local left = (order[kind] or 0) - math.ceil((given[kind] or 0) / ns.Conjured.STACK)
    order[kind] = left > 0 and left or nil
  end
  if self:Stacks(order) == 0 then self:Drop(order) end
end

local function delivered(order, goods)
  local got = { key = order.key, name = order.name, paid = 0 }
  for _, kind in ipairs(ns.Conjured.KINDS) do
    local stacks = math.ceil((goods[kind] or 0) / ns.Conjured.STACK)
    got[kind] = stacks > 0 and stacks or nil
  end
  return got
end

function Supplies:Sold(name, goods, gold, value, withPortal)
  if gold > 0 then ns.Session:RecordSupply(gold, value, goods) end
  local order = byKey[ns.Key(name)]
  if order then
    self:Deliver(order, goods)
    if not withPortal and gold >= value then ns.Messages:Reply(delivered(order, goods), "supplyThanks", 30) end
  end
  if not withPortal and gold > 0 and gold >= value and ns.db.profile.paidSound then ns.PlayCoins() end
  ns.Changed()
end

function Supplies:Touch(order)
  order.since = GetTime()
end

local function expired(order, on, now, trading)
  if order.demo then return false end
  if not on then return true end
  return order.key ~= trading and now - order.since > (EXPIRY[order.source] or DEFAULT_EXPIRY)
end

local function tradingKey()
  local trade = ns.Trade:Current()
  return trade and trade.name and ns.Key(trade.name) or nil
end

function Supplies:Tick()
  local on, now, trading = self:On(), GetTime(), tradingKey()
  for i = #orders, 1, -1 do
    if expired(orders[i], on, now, trading) then
      self:Drop(orders[i])
      ns.Changed()
    end
  end
end

function Supplies:OnEnable()
  self:ScheduleRepeatingTimer("Tick", TICK_EVERY)
end
