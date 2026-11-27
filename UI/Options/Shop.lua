local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Settings = UI.Settings
local Kit = UI.OptionsKit

local Shop = {}
Kit.Shop = Shop

local COLUMN = Kit.COLUMN
local CREDIT_LINK_WIDTH = 130
local BUTTON_HEIGHT = 30

local profile = Kit.Profile

local function markPicker(button)
  local icon = CreateFrame("Button", "PortalShopMarkPicker", button)
  icon:SetSize(22, 22)
  icon:SetPoint("RIGHT", button.holder, "LEFT", -10, 0)
  icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local art = icon:CreateTexture(nil, "ARTWORK")
  art:SetAllPoints()
  local function show()
    art:SetTexture(UI.RAID_MARK .. profile().markIcon)
    art:SetAlpha(profile().markSelf and 1 or 0.4)
  end
  icon:SetScript("OnClick", function(_, mouse)
    Settings.SetMark(profile().markIcon + (mouse == "RightButton" and -1 or 1))
    Settings.Changed()
  end)
  UI.Tooltip(icon, function() return Settings.MarkName() end,
    L["Click for the next icon, right-click for the one before."])
  Kit.OnRefresh(show)
end

Kit.EXTRAS.markSelf = markPicker

function Shop.Credit(col)
  local parent = col.parent
  local link = UI.EditBox(parent, CREDIT_LINK_WIDTH, UI.CREDIT_HEIGHT, 13, C.dim)
  link:SetPoint("TOPLEFT", col.x + COLUMN - CREDIT_LINK_WIDTH, -col.y)
  link:SetJustifyH("RIGHT")
  link:SetText(UI.WEBSITE)
  UI.ReadOnly(link, UI.WEBSITE)
  link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  link:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
  link:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  UI.Tooltip(link, UI.WEBSITE, L["Click, then Ctrl+C to copy the link."])
  local logo = UI.Credit(parent, function() link:SetFocus() end, string.format(L["Click to copy %s."], UI.WEBSITE))
  logo:SetPoint("TOPLEFT", col.x, -col:Take(UI.CREDIT_HEIGHT))
end

function Shop.Fields(col)
  local third = math.floor((COLUMN - 16) / 3)
  local fields = {
    { L["Price"], function() return ns.Money.Text(profile().price) end, Settings.SetPrice, C.gold },
    { L["Portal key"], function() return profile().castKey end, Settings.SetKey },
    { L["Warn at runes"], function() return tostring(profile().runeWarn) end, Settings.SetRuneWarn },
  }
  for i, spec in ipairs(fields) do
    local x = col.x + (third + 8) * (i - 1)
    local caption = UI.Label(col.parent, 13, C.dim)
    caption:SetPoint("TOPLEFT", x, -col.y)
    caption:SetText(spec[1])
    Kit.Field(col.parent, x, col.y + 18, third, spec[2], spec[3], spec[4])
  end
  col:Take(18 + Kit.FIELD_HEIGHT + 20)
end

local function guarded(parent, label, hint, color, action)
  local half = (COLUMN - 8) / 2
  local button = UI.Button(parent, label, half, BUTTON_HEIGHT, C.surface, color)
  button:SetScript("OnClick", function()
    if not IsShiftKeyDown() then
      ns.Print(hint)
      return
    end
    action()
  end)
  return button
end

function Shop.Danger(col)
  local y = col:Take(BUTTON_HEIGHT + Kit.PAD)
  local resetHint = L["Shift-click Reset earnings to clear all earnings."]
  local reset = guarded(col.parent, L["Reset earnings"], resetHint, C.bad, Settings.ResetEarnings)
  reset:SetPoint("TOPLEFT", col.x, -y)
  UI.Tooltip(reset, L["Reset earnings"], L["Shift-click to clear all earnings."])
  local unblockHint = L["Shift-click Clear block list to unblock everyone."]
  local unblock = guarded(col.parent, L["Clear block list"], unblockHint, C.soft, Settings.ClearBlocked)
  unblock:SetPoint("TOPLEFT", col.x + (COLUMN + 8) / 2, -y)
  UI.Tooltip(unblock, L["Clear block list"], L["Shift-click to unblock everyone."])
end
