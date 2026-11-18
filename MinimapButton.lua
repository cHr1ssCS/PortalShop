local _, ns = ...

local UI = ns.UI

local SIZE = 31
local RIM = 5
local DEFAULT_ANGLE = 200
local ICONS = {
  Horde = "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
  Alliance = "Interface\\Icons\\Spell_Arcane_PortalStormwind",
}

local button
local atan2 = math.atan2 or math.atan

local function place()
  local angle = math.rad(ns.db.minimapAngle or DEFAULT_ANGLE)
  local radius = (Minimap:GetWidth() or 140) / 2 + RIM
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function follow()
  local x, y = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale() or 1
  local centerX, centerY = Minimap:GetCenter()
  if not x or not centerX then return end
  ns.db.minimapAngle = math.deg(atan2(y / scale - centerY, x / scale - centerX)) % 360
  place()
end

local function showTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:SetText("PortalShop", 1, 1, 1)
  local day = ns.Today()
  GameTooltip:AddLine("Today " .. UI.Coins(day.gold) .. " from " .. day.count .. " portals", 0.95, 0.95, 0.95)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Click to show or hide the window", 0.8, 0.8, 0.8)
  GameTooltip:AddLine("Right-click for earnings", 0.8, 0.8, 0.8)
  GameTooltip:AddLine("Drag to move this button", 0.56, 0.56, 0.56)
  GameTooltip:Show()
end

local function build()
  button = CreateFrame("Button", "PortalShopMinimapButton", Minimap)
  button:SetSize(SIZE, SIZE)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local background = button:CreateTexture(nil, "BACKGROUND")
  background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  background:SetSize(20, 20)
  background:SetPoint("TOPLEFT", 7, -5)
  local icon = button:CreateTexture(nil, "ARTWORK")
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  icon:SetTexture(ICONS[faction] or ICONS.Horde)
  icon:SetSize(17, 17)
  icon:SetPoint("TOPLEFT", 7, -6)
  icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  button:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then
      ns.ToggleEarnings()
    else
      ns.Toggle()
    end
  end)
  button:SetScript("OnDragStart", function(self)
    GameTooltip:Hide()
    self:SetScript("OnUpdate", follow)
  end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", showTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
end

function ns.ApplyMinimap()
  if not button then return end
  button:SetShown(ns.db.minimapIcon == true)
end

function ns.ToggleMinimap()
  ns.db.minimapIcon = not ns.db.minimapIcon
  ns.ApplyMinimap()
  ns.Print(ns.db.minimapIcon and "Minimap button shown." or "Minimap button hidden. /ps minimap brings it back.")
end

ns.On("PLAYER_LOGIN", function()
  if not Minimap then return end
  build()
  ns.ApplyMinimap()
end)
