local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Settings = UI.Settings
local Kit = UI.OptionsKit

local Options = ns.addon:NewModule("Options", "AceEvent-3.0")
ns.Options = Options

local SIDE_GAP = 8
local TAB_WIDTH = 96
local TAB_HEIGHT = 26
local TAB_INSET = 3
local TAB_GAP = 18

local panel, showTabs
local pages = {}
local current = 1

local function tabBar(title, names, pick)
  local bar = CreateFrame("Frame", nil, panel)
  bar:SetSize(#names * TAB_WIDTH + TAB_INSET * 2, TAB_HEIGHT + TAB_INSET * 2)
  bar:SetPoint("LEFT", title, "RIGHT", TAB_GAP, 0)
  UI.Round(bar, 9):SetColor(C.surface)
  local buttons = {}
  for i, name in ipairs(names) do
    local button = CreateFrame("Button", "PortalShopOptionsTab" .. i, bar)
    button:SetSize(TAB_WIDTH, TAB_HEIGHT)
    button:SetPoint("LEFT", TAB_INSET + (i - 1) * TAB_WIDTH, 0)
    button.bg = UI.Round(button, 7)
    button.label = UI.Title(button, 14, C.soft)
    button.label:SetPoint("CENTER")
    button.label:SetText(name)
    button:SetScript("OnClick", function() pick(i) end)
    buttons[i] = button
  end
  return function(picked)
    for i, button in ipairs(buttons) do
      button.bg:SetColor(C.raised, i == picked and 1 or 0)
      UI.Color(button.label, i == picked and C.text or C.soft)
    end
  end
end

local function pickTab(index)
  current = index
  for i, page in ipairs(pages) do page:SetShown(i == index) end
  showTabs(index)
end

local function shopPage(page)
  local left = Kit.Column(page, Kit.LEFT, Kit.TOP)
  Kit.Shop.Fields(left)
  left:Section(L["Customers"], Settings.CUSTOMERS)
  left:Section(L["Group"], Settings.GROUP)
  local right = Kit.Column(page, Kit.RIGHT, Kit.TOP)
  right:Section(L["Window"], Settings.WINDOW)
  right:Section(L["Other mages"], Settings.MAGES)
  right:Heading(L["Data"])
  Kit.Shop.Danger(right)
  return math.max(left.y, right.y)
end

local function adsPage(page)
  local left = Kit.Column(page, Kit.LEFT, Kit.TOP)
  Kit.Ads.Section(left)
  left:Take(-Kit.SECTION_GAP)
  Kit.Ads.Gap(left)
  local right = Kit.Column(page, Kit.RIGHT, Kit.TOP)
  Kit.Ads.Text(right)
  return math.max(left.y, right.y)
end

local PAGES = {
  { name = L["Shop"], build = shopPage },
  { name = L["Whispers"], build = Kit.Whispers.Build },
  { name = L["Ads"], build = adsPage },
}

local function buildPages(title)
  local height, names = 0, {}
  for i, spec in ipairs(PAGES) do
    local page = CreateFrame("Frame", nil, panel)
    page:SetAllPoints()
    pages[i], names[i] = page, spec.name
    height = math.max(height, spec.build(page))
  end
  showTabs = tabBar(title, names, pickTab)
  return height
end

local function place()
  local main = ns.MainWindow:Frame()
  panel:ClearAllPoints()
  local right, screen = main:GetRight(), UIParent:GetRight()
  if right and screen and right + SIDE_GAP + Kit.WIDTH > screen then
    panel:SetPoint("TOPRIGHT", main, "TOPLEFT", -SIDE_GAP, 0)
  else
    panel:SetPoint("TOPLEFT", main, "TOPRIGHT", SIDE_GAP, 0)
  end
end

local function build()
  local main = ns.MainWindow:Frame()
  panel = CreateFrame("Frame", "PortalShopOptions", main)
  panel:SetFrameStrata("MEDIUM")
  panel:EnableMouse(true)
  UI.Window(panel)
  main:HookScript("OnDragStop", function()
    if panel:IsShown() then place() end
  end)
  local title = UI.Header(panel, L["Options"], function() panel:Hide() end)
  local footer = Kit.Column(panel, Kit.LEFT, buildPages(title))
  Kit.Shop.Credit(footer)
  panel:SetSize(Kit.WIDTH, footer.y + Kit.PAD)
  pickTab(current)
  panel:Hide()
end

function Options:Toggle()
  if not panel then build() end
  if panel:IsShown() then
    panel:Hide()
    return
  end
  Kit.RefreshAll()
  place()
  panel:Show()
end

function Options:OnChannelsChanged()
  if not panel or not panel:IsShown() then return end
  Kit.Ads.ChannelsChanged()
end

function Options:OnSettingsChanged()
  if not panel or not panel:IsShown() then return end
  Kit.RefreshAll()
  Kit.Ads.SettingsChanged()
end

function Options:OnEnable()
  self:RegisterMessage(ns.SETTINGS_CHANGED, "OnSettingsChanged")
  self:RegisterEvent("CHANNEL_UI_UPDATE", "OnChannelsChanged")
  self:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE", "OnChannelsChanged")
end
