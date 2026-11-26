local _, ns = ...

local L = ns.L
local UI = ns.UI

local MinimapIcon = ns.addon:NewModule("MinimapIcon", "AceEvent-3.0")
ns.MinimapIcon = MinimapIcon

local ICONS = {
  Horde = "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
  Alliance = "Interface\\Icons\\Spell_Arcane_PortalStormwind",
}
local TOOLTIP_TEXT = { 0.95, 0.95, 0.95 }
local TOOLTIP_HINT = { 0.8, 0.8, 0.8 }
local TOOLTIP_FAINT = { 0.56, 0.56, 0.56 }

local icon = LibStub("LibDBIcon-1.0")

local function addLine(tooltip, text, color)
  tooltip:AddLine(text, color[1], color[2], color[3])
end

local function tooltip(self)
  local day = ns.Database.Today()
  self:SetText("PortalShop", 1, 1, 1)
  addLine(self, string.format(L["Today %s from %d portals"], UI.Coins(day.gold), day.count), TOOLTIP_TEXT)
  self:AddLine(" ")
  addLine(self, L["Click to show or hide the window"], TOOLTIP_HINT)
  addLine(self, L["Right-click for earnings"], TOOLTIP_HINT)
  addLine(self, L["Drag to move this button"], TOOLTIP_FAINT)
end

local function click(_, mouse)
  if mouse == "RightButton" then
    ns.Earnings:Toggle()
  else
    ns.MainWindow:Toggle()
  end
end

function MinimapIcon:Apply()
  if ns.db.profile.minimap.hide then icon:Hide(ns.NAME) else icon:Show(ns.NAME) end
end

function MinimapIcon:Toggle()
  local settings = ns.db.profile.minimap
  settings.hide = not settings.hide
  self:Apply()
  ns.Print(settings.hide and L["Minimap button hidden. /ps minimap brings it back."] or L["Minimap button shown."])
end

function MinimapIcon:OnEnable()
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  local launcher = LibStub("LibDataBroker-1.1"):NewDataObject(ns.NAME, {
    type = "launcher",
    text = ns.NAME,
    icon = ICONS[faction] or ICONS.Horde,
    OnClick = click,
    OnTooltipShow = tooltip,
  })
  icon:Register(ns.NAME, launcher, ns.db.profile.minimap)
  self:RegisterMessage(ns.CHANGED, "Apply")
end
