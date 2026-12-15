local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Place = UI.Place

local WhatsNew = ns.addon:NewModule("WhatsNew", "AceEvent-3.0", "AceTimer-3.0")
ns.WhatsNew = WhatsNew

local NAME = "PortalShopWhatsNew"
local WIDTH = 440
local PAD = 24
local INNER = WIDTH - PAD * 2
local TEXT_X = 16
local TEXT_WIDTH = INNER - TEXT_X
local TOP = 52
local VERSION_HEIGHT = 26
local ITEM_GAP = 12
local DOT = 6
local SWITCH_HEIGHT = 26
local FOOT_HEIGHT = 34
local BUTTON_WIDTH, BUTTON_HEIGHT = 96, 30
local SHOW_DELAY = 4
local MAX_VERSIONS = 3
local DEFAULT_POINT = { "CENTER", UIParent, "CENTER", 0, 80 }

local NEWS = {
  {
    version = "4.8.0",
    items = {
      {
        L["PortalShop knows your regulars"],
        L["Point at a customer to see how often they came, what they paid and tipped. Regulars get a blue dot."],
      },
      {
        L["A receipt for every shift"],
        L["Close the shop for a receipt: each city, tips, gold per hour, who tipped most. /ps receipt"],
      },
      {
        L["Names in Earnings"],
        L["The sales list shows who bought each portal, and how many came from regulars."],
      },
      {
        L["This window"],
        L["It shows up once after an update. /ps new brings it back."],
      },
    },
  },
}

local frame, subtitle, switch, items, versions, foot
local pending

local function current()
  return ns.Version.Label(ns.AddonVersion())
end

function WhatsNew.News()
  return NEWS
end

function WhatsNew.Since(seen, version)
  local list = {}
  for _, entry in ipairs(NEWS) do
    local fits = not version or not ns.Version.Newer(entry.version, version)
    local unseen
    if seen then unseen = ns.Version.Newer(entry.version, seen) else unseen = #list == 0 end
    if fits and unseen and #list < MAX_VERSIONS then list[#list + 1] = entry end
  end
  return list
end

local function buildItem()
  local item = CreateFrame("Frame", nil, frame)
  item:SetWidth(INNER)
  item.dot = UI.Dot(item, DOT, "ARTWORK", C.accent)
  item.dot:SetPoint("TOPLEFT", 0, -7)
  item.title = UI.Title(item, 15, C.text)
  item.title:SetPoint("TOPLEFT", TEXT_X, 0)
  item.text = UI.Wrapped(UI.Label(item, 14, C.soft), TEXT_WIDTH)
  item.text:SetPoint("TOPLEFT", item.title, "BOTTOMLEFT", 0, -3)
  return item
end

local function buildVersion()
  local label = UI.Title(frame, 13, C.dim)
  return label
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

local function build()
  frame = CreateFrame("Frame", NAME, UIParent)
  frame:SetSize(WIDTH, 300)
  frame:SetPoint(unpack(DEFAULT_POINT))
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  UI.Movable(frame)
  UI.Window(frame)
  UI.Closable(NAME)
  UI.Header(frame, L["What's new in PortalShop"], function() frame:Hide() end, { left = PAD, size = 20 })
  subtitle = UI.Label(frame, 13, C.dim)
  subtitle:SetPoint("TOPLEFT", PAD, -TOP + 8)
  items = UI.Pool(buildItem)
  versions = UI.Pool(buildVersion)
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

local function refresh(list)
  items.Reset()
  versions.Reset()
  subtitle:SetText(string.format(L["Version %s"], current() or list[1].version))
  local y = TOP + 22
  for _, entry in ipairs(list) do
    if #list > 1 then
      local label = versions.Get()
      Place(label, frame, PAD, y)
      label:SetText(entry.version)
      y = y + VERSION_HEIGHT
    end
    for _, pair in ipairs(entry.items) do
      local item = items.Get()
      item.title:SetText(pair[1])
      item.text:SetText(pair[2])
      local height = (item.title:GetStringHeight() or 16) + 3 + (item.text:GetStringHeight() or 16)
      Place(item, frame, PAD, y, INNER, height)
      y = y + height + ITEM_GAP
    end
  end
  Place(switch, frame, PAD, y)
  refreshSwitch()
  y = y + SWITCH_HEIGHT + 8
  Place(foot, frame, PAD, y)
  frame:SetHeight(y + FOOT_HEIGHT + PAD - 4)
end

function WhatsNew:Show(list)
  list = list or WhatsNew.Since(nil, current())
  if #list == 0 then return false end
  if not frame then build() end
  refresh(list)
  frame:Show()
  return true
end

function WhatsNew:IsShown()
  return frame ~= nil and frame:IsShown()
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
  if ns.Database.fresh or global.showNews == false then return end
  if seen and not ns.Version.Newer(version, seen) then return end
  local list = WhatsNew.Since(seen, version)
  if #list == 0 then return end
  pending = list
  self:ScheduleTimer("ShowPending", SHOW_DELAY)
end

function WhatsNew:OnEnable()
  self:Check()
end
