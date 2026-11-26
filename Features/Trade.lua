local _, ns = ...

local L = ns.L
local Trade = ns.addon:NewModule("Trade", "AceEvent-3.0", "AceTimer-3.0")
ns.Trade = Trade

local Customers = ns.Customers

local KEEP_AFTER_CLOSE = 2
local MONEY_SETTLE = 0.5

local current

local function settlePayment(customer, wasPaid)
  if not Customers:HasPaid(customer) then
    ns.Messages:Reply(customer, "short", 5)
    return
  end
  if ns.db.profile.paidSound and not wasPaid then ns.PlayCoins() end
  if not customer.dest then
    customer.asked = true
    ns.Messages:Reply(customer, "askPaid", 30)
  end
end

local function credit(name, amount)
  if not name or amount <= 0 then return end
  local key = ns.Key(name)
  local customer = Customers:Find(key)
  if not customer then
    if not ns.Portals:Any() or not ns.Group:Has(key) then return end
    customer = Customers:Add(name, "trade")
  end
  local wasPaid = Customers:HasPaid(customer)
  customer.paid = customer.paid + amount
  ns.Session:Earn(amount)
  settlePayment(customer, wasPaid)
  ns.Group:Sync()
  local paid = Customers:HasPaid(customer)
  if not customer.unit and paid then ns.Group:Invite(customer) end
  if not wasPaid and customer.dest and paid then ns.Group:Thank(customer) end
end

local function readMoney(getter)
  if not getter then return nil end
  local ok, amount = pcall(getter)
  return ok and ns.Number(amount) or nil
end

function Trade:Read()
  if not current or current.closed then return end
  current.offered = readMoney(GetTargetTradeMoney) or current.offered
  current.given = readMoney(GetPlayerTradeMoney) or current.given
  ns.Changed()
end

function Trade:TRADE_SHOW()
  local name = ns.UnitFullName("NPC")
  if not name and TradeFrameRecipientNameText then name = ns.Text(TradeFrameRecipientNameText:GetText()) end
  current = { name = name, offered = 0, given = 0, before = GetMoney() }
  self:Read()
  ns.Changed()
end

function Trade:Close()
  local trade = current
  if not trade or trade.closed then return end
  trade.closed = true
  self:ScheduleTimer(function()
    if current == trade then
      current = nil
      ns.Changed()
    end
  end, KEEP_AFTER_CLOSE)
  ns.Changed()
end

local function saysTradeComplete(...)
  for i = 1, select("#", ...) do
    local value = select(i, ...)
    if not ns.IsSecret(value) and value == ERR_TRADE_COMPLETE then return true end
  end
  return false
end

function Trade:UI_INFO_MESSAGE(_, ...)
  local trade = current
  if not trade or trade.done or not saysTradeComplete(...) then return end
  trade.done = true
  if trade.offered > 0 then
    credit(trade.name, trade.offered)
    return
  end
  self:ScheduleTimer(function()
    credit(trade.name, GetMoney() - trade.before + trade.given)
  end, MONEY_SETTLE)
end

function Trade:Line()
  local trade = current
  if not trade or trade.closed or not trade.name then return nil end
  local customer = Customers:Find(ns.Key(trade.name))
  local owed = ns.db.profile.price - (customer and customer.paid or 0)
  local offer = string.format(L["%s offers %s"], trade.name, ns.Money.Text(trade.offered))
  if trade.offered >= owed then return string.format(L["%s - enough, accept."], offer), "good" end
  return string.format(L["%s - %s short."], offer, ns.Money.Text(owed - trade.offered)), "bad"
end

function Trade:OnEnable()
  self:RegisterEvent("TRADE_SHOW")
  self:RegisterEvent("TRADE_MONEY_CHANGED", "Read")
  self:RegisterEvent("TRADE_ACCEPT_UPDATE", "Read")
  self:RegisterEvent("TRADE_TARGET_ITEM_CHANGED", "Read")
  self:RegisterEvent("TRADE_CLOSED", "Close")
  self:RegisterEvent("TRADE_REQUEST_CANCEL", "Close")
  self:RegisterEvent("UI_INFO_MESSAGE")
end
