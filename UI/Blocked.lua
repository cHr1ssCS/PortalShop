local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C

local INSET = 14
local ROW_HEIGHT = 46
local DATE_FORMAT = "%d %b"
local SCROLL_STEP = ROW_HEIGHT * 2
local UNBLOCK_WIDTH = 80
local CLEAR_WIDTH = 140
local WIDTH = ns.Hub.BODY_WIDTH - INSET * 2

local child, empty
local rows = {}

local function names()
  local sorted = {}
  for key, name in pairs(ns.db.global.blocked) do sorted[#sorted + 1] = { key = key, name = name } end
  table.sort(sorted, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
  return sorted
end

local function reasonText(key)
  local info = ns.Reports.InfoOf(key)
  if not info then return "" end
  local when = date(DATE_FORMAT, info.at)
  if info.reason ~= ns.Reports.UNPAID then return string.format(L["Blocked by you on %s"], when) end
  local portal = ns.PortalByKey(info.city)
  return string.format(L["Took your portal to %s without paying, %s"], portal and portal.name or L["a city"], when)
end

local function buildRow(index)
  local row = CreateFrame("Frame", nil, child)
  row:SetSize(WIDTH, ROW_HEIGHT)
  row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
  if index > 1 then
    local rule = row:CreateTexture(nil, "BORDER")
    rule:SetPoint("TOPLEFT")
    rule:SetPoint("TOPRIGHT")
    rule:SetHeight(1)
    UI.Paint(rule, C.line)
  end
  row.name = UI.Title(row, 14, C.text)
  row.name:SetPoint("TOPLEFT", 14, -8)
  row.reason = UI.Label(row, 12, C.dim)
  row.reason:SetPoint("TOPLEFT", 14, -26)
  local unblock = CreateFrame("Button", nil, row)
  unblock:SetSize(UNBLOCK_WIDTH, 24)
  unblock:SetPoint("RIGHT", -12, 0)
  local label = UI.Title(unblock, 13, C.accent, "RIGHT")
  label:SetPoint("RIGHT")
  label:SetText(L["Unblock"])
  unblock:HookScript("OnEnter", function() UI.Color(label, C.text) end)
  unblock:HookScript("OnLeave", function() UI.Color(label, C.accent) end)
  unblock:SetScript("OnClick", function()
    ns.Group:Unblock(row.who)
    ns.Changed()
  end)
  rows[index] = row
  return row
end

local function refresh()
  if not child then return end
  local list = names()
  for i, entry in ipairs(list) do
    local row = rows[i] or buildRow(i)
    row.who = entry.name
    row.name:SetText(entry.name)
    row.reason:SetText(reasonText(entry.key))
    row:Show()
  end
  for i = #list + 1, #rows do rows[i]:Hide() end
  child:SetHeight(math.max(1, #list * ROW_HEIGHT))
  empty:SetShown(#list == 0)
end

local function build(page)
  local card = CreateFrame("Frame", nil, page)
  card:SetPoint("TOPLEFT", INSET, -8)
  card:SetPoint("BOTTOMRIGHT", -INSET, 8)
  UI.Card(card, 8)
  local scroll = CreateFrame("ScrollFrame", nil, card)
  scroll:SetPoint("TOPLEFT", 0, -2)
  scroll:SetPoint("BOTTOMRIGHT", 0, 2)
  UI.Scroll(scroll, SCROLL_STEP)
  child = CreateFrame("Frame", nil, scroll)
  child:SetSize(WIDTH, 1)
  scroll:SetScrollChild(child)
  empty = UI.Wrapped(UI.Label(card, 14, C.dim), WIDTH - 28)
  empty:SetPoint("TOPLEFT", 14, -14)
  empty:SetText(L["Nobody is blocked. Shift-click the X next to a customer to block them."])
end

local function clearButton(holder)
  local button = UI.ShiftButton(holder, L["Clear block list"], CLEAR_WIDTH, C.soft,
    L["Shift-click Clear block list to unblock everyone."], UI.Settings.ClearBlocked)
  button:SetPoint("LEFT", INSET, 0)
  return INSET + CLEAR_WIDTH + 12
end

local function count()
  local total = 0
  for _ in pairs(ns.db.global.blocked) do total = total + 1 end
  return total > 0 and tostring(total) or ""
end

ns.Hub:AddPage({
  key = "blocked", name = L["Blocked players"], subtitle = L["They get no answer and no invite."],
  note = L["Shift-click to unblock everyone."], build = build, show = refresh, refresh = refresh,
  footer = clearButton, count = count,
})
