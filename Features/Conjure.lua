local _, ns = ...

local Conjure = {}
ns.Conjure = Conjure

local function partnerLevel(key)
  local trade = ns.Trade:Current()
  if trade and trade.name and ns.Key(trade.name) == key then return trade.level end
  return nil
end

local function groupLevel(key)
  local customer = ns.Customers:Find(key)
  return customer and customer.unit and ns.UnitLevel(customer.unit) or nil
end

function Conjure.LevelOf(order, kind)
  local cap = ns.Conjured.MAX_LEVEL
  local level = partnerLevel(order.key) or groupLevel(order.key) or cap
  return math.min(level, ns.Supplies.Level(order, kind) or cap)
end

local function usable(kind, level, floor)
  local total = 0
  for _, entry in ipairs(ns.Conjured.RANKS[kind]) do
    if entry.level <= level and entry.level >= floor then total = total + ns.Stock.Count(entry) end
  end
  return total
end

local function known(entry)
  return ns.SpellKnown(entry.spell)
end

local function add(needs, bySpell, entry, missing, name)
  local need = bySpell[entry.spell]
  if not need then
    need = { entry = entry, missing = 0, names = {} }
    bySpell[entry.spell] = need
    needs[#needs + 1] = need
  end
  need.missing = need.missing + missing
  need.names[#need.names + 1] = name
end

function Conjure.Needs()
  local needs, bySpell = {}, {}
  if not ns.Supplies:On() then return needs end
  for _, order in ipairs(ns.Supplies:All()) do
    if not order.demo then
      for _, kind in ipairs(ns.Conjured.KINDS) do
        local level = Conjure.LevelOf(order, kind)
        local floor = ns.Supplies.Floor(order, kind, level)
        local missing = ns.Conjured.Items(order[kind]) - usable(kind, level, floor)
        local entry = missing > 0 and ns.Conjured.Best(kind, level, known)
        if entry and entry.level >= floor then add(needs, bySpell, entry, missing, order.name) end
      end
    end
  end
  return needs
end

function Conjure.Promise(order, kind)
  if not ns.Supplies.Level(order, kind) then return nil end
  local level = Conjure.LevelOf(order, kind)
  local entry, asked = ns.Stock.Offer(kind, level), ns.Conjured.Best(kind, level)
  return entry, entry ~= nil and asked ~= nil and entry.rank < asked.rank
end

function Conjure.Key(needs)
  local parts = {}
  for i, need in ipairs(needs) do parts[i] = need.entry.spell end
  return table.concat(parts, ",")
end
