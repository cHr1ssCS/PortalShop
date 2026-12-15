local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Place = UI.Place

local WhatsNew = ns.addon:NewModule("WhatsNew", "AceEvent-3.0", "AceTimer-3.0")
ns.WhatsNew = WhatsNew

local NAME = "PortalShopWhatsNew"
local WIDTH = 460
local PAD = 24
local INNER = WIDTH - PAD * 2
local LIST_WIDTH = INNER - 10
local TEXT_X = 16
local TEXT_WIDTH = LIST_WIDTH - TEXT_X
local TOP = 76
local MAX_LIST = 380
local HEAD_HEIGHT = 30
local HEAD_GAP = 8
local ITEM_GAP = 9
local DOT = 5
local CHIP_WIDTH, CHIP_HEIGHT = 34, 16
local THUMB_WIDTH = 3
local MIN_THUMB = 24
local SCROLL_STEP = 40
local SWITCH_HEIGHT = 26
local FOOT_HEIGHT = 34
local BUTTON_WIDTH, BUTTON_HEIGHT = 96, 30
local SHOW_DELAY = 4
local MAX_SHOWN = 10
local DEFAULT_POINT = { "CENTER", UIParent, "CENTER", 0, 80 }

local frame, subtitle, switch, foot, scroll, child, thumb
local heads, items
local fresh, open = {}, {}
local pending

local function current()
  return ns.Version.Label(ns.AddonVersion())
end

local function released(entry)
  return ns.Version.Parse(entry.version) ~= nil
end

function WhatsNew.Log(version)
  local list = {}
  for _, entry in ipairs(ns.Changelog or {}) do
    local fits = not version or released(entry) and not ns.Version.Newer(entry.version, version)
    if fits and #list < MAX_SHOWN then list[#list + 1] = entry end
  end
  return list
end

function WhatsNew.Since(seen, version)
  local list = {}
  for _, entry in ipairs(WhatsNew.Log(version)) do
    local unseen
    if seen then unseen = ns.Version.Newer(entry.version, seen) else unseen = #list == 0 end
    if unseen then list[#list + 1] = entry end
  end
  return list
end

local function changesText(count)
  return count == 1 and L["1 change"] or string.format(L["%d changes"], count)
end

local function refreshThumb()
  local view, range = scroll:GetHeight() or 0, scroll:GetVerticalScrollRange() or 0
  thumb:SetShown(range > 0 and view > 0)
  if range <= 0 or view <= 0 then return end
  local height = math.max(MIN_THUMB, view * view / (view + range))
  local y = (scroll:GetVerticalScroll() or 0) / range * (view - height)
  thumb:SetHeight(height)
  thumb:ClearAllPoints()
  thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 10, -y)
end

local refresh

local function buildHead()
  local head = CreateFrame("Button", nil, child)
  head:SetSize(LIST_WIDTH, HEAD_HEIGHT)
  head.version = UI.Title(head, 18, C.text)
  head.version:SetPoint("LEFT", 0, 0)
  head.chip = CreateFrame("Frame", nil, head)
  head.chip:SetSize(CHIP_WIDTH, CHIP_HEIGHT)
  head.chip:SetPoint("LEFT", head.version, "RIGHT", 8, 0)
  UI.Paint(head.chip:CreateTexture(nil, "ARTWORK"), C.accent)
  local chipText = UI.Title(head.chip, 10, C.ground, "CENTER")
  chipText:SetPoint("CENTER", 0, 0)
  chipText:SetText(L["NEW"])
  head.fold = UI.Title(head, 16, C.dim, "RIGHT")
  head.fold:SetPoint("RIGHT", 0, 0)
  head.count = UI.Label(head, 12, C.dim, nil, "RIGHT")
  head.count:SetPoint("RIGHT", head.fold, "LEFT", -8, 0)
  head.rule = head:CreateTexture(nil, "BORDER")
  head.rule:SetHeight(1)
  UI.Paint(head.rule, C.edge)
  head:HookScript("OnEnter", function() UI.Color(head.fold, C.text) end)
  head:HookScript("OnLeave", function() UI.Color(head.fold, C.dim) end)
  head:SetScript("OnClick", function(self)
    open[self.key] = not open[self.key]
    refresh()
  end)
  return head
end

local function buildItem()
  local item = CreateFrame("Frame", nil, child)
  item:SetWidth(LIST_WIDTH)
  item.dot = UI.Dot(item, DOT, "ARTWORK")
  item.dot:SetPoint("TOPLEFT", 2, -7)
  item.text = UI.Wrapped(UI.Label(item, 14, C.soft), TEXT_WIDTH)
  item.text:SetPoint("TOPLEFT", TEXT_X, 0)
  return item
end

local function refreshSwitch()
  switch.toggle.Set(ns.db.global.showNews ~= false)
end

local function buildSwitch()
  switch = CreateFrame("Button", nil, frame)
  switch:SetSize(INNER, SWITCH_HEIGHT)
  switch.toggle = UI.Toggle(switch, function()
    ns.db.global.showNews = ns.db.global.showNews == false
    refreshSwitch()
  end)
  switch.toggle:SetPoint("LEFT", 0, 0)
  local label = UI.Label(switch, 13, C.dim)
  label:SetPoint("LEFT", switch.toggle, "RIGHT", 8, 0)
  label:SetText(L["Show this after updates"])
end

