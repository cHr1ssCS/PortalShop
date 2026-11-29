local _, ns = ...

local L = ns.L
local Freeload = ns.addon:NewModule("Freeload", "AceEvent-3.0", "AceTimer-3.0")
ns.Freeload = Freeload

local WATCH_SECONDS = 90
local CHECK_EVERY = 1
local NOTICE_SECONDS = 60

local watched = {}
local ticker

local function inCity(unit, portal)
  local _, name = ns.CityOf(unit)
  return name ~= nil and string.lower(name) == string.lower(portal.name)
end

local function catch(watch)
  local customer, portal = watch.customer, watch.portal
  ns.Log.Add("portal", customer.name, portal.name, L["took the portal without paying"])
  ns.Group:Block(customer.name, ns.Reports.UNPAID, portal.key, true)
  local text = L["%s took your portal to %s without paying. Blocked. Click here to undo."]
  ns.Notify(string.format(text, customer.name, portal.name), "bad", NOTICE_SECONDS, function()
    ns.Group:Unblock(customer.name)
    ns.Notify(string.format(L["%s is no longer blocked."], customer.name), "info")
  end)
end

local function settled(watch, now)
  local customer = watch.customer
  if now > watch.ends or not customer.unit or ns.Customers:HasPaid(customer) then return true end
  if ns.Customers:Find(customer.key) ~= customer then return true end
  if not inCity(customer.unit, watch.portal) then return false end
  catch(watch)
  return true
end

function Freeload:Stop()
  if ticker then self:CancelTimer(ticker) end
  ticker = nil
end

function Freeload:Check()
  local now = GetTime()
  for key, watch in pairs(watched) do
    if settled(watch, now) then watched[key] = nil end
  end
  if not next(watched) then self:Stop() end
end

local function watchable(customer, portal)
  if not customer.unit or customer.demo or ns.Customers:HasPaid(customer) then return false end
  return not inCity(customer.unit, portal)
end

local function sold(portal)
  for _, customer in ipairs(ns.Customers:All()) do
    if customer.unit and customer.dest == portal.key and ns.Customers:HasPaid(customer) then return true end
  end
  return false
end

function Freeload:OnPortalOpened(_, key)
  local portal = ns.PortalByKey(key)
  if not portal or ns.Demo:Active() or not sold(portal) then return end
  local ends = GetTime() + WATCH_SECONDS
  for _, customer in ipairs(ns.Customers:All()) do
    if watchable(customer, portal) then
      watched[customer.key] = { customer = customer, portal = portal, ends = ends }
    end
  end
  if next(watched) and not ticker then ticker = self:ScheduleRepeatingTimer("Check", CHECK_EVERY) end
end

function Freeload:OnEnable()
  self:RegisterMessage(ns.PORTAL_OPENED, "OnPortalOpened")
end
