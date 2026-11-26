local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C

local LogWindow = {}
ns.LogWindow = LogWindow

local WIDTH = 620
local HEIGHT = 420
local SCROLL_STEP = 40

local frame, box
local content = ""

local function header()
  return string.format(L["PortalShop %s, %s, in %s"], ns.AddonVersion(), date("%Y-%m-%d"), ns.Portals:Where())
end

local function followCursor(scroll)
  box:SetScript("OnCursorChanged", function(_, _, y, _, height)
    local top, view = scroll:GetVerticalScroll(), scroll:GetHeight()
    y = -y
    if y < top then
      scroll:SetVerticalScroll(y)
    elseif y + height > top + view then
      scroll:SetVerticalScroll(y + height - view)
    end
  end)
end

local function build()
  frame = CreateFrame("Frame", "PortalShopLog", UIParent)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  UI.Movable(frame)
  UI.Window(frame)
  local title = UI.Header(frame, L["Log"], function() frame:Hide() end)
  local hint = UI.Label(frame, 13, C.dim)
  hint:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 10, 1)
  hint:SetText(L["All selected. Press Ctrl+C to copy."])

  local well = CreateFrame("Frame", nil, frame)
  well:SetPoint("TOPLEFT", 14, -46)
  well:SetPoint("BOTTOMRIGHT", -14, 14)
  UI.Round(well, 8):SetColor(C.surface)

  local scroll = CreateFrame("ScrollFrame", nil, well)
  scroll:SetPoint("TOPLEFT", 12, -10)
  scroll:SetPoint("BOTTOMRIGHT", -12, 10)
  UI.Scroll(scroll, SCROLL_STEP)

  box = CreateFrame("EditBox", "PortalShopLogText", scroll)
  box:SetMultiLine(true)
  box:SetAutoFocus(false)
  box:SetMaxLetters(0)
  box:SetFontObject("ChatFontNormal")
  box:SetFont(UI.BODY_FONT, 13, "")
  UI.Color(box, C.soft)
  box:SetWidth(WIDTH - 52)
  scroll:SetScrollChild(box)
  followCursor(scroll)
  UI.ReadOnly(box, function() return content end)
  box:SetScript("OnMouseUp", function(self) self:HighlightText() end)
  box:SetScript("OnEscapePressed", function() frame:Hide() end)
  frame:Hide()
end

function LogWindow:Show()
  if #ns.Log.Entries() == 0 then
    ns.Print(L["Nothing logged yet."])
    return
  end
  if not frame then build() end
  content = ns.Log.Text(header())
  box:SetText(content)
  frame:Show()
  box:SetFocus()
  box:HighlightText()
end
