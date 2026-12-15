local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Kit = UI.EarningsKit
local Place = UI.Place

local Shifts = {}
Kit.Shifts = Shifts

local ROW_Y = Kit.DAY_Y - 22
local RIGHT = Kit.PAD + Kit.DAY_W
local CHIP_HEIGHT = 20
local CHIP_PAD = 8
local CHIP_GAP = 6
local TITLE_GAP = 16
local MORE_ROOM = 30
local DASH = "\226\128\147"

local pieces = {}

local function spanText(shift)
  local stop = shift.live and string.upper(L["now"]) or date("%H:%M", shift.to)
  return date("%H:%M", shift.from) .. DASH .. stop
end

local function chipBody(chip)
  local shift = chip.shift
  local gold = UI.Coins(shift.gold, 12)
  if shift.portals == 0 then return gold end
  if shift.portals == 1 then return string.format(L["%s from 1 portal"], gold) end
  return string.format(L["%s from %d portals"], gold, shift.portals)
end

local function newChip(detail, open)
  local chip = CreateFrame("Button", nil, detail)
  chip:SetHeight(CHIP_HEIGHT)
  chip.bg = UI.Box(chip)
  UI.Hover(chip, chip.bg, C.raised, UI.Lighten(C.raised, 0.08))
  chip.label = UI.Title(chip, 11, C.soft)
  chip.label:SetPoint("CENTER")
  chip:SetScript("OnClick", function(self) open(self.shift) end)
  chip:HookScript("OnEnter", function(self) Kit.DayChart.Highlight(self.band) end)
  chip:HookScript("OnLeave", function() Kit.DayChart.Highlight(nil) end)
  UI.Tooltip(chip, function(self) return string.format(L["Shift %s"], self.span) end, chipBody,
    L["Click for its receipt"])
  return chip
end

local function buildMore(detail)
  local more = CreateFrame("Frame", nil, detail)
  more:SetSize(MORE_ROOM - CHIP_GAP, CHIP_HEIGHT)
  more:EnableMouse(true)
  more.label = UI.Title(more, 11, C.dim, "RIGHT")
  more.label:SetPoint("RIGHT")
  UI.Tooltip(more, L["Earlier shifts"], function(self) return self.list end)
  more:Hide()
  return more
end

function Shifts.Build(detail, title, open)
  pieces.detail, pieces.title = detail, title
  pieces.chips = UI.Pool(function() return newChip(detail, open) end)
  pieces.measure = UI.Title(detail, 11, C.soft)
  pieces.measure:Hide()
  pieces.more = buildMore(detail)
end

local function widths(shifts)
  local list = {}
  for i, shift in ipairs(shifts) do
    pieces.measure:SetText(spanText(shift))
    list[i] = Kit.Width(pieces.measure) + CHIP_PAD * 2
  end
  return list
end

local function firstShown(sizes, room)
  local used = 0
  for i = #sizes, 1, -1 do
    used = used + sizes[i] + (i < #sizes and CHIP_GAP or 0)
    if used + (i > 1 and MORE_ROOM or 0) > room then return i + 1 end
  end
  return 1
end

function Shifts.Refresh(shifts)
  pieces.chips.Reset()
  pieces.more:Hide()
  if #shifts == 0 then return end
  local sizes = widths(shifts)
  local first = firstShown(sizes, RIGHT - Kit.PAD - Kit.Width(pieces.title) - TITLE_GAP)
  local x = RIGHT
  for i = #shifts, first, -1 do
    x = x - sizes[i]
    local chip = pieces.chips.Get()
    chip.shift, chip.band, chip.span = shifts[i], i, spanText(shifts[i])
    chip.label:SetText(chip.span)
    UI.Color(chip.label, shifts[i].live and C.good or C.soft)
    Place(chip, pieces.detail, x, ROW_Y, sizes[i], CHIP_HEIGHT)
    x = x - CHIP_GAP
  end
  if first == 1 then return end
  local hidden = {}
  for i = 1, first - 1 do hidden[i] = spanText(shifts[i]) end
  local more = pieces.more
  more.label:SetText("+" .. (first - 1))
  more.list = table.concat(hidden, "\n")
  Place(more, pieces.detail, x - (MORE_ROOM - CHIP_GAP), ROW_Y, MORE_ROOM - CHIP_GAP, CHIP_HEIGHT)
  more:Show()
end
