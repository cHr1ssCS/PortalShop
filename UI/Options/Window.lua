local _, ns = ...

local L = ns.L
local UI = ns.UI
local Settings = UI.Settings
local Kit = UI.OptionsKit

local Options = ns.addon:NewModule("Options", "AceEvent-3.0")
ns.Options = Options

local SIDE_GAP = 8

local panel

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
  UI.Header(panel, L["Options"], function() panel:Hide() end)

  local left = Kit.Column(panel, Kit.LEFT, Kit.TOP)
  Kit.Shop.Fields(left)
  left:Section(L["Customers"], Settings.CUSTOMERS)
  left:Section(L["Group"], Settings.GROUP)
  Kit.Shop.Credit(left)
  left:Take(Kit.PAD)

  local right = Kit.Column(panel, Kit.RIGHT, Kit.TOP)
  right:Section(L["Window"], Settings.WINDOW)
  right:Section(L["Other mages"], Settings.MAGES)
  Kit.Ads.Section(right)
  right:Take(-Kit.SECTION_GAP)
  Kit.Ads.Text(right)
  Kit.Shop.Danger(right)

  panel:SetSize(Kit.WIDTH, math.max(left.y, right.y))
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
