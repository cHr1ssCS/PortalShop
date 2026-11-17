local _, ns = ...

local Shop = ns.Shop

local LOG_LINES = 15

local function printStats()
  local stats, day = ns.db.stats, ns.Today()
  ns.Print("Today " .. ns.Coins(day.gold) .. " from " .. day.count .. " portals.")
  ns.Print("All time " .. ns.Coins(stats.total) .. " from " .. stats.count .. " portals, " ..
    ns.Coins(stats.tips) .. " of it tips.")
  local printed = {}
  for _, portal in ipairs(ns.PORTALS) do
    local count = stats.cities[portal.key]
    if count and not printed[portal.key] then
      printed[portal.key] = true
      ns.Print(portal.name .. ": " .. count)
    end
  end
end

local function printLog()
  local list = ns.db.log
  if #list == 0 then
    ns.Print("Nothing logged yet.")
    return
  end
  for i = math.max(1, #list - LOG_LINES + 1), #list do
    local entry = list[i]
    ns.Print(entry.at .. " " .. entry.where .. " " .. entry.from .. ": " .. entry.text ..
      " |cff73b8ff" .. entry.result .. "|r")
  end
end

local function printHelp()
  ns.Print("/ps - show or hide the window")
  ns.Print("/ps open, /ps close - start or stop answering requests")
  ns.Print("/ps price 40 - price in silver (also 1g 20s)")
  ns.Print("/ps key F5, /ps key none - key for the portal button")
  ns.Print("/ps block Name, /ps unblock Name")
  ns.Print("/ps stats - earnings")
  ns.Print("/ps log - last messages and what was done with them")
end

local function setPrice(text)
  local copper = ns.ParseCoins(text)
  if not copper or copper <= 0 then
    ns.Print("Price is " .. ns.Coins(ns.db.price) .. ". Set it with /ps price 40")
    return
  end
  ns.db.price = copper
  ns.Print("Price is now " .. ns.Coins(copper) .. ".")
  ns.Changed()
end

local function setKey(text)
  ns.db.castKey = (text == "" or string.lower(text) == "none") and "" or string.upper(text)
  ns.ApplyKey()
  ns.Print(ns.db.castKey == "" and "Portal key removed." or ("Portal key is " .. ns.db.castKey .. "."))
end

local function block(name)
  if name == "" then return printHelp() end
  Shop.Block(name)
  ns.Print(name .. " is blocked.")
end

local function unblock(name)
  if name == "" then return printHelp() end
  ns.db.blocked[ns.Key(name)] = nil
  ns.Print(name .. " is no longer blocked.")
end

local COMMANDS = {
  [""] = function() ns.Toggle() end,
  open = function() Shop.SetOpen(true) end,
  close = function() Shop.SetOpen(false) end,
  price = setPrice,
  key = setKey,
  block = block,
  unblock = unblock,
  stats = printStats,
  log = printLog,
  demo = function() Shop.ToggleDemo() end,
}

SLASH_PORTALSHOP1 = "/ps"
SLASH_PORTALSHOP2 = "/portalshop"
SlashCmdList.PORTALSHOP = function(input)
  local command, rest = string.match(input or "", "^%s*(%S*)%s*(.-)%s*$")
  local run = COMMANDS[string.lower(command or "")] or printHelp
  run(rest or "")
end
