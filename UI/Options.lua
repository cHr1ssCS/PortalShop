local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Settings = UI.Settings

local Options = ns.addon:NewModule("Options", "AceEvent-3.0")
ns.Options = Options

local WIDTH = 740
local PAD = 14
local GAP = 16
local COLUMN = (WIDTH - PAD * 2 - GAP) / 2
local LEFT = PAD
local RIGHT = PAD + COLUMN + GAP
local TOP = 44
local SIDE_GAP = 8
local FIELD_HEIGHT = 30
local SWITCH_HEIGHT = 30
local HEADING_HEIGHT = 24
local SECTION_GAP = 12
local PREVIEW_HEIGHT = 74
local PICKER_WIDTH = COLUMN + 28
local PICKER_LIST_TOP = 84

local panel, picker, showSummary
local pickerRows = {}
local refreshers = {}
local EXTRAS = {}

local function profile()
  return ns.db.profile
end

local function onRefresh(show)
  refreshers[#refreshers + 1] = show
  return show
end

local function refreshAll()
  for _, show in ipairs(refreshers) do show() end
end

local Column = {}
Column.__index = Column

local function column(x, y)
  return setmetatable({ x = x, y = y }, Column)
end

function Column:Take(height)
  local y = self.y
  self.y = self.y + height
  return y
end

function Column:Caption(text, color, width)
  local line = UI.Label(panel, 13, color or C.dim)
  line:SetPoint("TOPLEFT", self.x, -self.y)
  line:SetText(text)
  if width then UI.Wrapped(line, width) end
  return line
end

function Column:Heading(text)
  local line = UI.Title(panel, 15, C.dim)
  line:SetPoint("TOPLEFT", self.x, -self:Take(HEADING_HEIGHT))
  line:SetText(text)
end

local function field(parent, x, y, width, read, write, color)
  local box = UI.Field(parent, width, FIELD_HEIGHT, color)
  box:SetPoint("TOPLEFT", x, -y)
  local function show()
    box:SetText(read())
    box:SetCursorPosition(0)
  end
  local function commit()
    write(box:GetText())
    show()
    Settings.Changed()
  end
  box:SetScript("OnEnterPressed", function(self)
    commit()
    self:ClearFocus()
  end)
  box:HookScript("OnEditFocusLost", commit)
  box:SetScript("OnEscapePressed", function(self)
    show()
    self:ClearFocus()
  end)
  onRefresh(function() if not box:HasFocus() then show() end end)
  return box
end

function Column:Switch(entry)
  local button = UI.Switch(panel, COLUMN + 12, SWITCH_HEIGHT, entry.text, entry.hint)
  button:SetPoint("TOPLEFT", self.x - 6, -self:Take(SWITCH_HEIGHT))
  onRefresh(function() button.Set(Settings.IsOn(entry)) end)
  button:SetScript("OnClick", function() Settings.Turn(entry, not Settings.IsOn(entry)) end)
  local extra = entry.key and EXTRAS[entry.key]
  if extra then extra(button) end
end

function Column:Section(title, entries)
  self:Heading(title)
  for _, entry in ipairs(entries) do
    if entry.build then entry.build(self) else self:Switch(entry) end
  end
  self:Take(SECTION_GAP)
end

local refreshPicker

local function pickerRow(index)
  local inner = PICKER_WIDTH - PAD * 2
  local row = { button = UI.Switch(picker, inner + 12, SWITCH_HEIGHT, "", nil, "PortalShopChannelRow" .. index) }
  row.button:SetScript("OnClick", function()
    ns.Ads:SetChannel(row.channel.name, not row.channel.on)
    Settings.Changed()
  end)
  UI.Tooltip(row.button, function() return not row.channel.here and row.channel.name or nil end,
    L["Not available where you are. Your pick still counts once it is."])
  pickerRows[index] = row
  return row
end

function refreshPicker()
  if not picker then return end
  local y = PICKER_LIST_TOP
  local channels = ns.Ads:Channels()
  for i, channel in ipairs(channels) do
    local row = pickerRows[i] or pickerRow(i)
    row.channel = channel
    row.button:ClearAllPoints()
    row.button:SetPoint("TOPLEFT", PAD - 6, -y)
    row.button.line:SetText(channel.id .. ". " .. channel.name)
    row.button.Set(channel.on, not channel.here)
    row.button:Show()
    y = y + SWITCH_HEIGHT
  end
  for i = #channels + 1, #pickerRows do pickerRows[i].button:Hide() end
  picker.empty:SetShown(#channels == 0)
  if #channels == 0 then y = y + 24 end
  picker:SetSize(PICKER_WIDTH, y + PAD)
end

local function buildPicker(anchor)
  picker = CreateFrame("Frame", "PortalShopChannels", panel)
  picker:SetFrameStrata("DIALOG")
  picker:EnableMouse(true)
  UI.Window(picker)
  picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -8, -4)
  UI.Header(picker, L["Ad channels"], function() picker:Hide() end, { size = 16 })
  local note = UI.Label(picker, 13, C.dim)
  note:SetPoint("TOPLEFT", PAD, -TOP)
  UI.Wrapped(note, PICKER_WIDTH - PAD * 2)
  note:SetText(L["Your channels right now. Your pick is kept by name, so it holds in every city."])
  picker.empty = UI.Label(picker, 13, C.soft)
  picker.empty:SetPoint("TOPLEFT", PAD, -(PICKER_LIST_TOP + 4))
  picker.empty:SetText(L["You are in no channel right now."])
  panel:HookScript("OnHide", function() picker:Hide() end)
  picker:Hide()
end

local function togglePicker(anchor)
  if not picker then buildPicker(anchor) end
  if picker:IsShown() then
    picker:Hide()
  else
    refreshPicker()
    picker:Show()
  end
end

local function channelRow(col)
  local button = CreateFrame("Button", "PortalShopChannelsButton", panel)
  button:SetSize(COLUMN + 12, SWITCH_HEIGHT)
  button:SetPoint("TOPLEFT", col.x - 6, -col:Take(SWITCH_HEIGHT))
  button.bg = UI.Round(button, 8)
  UI.Hover(button, button.bg, C.surface, C.surface, 0, 1)
  local line = UI.Label(button, 14, C.text)
  line:SetPoint("TOPLEFT", 6, -8)
  line:SetText(L["Post in"])
  local summary = UI.Label(button, 14, C.accent, nil, "RIGHT")
  summary:SetPoint("TOPRIGHT", -10, -8)
  summary:SetWidth(COLUMN - 70)
  showSummary = onRefresh(function() summary:SetText(Settings.ChannelSummary() .. "  >") end)
  button:SetScript("OnClick", function() togglePicker(button) end)
  UI.Tooltip(button, L["Ad channels"], L["Click to pick each channel the ad goes to."])
end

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
  onRefresh(show)
end

EXTRAS.markSelf = markPicker

local function credit(col)
  local link = UI.EditBox(panel, 130, UI.CREDIT_HEIGHT, 13, C.dim)
  link:SetPoint("TOPLEFT", col.x + COLUMN - 130, -col.y)
  link:SetJustifyH("RIGHT")
  link:SetText(UI.WEBSITE)
  UI.ReadOnly(link, UI.WEBSITE)
  link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  link:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
  link:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  UI.Tooltip(link, UI.WEBSITE, L["Click, then Ctrl+C to copy the link."])
  local logo = UI.Credit(panel, function() link:SetFocus() end, string.format(L["Click to copy %s."], UI.WEBSITE))
  logo:SetPoint("TOPLEFT", col.x, -col:Take(UI.CREDIT_HEIGHT))
end

local function buildFields(col)
  local third = math.floor((COLUMN - 16) / 3)
  local fields = {
    { L["Price"], function() return ns.Money.Text(profile().price) end, Settings.SetPrice, C.gold },
    { L["Portal key"], function() return profile().castKey end, Settings.SetKey },
    { L["Warn at runes"], function() return tostring(profile().runeWarn) end, Settings.SetRuneWarn },
  }
  for i, spec in ipairs(fields) do
    local x = col.x + (third + 8) * (i - 1)
    local caption = UI.Label(panel, 13, C.dim)
    caption:SetPoint("TOPLEFT", x, -col.y)
    caption:SetText(spec[1])
    field(panel, x, col.y + 18, third, spec[2], spec[3], spec[4])
  end
  col:Take(18 + FIELD_HEIGHT + 20)
end

local function buildAdText(col)
  local label = UI.Label(panel, 14, C.text)
  label:SetPoint("TOPLEFT", col.x, -(col.y + 8))
  label:SetText(L["Seconds between ads"])
  field(panel, col.x + COLUMN - 64, col.y + 1, 64, function() return tostring(profile().adEvery) end,
    Settings.SetAdEvery)
  col:Take(FIELD_HEIGHT + 16)
  col:Caption(L["Your own ad line"], C.text)
  col:Take(20)
  field(panel, col.x, col:Take(FIELD_HEIGHT + 6), COLUMN, function() return profile().adText end, Settings.SetAdText)
  col:Caption(L["Leave empty for the built-in lines. {cities}, {price} and {where} are filled in."], nil, COLUMN)
  col:Take(40)
  local box = CreateFrame("Frame", nil, panel)
  box:SetSize(COLUMN, PREVIEW_HEIGHT)
  box:SetPoint("TOPLEFT", col.x, -col:Take(PREVIEW_HEIGHT + 16))
  UI.Round(box, 8):SetColor(C.surface)
  local title = UI.Label(box, 13, C.dim)
  title:SetPoint("TOPLEFT", 12, -10)
  title:SetText(L["Next ad"])
  local preview = UI.Wrapped(UI.Label(box, 14, C.text), COLUMN - 24)
  preview:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  onRefresh(function() preview:SetText(Settings.AdPreview()) end)
end

local function guarded(label, hint, color, action)
  local half = (COLUMN - 8) / 2
  local button = UI.Button(panel, label, half, 30, C.surface, color)
  button:SetScript("OnClick", function()
    if not IsShiftKeyDown() then
      ns.Print(hint)
      return
    end
    action()
  end)
  return button
end

local function buildDanger(col)
  local y = col:Take(30 + PAD)
  local resetHint = L["Shift-click Reset earnings to clear all earnings."]
  local reset = guarded(L["Reset earnings"], resetHint, C.bad, Settings.ResetEarnings)
  reset:SetPoint("TOPLEFT", col.x, -y)
  UI.Tooltip(reset, L["Reset earnings"], L["Shift-click to clear all earnings."])
  local unblockHint = L["Shift-click Clear block list to unblock everyone."]
  local unblock = guarded(L["Clear block list"], unblockHint, C.soft, Settings.ClearBlocked)
  unblock:SetPoint("TOPRIGHT", -PAD, -y)
  UI.Tooltip(unblock, L["Clear block list"], L["Shift-click to unblock everyone."])
end

local ADS = { { build = channelRow } }
for _, entry in ipairs(Settings.ADS) do ADS[#ADS + 1] = entry end

local function place()
  local main = ns.MainWindow:Frame()
  panel:ClearAllPoints()
  local right, screen = main:GetRight(), UIParent:GetRight()
  if right and screen and right + SIDE_GAP + WIDTH > screen then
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

  local left = column(LEFT, TOP)
  buildFields(left)
  left:Section(L["Customers"], Settings.CUSTOMERS)
  left:Section(L["Group"], Settings.GROUP)
  credit(left)
  left:Take(PAD)

  local right = column(RIGHT, TOP)
  right:Section(L["Window"], Settings.WINDOW)
  right:Section(L["Other mages"], Settings.MAGES)
  right:Section(L["Ads"], ADS)
  right:Take(-SECTION_GAP)
  buildAdText(right)
  buildDanger(right)

  panel:SetSize(WIDTH, math.max(left.y, right.y))
  panel:Hide()
end

function Options:Toggle()
  if not panel then build() end
  if panel:IsShown() then
    panel:Hide()
    return
  end
  refreshAll()
  place()
  panel:Show()
end

function Options:OnChannelsChanged()
  if not panel or not panel:IsShown() then return end
  showSummary()
  if picker and picker:IsShown() then refreshPicker() end
end

function Options:OnSettingsChanged()
  if not panel or not panel:IsShown() then return end
  refreshAll()
  if picker and picker:IsShown() then refreshPicker() end
end

function Options:OnEnable()
  self:RegisterMessage(ns.SETTINGS_CHANGED, "OnSettingsChanged")
  self:RegisterEvent("CHANNEL_UI_UPDATE", "OnChannelsChanged")
  self:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE", "OnChannelsChanged")
end