local function buildList()
  scroll = CreateFrame("ScrollFrame", nil, frame)
  scroll:SetPoint("TOPLEFT", PAD, -TOP)
  scroll:SetSize(LIST_WIDTH, MAX_LIST)
  UI.Scroll(scroll, SCROLL_STEP)
  scroll:HookScript("OnMouseWheel", refreshThumb)
  child = CreateFrame("Frame", nil, scroll)
  child:SetSize(LIST_WIDTH, 1)
  scroll:SetScrollChild(child)
  thumb = frame:CreateTexture(nil, "ARTWORK")
  thumb:SetWidth(THUMB_WIDTH)
  UI.Paint(thumb, C.white, 0.2)
  heads = UI.Pool(buildHead)
  items = UI.Pool(buildItem)
end

local function build()
  frame = CreateFrame("Frame", NAME, UIParent)
  frame:SetSize(WIDTH, 300)
  frame:SetPoint(unpack(DEFAULT_POINT))
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  UI.Movable(frame)
  UI.Window(frame)
  UI.Closable(NAME)
  UI.Header(frame, L["What's new in PortalShop"], function() frame:Hide() end,
    { left = PAD, size = 22, top = -26, kicker = L["Changelog"] })
  subtitle = UI.Title(frame, 11, C.dim)
  subtitle:SetPoint("TOPLEFT", PAD, -52)
  buildList()
  buildSwitch()
  foot = CreateFrame("Frame", nil, frame)
  foot:SetSize(INNER, FOOT_HEIGHT)
  local credit = UI.Credit(foot)
  credit:SetPoint("LEFT", 0, 0)
  local done = UI.Button(foot, L["Got it"], BUTTON_WIDTH, BUTTON_HEIGHT, C.accent, C.ground)
  done:SetPoint("RIGHT", 0, 0)
  done:SetScript("OnClick", function() frame:Hide() end)
  frame:Hide()
end

local function showHead(entry, y)
  local head = heads.Get()
  local new = fresh[entry.version] == true
  head.key = entry.version
  head.version:SetText(entry.version)
  UI.Color(head.version, new and C.text or C.soft)
  head.chip:SetShown(new)
  head.count:SetText(changesText(#entry.items))
  head.fold:SetText(open[entry.version] and "-" or "+")
  head.rule:ClearAllPoints()
  head.rule:SetPoint("LEFT", new and head.chip or head.version, "RIGHT", 10, 0)
  head.rule:SetPoint("RIGHT", head.count, "LEFT", -10, 0)
  Place(head, child, 0, y)
  return y + HEAD_HEIGHT + HEAD_GAP
end

local function showItems(entry, y)
  local new = fresh[entry.version] == true
  for _, text in ipairs(entry.items) do
    local item = items.Get()
    item.text:SetText(text)
    UI.Tint(item.dot, new and C.accent or C.faint)
    UI.Color(item.text, new and C.soft or C.dim)
    local height = item.text:GetStringHeight() or 16
    Place(item, child, 0, y, LIST_WIDTH, height)
    y = y + height + ITEM_GAP
  end
  return y + 6
end

refresh = function()
  heads.Reset()
  items.Reset()
  local version = current()
  subtitle:SetText(string.upper(version and string.format(L["Version %s"], version) or L["Development build"]))
  local y = 0
  for _, entry in ipairs(WhatsNew.Log(version)) do
    y = showHead(entry, y)
    if open[entry.version] then y = showItems(entry, y) end
  end
  local height = math.min(MAX_LIST, math.max(1, y))
  child:SetHeight(math.max(1, y))
  scroll:SetHeight(height)
  scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll() or 0, math.max(0, y - height)))
  refreshThumb()
  local bottom = TOP + height + 14
  Place(switch, frame, PAD, bottom)
  refreshSwitch()
  Place(foot, frame, PAD, bottom + SWITCH_HEIGHT + 8)
  frame:SetHeight(bottom + SWITCH_HEIGHT + 8 + FOOT_HEIGHT + PAD - 4)
end

local function mark(list)
  wipe(fresh)
  wipe(open)
  for _, entry in ipairs(list) do
    fresh[entry.version] = true
    open[entry.version] = true
  end
  local newest = WhatsNew.Log(current())[1]
  if newest then open[newest.version] = true end
end

function WhatsNew:Show(list)
  local version = current()
  if #WhatsNew.Log(version) == 0 then return false end
  mark(list or WhatsNew.Since(ns.db.global.newFrom, version))
  if not frame then build() end
  scroll:SetVerticalScroll(0)
  refresh()
  frame:Show()
  return true
end

function WhatsNew:IsShown()
  return frame ~= nil and frame:IsShown()
end

function WhatsNew:IsNew(version)
  return fresh[version] == true
end

function WhatsNew:IsOpen(version)
  return open[version] == true
end

function WhatsNew:ShowPending()
  if not pending then return end
  if InCombatLockdown() then
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "ShowPending")
    return
  end
  self:UnregisterEvent("PLAYER_REGEN_ENABLED")
  local list = pending
  pending = nil
  self:Show(list)
end

function WhatsNew:Check()
  local global = ns.db.global
  local version = current()
  if not version then return end
  local seen = global.seenVersion
  global.seenVersion = version
  if seen and not ns.Version.Newer(version, seen) then return end
  global.newFrom = seen
  if ns.Database.fresh or global.showNews == false then return end
  local list = WhatsNew.Since(seen, version)
  if #list == 0 then return end
  pending = list
  self:ScheduleTimer("ShowPending", SHOW_DELAY)
end

function WhatsNew:OnEnable()
  self:Check()
end
