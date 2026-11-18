local ADDON, ns = ...

local Shop = ns.Shop

local LOG_WIDTH = 620
local LOG_HEIGHT = 420
local LOG_SCROLL = 40

local logFrame, logBox
local logContent = ""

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

local function version()
  local read = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if not read then return "?" end
  local ok, value = pcall(read, ADDON, "Version")
  return ok and ns.Text(value) or "?"
end

local function logText()
  local lines = { "PortalShop " .. version() .. ", " .. date("%Y-%m-%d") .. ", in " .. Shop.Where() }
  for _, entry in ipairs(ns.db.log) do
    lines[#lines + 1] = entry.at .. " " .. entry.where .. " " .. entry.from .. ": \"" .. entry.text .. "\" " .. entry.result
  end
  return table.concat(lines, "\n")
end

local function buildLog()
  local UI, C = ns.UI, ns.UI.C
  logFrame = CreateFrame("Frame", "PortalShopLog", UIParent)
  logFrame:SetSize(LOG_WIDTH, LOG_HEIGHT)
  logFrame:SetPoint("CENTER")
  logFrame:SetFrameStrata("DIALOG")
  logFrame:SetClampedToScreen(true)
  logFrame:EnableMouse(true)
  logFrame:SetMovable(true)
  logFrame:RegisterForDrag("LeftButton")
  logFrame:SetScript("OnDragStart", logFrame.StartMoving)
  logFrame:SetScript("OnDragStop", logFrame.StopMovingOrSizing)
  UI.Window(logFrame)

  local title = UI.Title(logFrame, 18, C.text)
  title:SetPoint("TOPLEFT", 16, -15)
  title:SetText("Log")
  local hint = UI.Label(logFrame, 13, C.dim)
  hint:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 10, 1)
  hint:SetText("All selected. Press Ctrl+C to copy.")
  local close = UI.Close(logFrame, function() logFrame:Hide() end)
  close:SetPoint("TOPRIGHT", -8, -9)

  local well = CreateFrame("Frame", nil, logFrame)
  well:SetPoint("TOPLEFT", 14, -46)
  well:SetPoint("BOTTOMRIGHT", -14, 14)
  UI.Round(well, 8):SetColor(C.surface)

  local scroll = CreateFrame("ScrollFrame", nil, well)
  scroll:SetPoint("TOPLEFT", 12, -10)
  scroll:SetPoint("BOTTOMRIGHT", -12, 10)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    local range = self:GetVerticalScrollRange()
    self:SetVerticalScroll(math.max(0, math.min(range, self:GetVerticalScroll() - delta * LOG_SCROLL)))
  end)

  logBox = CreateFrame("EditBox", "PortalShopLogText", scroll)
  logBox:SetMultiLine(true)
  logBox:SetAutoFocus(false)
  logBox:SetMaxLetters(0)
  logBox:SetFontObject("ChatFontNormal")
  logBox:SetFont(UI.BODY_FONT, 13, "")
  logBox:SetTextColor(C.soft[1], C.soft[2], C.soft[3])
  logBox:SetWidth(LOG_WIDTH - 52)
  scroll:SetScrollChild(logBox)
  logBox:SetScript("OnCursorChanged", function(_, _, y, _, height)
    local top, view = scroll:GetVerticalScroll(), scroll:GetHeight()
    y = -y
    if y < top then
      scroll:SetVerticalScroll(y)
    elseif y + height > top + view then
      scroll:SetVerticalScroll(y + height - view)
    end
  end)
  logBox:SetScript("OnTextChanged", function(self, typed)
    if not typed then return end
    self:SetText(logContent)
    self:HighlightText()
  end)
  logBox:SetScript("OnMouseUp", function(self) self:HighlightText() end)
  logBox:SetScript("OnEscapePressed", function() logFrame:Hide() end)
  logFrame:Hide()
end

local function showLog()
  if #ns.db.log == 0 then
    ns.Print("Nothing logged yet.")
    return
  end
  if not logFrame then buildLog() end
  logContent = logText()
  logBox:SetText(logContent)
  logFrame:Show()
  logBox:SetFocus()
  logBox:HighlightText()
end

local function printHelp()
  ns.Print("/ps - show or hide the window")
  ns.Print("/ps open, /ps close - start or stop answering requests")
  ns.Print("/ps price 40 - price in silver (also 1g 20s)")
  ns.Print("/ps key F5, /ps key none - key for the portal button")
  ns.Print("/ps block Name, /ps unblock Name")
  ns.Print("/ps earnings - what you made each day")
  ns.Print("/ps stats - earnings in chat")
  ns.Print("/ps minimap - show or hide the minimap button")
  ns.Print("/ps log - what was done with each message, ready to copy")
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
  earnings = function() ns.ToggleEarnings() end,
  minimap = function() ns.ToggleMinimap() end,
  log = showLog,
  demo = function() Shop.ToggleDemo() end,
}

SLASH_PORTALSHOP1 = "/ps"
SLASH_PORTALSHOP2 = "/portalshop"
SlashCmdList.PORTALSHOP = function(input)
  local command, rest = string.match(input or "", "^%s*(%S*)%s*(.-)%s*$")
  local run = COMMANDS[string.lower(command or "")] or printHelp
  run(rest or "")
end
