local _, ns = ...

local L = ns.L
local Settings = ns.UI.Settings

local Commands = ns.addon:NewModule("Commands", "AceConsole-3.0")
ns.Commands = Commands

local HELP = {
  L["/ps - show or hide the window"],
  L["/ps open, /ps close - start or stop answering requests"],
  L["/ps price 40 - price in silver (also 1g 20s)"],
  L["/ps key F5, /ps key none - key for the portal button"],
  L["/ps block Name, /ps unblock Name"],
  L["/ps earnings - what you made each day"],
  L["/ps stats - earnings in chat"],
  L["/ps minimap - show or hide the minimap button"],
  L["/ps log - what was done with each message, ready to copy"],
  L["/ps reset - every setting back to the start, earnings stay"],
  L["/ps setup - the first steps again: price, key, food and water, pickups"],
  L["/ps receipt - the receipt of your last shift"],
  L["/ps new - what is new in this version"],
}

local function printHelp()
  for _, line in ipairs(HELP) do ns.Print(line) end
end

local function printStats()
  local stats, day = ns.db.global.stats, ns.Database.Today()
  local coins = ns.Money.Text
  ns.Print(string.format(L["Today %s from %d portals."], coins(day.gold), day.count))
  ns.Print(string.format(L["All time %s from %d portals, %s of it tips."], coins(stats.total), stats.count,
    coins(stats.tips)))
  local printed = {}
  for _, portal in ipairs(ns.PORTALS) do
    local count = stats.cities[portal.key]
    if count and not printed[portal.key] then
      printed[portal.key] = true
      ns.Print(portal.name .. ": " .. count)
    end
  end
end

local function setPrice(text)
  local price = ns.Money.Text(ns.db.profile.price)
  if not Settings.SetPrice(text) then
    ns.Print(string.format(L["Price is %s. Set it with /ps price 40"], price))
    return
  end
  Settings.Changed()
  ns.Print(string.format(L["Price is now %s."], ns.Money.Text(ns.db.profile.price)))
end

local function setKey(text)
  Settings.SetKey(text)
  Settings.Changed()
  local key = ns.db.profile.castKey
  ns.Print(key == "" and L["Portal key removed."] or string.format(L["Portal key is %s."], key))
end

local function block(name)
  if name == "" then return printHelp() end
  ns.Group:Block(name)
  ns.Print(string.format(L["%s is blocked."], name))
end

local function unblock(name)
  if name == "" then return printHelp() end
  ns.Group:Unblock(name)
  ns.Print(string.format(L["%s is no longer blocked."], name))
end

local function reset(rest)
  if string.lower(rest) ~= "yes" then
    ns.Print(L["This sets prices, switches, whispers, ads and your key back to the start. Type /ps reset yes"])
    return
  end
  Settings.ResetSettings()
end

local COMMANDS = {
  [""] = function() ns.MainWindow:Toggle() end,
  open = function() ns.Session:SetOpen(true) end,
  close = function() ns.Session:SetOpen(false) end,
  price = setPrice,
  key = setKey,
  block = block,
  unblock = unblock,
  stats = printStats,
  earnings = function() ns.Earnings:Toggle() end,
  minimap = function() ns.Broker:ToggleIcon() end,
  log = function() ns.LogWindow:Show() end,
  reset = reset,
  setup = function() ns.Setup:Show() end,
  receipt = function() ns.Receipt:ShowLatest() end,
  new = function() ns.WhatsNew:Show() end,
  demo = function() ns.Demo:Toggle() end,
}

function Commands:Run(input)
  local command, rest = string.match(input or "", "^%s*(%S*)%s*(.-)%s*$")
  local run = COMMANDS[string.lower(command or "")] or printHelp
  run(rest or "")
end

function Commands:OnEnable()
  self:RegisterChatCommand("ps", "Run")
  self:RegisterChatCommand("portalshop", "Run")
end
