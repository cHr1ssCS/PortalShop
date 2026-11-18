local _, ns = ...

local Shop = ns.Shop
local reply = ns.Messages.Reply

local KEEP_AFTER_CLOSE = 2
local MONEY_SETTLE = 0.5

local function credit(name, amount)
  if not name or amount <= 0 then return end
  local key = ns.Key(name)
  local customer = Shop.Find(key)
  if not customer then
    if #Shop.offered == 0 or not Shop.InGroup(key) then return end
    customer = Shop.Add(name, "trade")
  end
  local wasPaid = Shop.HasPaid(customer)
  customer.paid = customer.paid + amount
  Shop.Earn(amount)
  if not Shop.HasPaid(customer) then
    reply(customer, "short", 5)
  else
    if ns.db.paidSound and not wasPaid then ns.PlayCoins() end
    if not customer.dest then
      customer.asked = true
      reply(customer, "askPaid", 30)
    end
  end
  Shop.SyncRoster()
  if not customer.unit and Shop.HasPaid(customer) then Shop.Invite(customer) end
  if not wasPaid and customer.dest and Shop.HasPaid(customer) then Shop.Thank(customer) end
end

local function readMoney(getter)
  if not getter then return nil end
  local ok, amount = pcall(getter)
  return ok and ns.Number(amount) or nil
end

local function readTrade()
  local trade = Shop.trade
  if not trade or trade.closed then return end
  trade.offered = readMoney(GetTargetTradeMoney) or trade.offered
  trade.given = readMoney(GetPlayerTradeMoney) or trade.given
  ns.Changed()
end

local function openTrade()
  local name = ns.UnitFullName("NPC")
  if not name and TradeFrameRecipientNameText then name = ns.Text(TradeFrameRecipientNameText:GetText()) end
  Shop.trade = { name = name, offered = 0, given = 0, before = GetMoney() }
  readTrade()
  ns.Changed()
end

local function closeTrade()
  local trade = Shop.trade
  if not trade or trade.closed then return end
  trade.closed = true
  C_Timer.After(KEEP_AFTER_CLOSE, function()
    if Shop.trade == trade then
      Shop.trade = nil
      ns.Changed()
    end
  end)
  ns.Changed()
end

local function saysTradeComplete(...)
  for i = 1, select("#", ...) do
    local value = select(i, ...)
    if not ns.IsSecret(value) and value == ERR_TRADE_COMPLETE then return true end
  end
  return false
end

local function finishTrade(...)
  local trade = Shop.trade
  if not trade or trade.done or not saysTradeComplete(...) then return end
  trade.done = true
  if trade.offered > 0 then
    credit(trade.name, trade.offered)
    return
  end
  C_Timer.After(MONEY_SETTLE, function()
    credit(trade.name, GetMoney() - trade.before + trade.given)
  end)
end

function Shop.TradeLine()
  local trade = Shop.trade
  if not trade or trade.closed or not trade.name then return nil end
  local customer = Shop.Find(ns.Key(trade.name))
  local owed = ns.db.price - (customer and customer.paid or 0)
  local offer = trade.name .. " offers " .. ns.Coins(trade.offered)
  if trade.offered >= owed then return offer .. " - enough, accept.", "good" end
  return offer .. " - " .. ns.Coins(owed - trade.offered) .. " short.", "bad"
end

ns.On("TRADE_SHOW", openTrade)
ns.On("TRADE_MONEY_CHANGED", readTrade)
ns.On("TRADE_ACCEPT_UPDATE", readTrade)
ns.On("TRADE_TARGET_ITEM_CHANGED", readTrade)
ns.On("TRADE_CLOSED", closeTrade)
ns.On("TRADE_REQUEST_CANCEL", closeTrade)
ns.On("UI_INFO_MESSAGE", finishTrade)
