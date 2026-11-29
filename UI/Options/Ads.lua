local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Settings = UI.Settings
local Kit = UI.OptionsKit

local Ads = {}
Kit.Ads = Ads

local PAD = 14
local COLUMN = Kit.COLUMN
local SWITCH_HEIGHT = Kit.SWITCH_HEIGHT
local PICKER_WIDTH = COLUMN + 28
local PICKER_NOTE_TOP = 44
local PICKER_LIST_TOP = 84
local PREVIEW_HEIGHT = 74

local picker, showSummary
local pickerRows = {}

local profile = Kit.Profile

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

local function refreshPicker()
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

local function buildPicker(anchor, parent)
  picker = CreateFrame("Frame", "PortalShopChannels", parent)
  picker:SetFrameStrata("DIALOG")
  picker:EnableMouse(true)
  UI.Window(picker)
  picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -8, -4)
  UI.Header(picker, L["Ad channels"], function() picker:Hide() end, { size = 16 })
  local note = UI.Label(picker, 13, C.dim)
  note:SetPoint("TOPLEFT", PAD, -PICKER_NOTE_TOP)
  UI.Wrapped(note, PICKER_WIDTH - PAD * 2)
  note:SetText(L["Your channels right now. Your pick is kept by name, so it holds in every city."])
  picker.empty = UI.Label(picker, 13, C.soft)
  picker.empty:SetPoint("TOPLEFT", PAD, -(PICKER_LIST_TOP + 4))
  picker.empty:SetText(L["You are in no channel right now."])
  parent:HookScript("OnHide", function() picker:Hide() end)
  picker:Hide()
end

local function togglePicker(anchor, parent)
  if not picker then buildPicker(anchor, parent) end
  if picker:IsShown() then
    picker:Hide()
  else
    refreshPicker()
    picker:Show()
  end
end

local function channelRow(col)
  local button = CreateFrame("Button", "PortalShopChannelsButton", col.parent)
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
  showSummary = Kit.OnRefresh(function() summary:SetText(Settings.ChannelSummary() .. "  >") end)
  button:SetScript("OnClick", function() togglePicker(button, col.parent) end)
  UI.Tooltip(button, L["Ad channels"], L["Click to pick each channel the ad goes to."])
end

local function gapRow(col)
  local label = UI.Label(col.parent, 14, C.text)
  label:SetPoint("TOPLEFT", col.x, -(col.y + 8))
  label:SetText(L["Seconds between ads"])
  Kit.Field(col.parent, col.x + COLUMN - 64, col.y + 1, 64, function() return tostring(profile().adEvery) end,
    Settings.SetAdEvery)
  col:Take(Kit.FIELD_HEIGHT + 4)
end

local ENTRIES = { { build = channelRow } }
for _, entry in ipairs(Settings.ADS) do ENTRIES[#ENTRIES + 1] = entry end
ENTRIES[#ENTRIES + 1] = { build = gapRow }

function Ads.Section(col)
  col:Section(L["Ads"], ENTRIES)
end

local function adLine(col)
  local parent = col.parent
  Kit.Field(parent, col.x, col:Take(Kit.FIELD_HEIGHT + 6), COLUMN, function() return profile().adText end,
    Settings.SetAdText)
  col:Caption(
    L["Leave empty for the built-in lines. {cities}, {price}, {where}, {supplies} and {supplyPrice} are filled in."],
    nil, COLUMN)
  col:Take(40)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(COLUMN, PREVIEW_HEIGHT)
  box:SetPoint("TOPLEFT", col.x, -col:Take(PREVIEW_HEIGHT + 4))
  UI.Round(box, 8):SetColor(C.surface)
  local title = UI.Label(box, 13, C.dim)
  title:SetPoint("TOPLEFT", 12, -10)
  title:SetText(L["Next ad"])
  local preview = UI.Wrapped(UI.Label(box, 14, C.text), COLUMN - 24)
  preview:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  Kit.OnRefresh(function() preview:SetText(Settings.AdPreview()) end)
end

function Ads.Text(col)
  col:Card(L["Your own ad line"], adLine)
end

function Ads.ChannelsChanged()
  if showSummary then showSummary() end
  if picker and picker:IsShown() then refreshPicker() end
end

function Ads.SettingsChanged()
  if picker and picker:IsShown() then refreshPicker() end
end
