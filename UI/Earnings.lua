local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Stats = ns.Stats
local Place = UI.Place

local Earnings = ns.addon:NewModule("Earnings", "AceEvent-3.0")
ns.Earnings = Earnings

local NAME = "PortalShopEarnings"
local WIDTH = 860
local HEIGHT = 736
local PAD = 24
local GUTTER = 44
local PLOT_W = WIDTH - PAD * 2 - GUTTER
local SUMMARY_Y = 54
local SUMMARY_GAP = 180
local CHART_Y = 112
local CHART_H = 196
local BAR_TOP = 30
local BAR_BASE = 166
local BAR_WIDTH = 14
local BAR_MIN = 6
local DETAIL_Y = CHART_Y + CHART_H + 10
local FOOTER_H = 40
local DETAIL_H = HEIGHT - DETAIL_Y - FOOTER_H
local STAT_GAP = 120
local DAY_Y = 210
local DAY_W = 488
local DAY_H = 150
local DAY_LEFT = 44
local DAY_RIGHT = DAY_W - 10
local DAY_TOP = 10
local DAY_BASE = 112
local SIDE_W = 300
local SIDE_X = WIDTH - PAD - SIDE_W
local LEGEND_ROW = 22
local ROW_H = 38
local DASH = 6
local DASH_GAP = 4
local HOUR = Stats.HOUR
local HERO_SIZE = 50
local HERO_COIN = 24
local HERO_Y = 46
local MAX_DAYS = 31
local SHOP_OPEN_MIN = 60
local PER_HOUR_MIN = 600
local HOVER_BRIGHTEN = 1.3

local INK = {
  bar = { 0.48, 0.4, 0.16 },
  barToday = { 0.79, 0.64, 0.23 },
  barPicked = C.gold,
  well = { 0.09, 0.08, 0.04 },
  grid = { 0.11, 0.11, 0.11 },
  base = { 0.2, 0.2, 0.2 },
  dash = { 0.36, 0.36, 0.36 },
  panel = { 0.055, 0.055, 0.055 },
  tip = { 0.15, 0.15, 0.15 },
  rug = { 0.29, 0.29, 0.29 },
  picked = { 0.11, 0.15, 0.2 },
  live = { 0.07, 0.19, 0.12 },
  closed = { 0.23, 0.23, 0.23 },
}

local WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
  "November", "December" }

local frame
local view = {}
local pieces = {}

local function width(text)
  return text:GetStringWidth() or 0
end

local function days()
  local demo = ns.Demo:Figures()
  return demo and demo.days or ns.db.global.stats.days
end

local function weekday(wday) return L[WEEKDAYS[wday]] end
local function monthName(month) return L[MONTHS[month]] end

local function longDate(stamp)
  local _, month, day, wday = Stats.DateParts(stamp)
  return string.format(L["%s %d %s"], weekday(wday), day, monthName(month))
end

local function shortDate(stamp)
  local _, month, day, wday = Stats.DateParts(stamp)
  return string.format(L["%s %d %s"], string.sub(weekday(wday), 1, 3), day, string.sub(monthName(month), 1, 3))
end

local function span(seconds)
  seconds = math.floor(seconds or 0)
  return string.format(L["%dh %02dm"], math.floor(seconds / HOUR), math.floor(seconds % HOUR / 60))
end

local function axisCoins(copper)
  if copper <= 0 then return "0" end
  return UI.Coins(copper, 10)
end

local function cityName(key)
  local portal = ns.PortalByKey(key)
  return portal and portal.name or L["No city"]
end

local function isLive(entry)
  return entry.today and ns.Session:IsOpen() and not ns.Demo:Active()
end

local function month()
  return Stats.Month(days(), view.year, view.month, ns.Database.DayKey())
end

local function setMonth(year, monthIndex)
  view.year, view.month = year, monthIndex
  view.sale = nil
  view.picked = Stats.DefaultPick(month())
end

local function moveMonth(step)
  setMonth(Stats.MonthOf(Stats.MonthIndex(view.year, view.month) + step))
  Earnings:Refresh()
end

local function pick(key)
  view.picked, view.sale = key, nil
  Earnings:Refresh()
end

local function toggleSale(index)
  view.sale = view.sale ~= index and index or nil
  Earnings:Refresh()
end

local function drawGrid(grid, labels, parent, left, right, top, step, yOf, labelRight)
  local value = 0
  while value <= top do
    local line = grid.Get()
    Place(line, parent, left, yOf(value), right - left, 1)
    UI.Paint(line, value == 0 and INK.base or INK.grid)
    local label = labels.Get()
    label:SetJustifyH("RIGHT")
    label:SetWidth(labelRight)
    label:ClearAllPoints()
    label:SetPoint("RIGHT", parent, "TOPLEFT", labelRight, -yOf(value))
    label:SetText(axisCoins(value))
    value = value + step
  end
end

local function arrow(glyph, step, label)
  local button = UI.Ghost(frame, 32)
  button.glyph = UI.Title(button, 20, C.soft, "CENTER")
  button.glyph:SetPoint("CENTER", 0, 1)
  button.glyph:SetText(glyph)
  button:SetScript("OnClick", function() moveMonth(step) end)
  UI.Tooltip(button, label)
  return button
end

local function buildHeader()
  local _, close = UI.Header(frame, L["Earnings"], function() frame:Hide() end,
    { size = 19, left = PAD, top = -18, closeInset = { -12, -12 } })
  local rule = frame:CreateTexture(nil, "ARTWORK")
  rule:SetSize(1, 18)
  rule:SetPoint("RIGHT", close, "LEFT", -8, 0)
  UI.Paint(rule, C.edge)
  pieces.next = arrow("\226\128\186", 1, L["Next month"])
  pieces.next:SetPoint("RIGHT", rule, "LEFT", -8, 0)
  pieces.month = UI.Title(frame, 16, C.text, "CENTER")
  pieces.month:SetWidth(132)
  pieces.month:SetPoint("RIGHT", pieces.next, "LEFT", -2, 0)
  pieces.prev = arrow("\226\128\185", -1, L["Previous month"])
  pieces.prev:SetPoint("RIGHT", pieces.month, "LEFT", -2, 0)
end

local function figure(parent, x, y, labelSize, valueSize)
  local label = UI.Label(parent, labelSize, C.dim)
  Place(label, parent, x, y)
  local value = UI.Title(parent, valueSize, C.text)
  Place(value, parent, x, y + labelSize + 5)
  return { label = label, value = value }
end

local function setFigure(item, label, value)
  item.label:SetShown(label ~= nil)
  item.value:SetShown(label ~= nil)
  if not label then return end
  item.label:SetText(label)
  item.value:SetText(value)
end

local function buildSummary()
  pieces.summary = {}
  for i = 1, 4 do
    pieces.summary[i] = figure(frame, PAD + (i - 1) * SUMMARY_GAP, SUMMARY_Y, 14, 22)
  end
end

local function showTip(entry, column, barHeight)
  local tip = pieces.tip
  tip.date:SetText(shortDate(entry.stamp))
  local gold = Stats.GoldOf(entry)
  if gold > 0 then
    local count = string.format(L["%d portals"], entry.data.count or 0)
    tip.value:SetText(UI.Coins(gold, 13) .. UI.Colored("   " .. count, C.dim))
  else
    tip.value:SetText(UI.Colored(L["Closed"], C.dim))
  end
  tip:SetSize(math.max(width(tip.date), width(tip.value)) + 24, 50)
  tip:ClearAllPoints()
  tip:SetPoint("BOTTOM", column, "BOTTOM", 0, CHART_H - BAR_BASE + barHeight + 10)
  tip:Show()
end

local function buildColumn()
  local column = CreateFrame("Button", nil, pieces.chart)
  column:SetHeight(CHART_H)
  local well = CreateFrame("Frame", nil, column)
  well:SetPoint("TOPLEFT", 3, -(BAR_TOP - 12))
  well:SetPoint("BOTTOMRIGHT", -3, 2)
  column.well = UI.Round(well, 6, "BACKGROUND")
  column.bar = CreateFrame("Frame", nil, column)
  column.bar:SetWidth(BAR_WIDTH)
  column.bar:SetPoint("BOTTOM", column, "BOTTOM", 0, CHART_H - BAR_BASE)
  column.fill = UI.Round(column.bar, 3, "ARTWORK")
  local marks = CreateFrame("Frame", nil, column)
  marks:SetAllPoints()
  column.closed = marks:CreateTexture(nil, "ARTWORK")
  column.closed:SetSize(8, 2)
  column.closed:SetPoint("BOTTOM", column, "BOTTOM", 0, CHART_H - BAR_BASE)
  UI.Paint(column.closed, INK.closed)
  column.number = UI.Title(marks, 13, C.dim, "CENTER")
  column.number:SetPoint("TOP", column, "TOP", 0, -(BAR_BASE + 9))
  column:SetScript("OnEnter", function(self)
    if not self.entry or self.entry.future then return end
    self.fill:SetColor(self.hoverColor)
    showTip(self.entry, self, self.barHeight)
  end)
  column:SetScript("OnLeave", function(self)
    if self.baseColor then self.fill:SetColor(self.baseColor) end
    pieces.tip:Hide()
  end)
  column:SetScript("OnClick", function(self)
    if self.entry and not self.entry.future then pick(self.entry.key) end
  end)
  return column
end

local function tooltipBox(parent, titleSize, valueSize, valueY)
  local box = CreateFrame("Frame", nil, parent)
  box:SetFrameStrata("TOOLTIP")
  box.bg = UI.Round(box, 8)
  box.bg:SetColor(INK.tip)
  box.title = UI.Label(box, titleSize, C.soft)
  box.title:SetPoint("TOPLEFT", 12, -8)
  box.value = UI.Title(box, valueSize, C.text)
  box.value:SetPoint("TOPLEFT", 12, valueY)
  box:Hide()
  return box
end

local function buildChart()
  local chart = CreateFrame("Frame", nil, frame)
  Place(chart, frame, PAD, CHART_Y, WIDTH - PAD * 2, CHART_H)
  pieces.chart = chart
  pieces.grid = UI.Pool(function() return chart:CreateTexture(nil, "BACKGROUND", nil, 1) end)
  pieces.gridLabels = UI.Pool(function() return UI.Label(chart, 13, C.dim, nil, "RIGHT") end)
  pieces.dashes = UI.Pool(function()
    local dash = chart:CreateTexture(nil, "BORDER")
    UI.Paint(dash, INK.dash)
    return dash
  end)
  pieces.plot = CreateFrame("Frame", nil, chart)
  Place(pieces.plot, chart, GUTTER, 0, PLOT_W, CHART_H)
  pieces.columns = {}
  for i = 1, MAX_DAYS do pieces.columns[i] = buildColumn() end
  local average = CreateFrame("Frame", nil, chart)
  average:SetFrameLevel(chart:GetFrameLevel() + 5)
  average:SetSize(10, 18)
  average.bg = average:CreateTexture(nil, "BACKGROUND")
  average.bg:SetAllPoints()
  UI.Paint(average.bg, C.ground)
  average.text = UI.Label(average, 13, C.soft)
  average.text:SetPoint("RIGHT", 0, 0)
  pieces.average = average
  pieces.tip = tooltipBox(chart, 13, 16, -26)
  pieces.tip.date = pieces.tip.title
end

local function buildMoney(parent)
  local money = {}
  for i, texture in ipairs(UI.COIN_TEXTURES) do
    local number = UI.Title(parent, HERO_SIZE, C.white)
    local coin = parent:CreateTexture(nil, "ARTWORK")
    coin:SetTexture(texture)
    coin:SetSize(HERO_COIN, HERO_COIN)
    coin:SetPoint("LEFT", number, "RIGHT", 6, -2)
    money[i] = { number = number, coin = coin }
  end
  return money
end

local function setMoney(money, parent, copper)
  local values = { ns.Money.Split(copper) }
  if values[1] + values[2] + values[3] == 0 then values[3] = -1 end
  local left = PAD
  for i, part in ipairs(money) do
    local value = values[i]
    local shown = value ~= 0
    part.number:SetShown(shown)
    part.coin:SetShown(shown)
    if shown then
      part.number:SetText(math.max(0, value))
      Place(part.number, parent, left, HERO_Y)
      left = left + width(part.number) + 6 + HERO_COIN + 18
    end
  end
end

local function hideMoney(money)
  for _, part in ipairs(money) do
    part.number:Hide()
    part.coin:Hide()
  end
end

local function chip(parent)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(92, 22)
  UI.Round(box, 11):SetColor(INK.live)
  local dot = UI.Dot(box, 6, nil, C.good)
  dot:SetPoint("LEFT", 10, 0)
  local label = UI.Title(box, 13, C.good)
  label:SetPoint("LEFT", dot, "RIGHT", 6, 0)
  label:SetText(L["Shop open"])
  return box
end

local function pin(dot, chart, x, y)
  dot:ClearAllPoints()
  dot:SetPoint("CENTER", chart, "TOPLEFT", x, -y)
end

local function showMark(mark)
  pieces.markRing:SetShown(mark ~= nil)
  pieces.markDot:SetShown(mark ~= nil)
  pieces.mark:SetShown(mark ~= nil)
  if not mark then return end
  local chart = pieces.day
  pin(pieces.markRing, chart, mark.x, mark.y)
  pin(pieces.markDot, chart, mark.x, mark.y)
  local sale = mark.sale
  local line = date("%H:%M", sale.at) .. "  " .. cityName(sale.city) .. "  " .. UI.Coins(sale.gold or 0, 11)
  if (sale.tip or 0) > 0 then
    line = line .. UI.Colored(" " .. string.format(L["with %s tip"], UI.Coins(sale.tip, 11)), C.dim)
  end
  pieces.mark.title:SetText(line)
  pieces.mark.value:SetText(UI.Coins(mark.total, 13) .. UI.Colored(" " .. L["so far"], C.dim))
  local boxWidth = math.max(width(pieces.mark.title), width(pieces.mark.value)) + 24
  pieces.mark:SetSize(boxWidth, 46)
  local left = math.max(0, math.min(DAY_W - boxWidth, mark.x - boxWidth / 2))
  Place(pieces.mark, chart, left, math.max(-34, mark.y - 60))
end

local function nearestMark(chart)
  local marks = chart.marks
  if not marks or #marks == 0 then return nil end
  local scale = chart:GetEffectiveScale() or 1
  local cursor = GetCursorPosition()
  local left = chart:GetLeft()
  if not cursor or not left then return nil end
  local at = cursor / scale - left
  local best, distance
  for i, mark in ipairs(marks) do
    local gap = math.abs(mark.x - at)
    if not distance or gap < distance then best, distance = i, gap end
  end
  return best
end

local function hover(chart)
  local index = nearestMark(chart)
  if index == chart.hovered then return end
  chart.hovered = index
  local mark = index and chart.marks[index]
  pieces.cross:SetShown(mark ~= nil)
  if mark then Place(pieces.cross, chart, mark.x, DAY_TOP, 1, DAY_BASE - DAY_TOP) end
  showMark(mark)
end

local function buildDayChart(detail)
  local chart = CreateFrame("Frame", nil, detail)
  Place(chart, detail, PAD, DAY_Y, DAY_W, DAY_H)
  pieces.day = chart
  chart:EnableMouse(true)
  chart:SetScript("OnEnter", function(self)
    self.hovered = nil
    self:SetScript("OnUpdate", hover)
  end)
  chart:SetScript("OnLeave", function(self)
    self:SetScript("OnUpdate", nil)
    self.hovered = nil
    pieces.cross:Hide()
    showMark(view.sale and self.marks and self.marks[view.sale])
  end)
  chart:SetScript("OnMouseUp", function(self)
    local index = nearestMark(self)
    if index then toggleSale(index) end
  end)
  pieces.cross = chart:CreateTexture(nil, "ARTWORK", nil, -1)
  UI.Paint(pieces.cross, INK.dash)
  pieces.cross:Hide()
  pieces.dayGrid = UI.Pool(function() return chart:CreateTexture(nil, "BACKGROUND", nil, 1) end)
  pieces.dayLabels = UI.Pool(function() return UI.Label(chart, 12, C.dim) end)
  pieces.area = UI.Pool(function()
    local area = chart:CreateTexture(nil, "BORDER")
    UI.Paint(area, C.gold, 0.1)
    return area
  end)
  pieces.line = UI.Pool(function()
    local line = chart:CreateTexture(nil, "ARTWORK")
    UI.Paint(line, C.gold)
    return line
  end)
  pieces.rug = UI.Pool(function() return chart:CreateTexture(nil, "ARTWORK") end)
  pieces.endRing = UI.Dot(chart, 16, "OVERLAY", INK.panel)
  pieces.endDot = UI.Dot(chart, 12, "OVERLAY", C.gold)
  pieces.markRing = UI.Dot(chart, 16, "OVERLAY", INK.panel)
  pieces.markDot = UI.Dot(chart, 12, "OVERLAY", C.accent)
  pieces.endDot:SetDrawLayer("OVERLAY", 2)
  pieces.markDot:SetDrawLayer("OVERLAY", 2)
  pieces.mark = tooltipBox(chart, 13, 15, -25)
  pieces.mark:SetFrameLevel(chart:GetFrameLevel() + 5)
  pieces.mark:EnableMouse(false)
end

local function buildRow(child)
  local row = CreateFrame("Button", nil, child)
  row:SetSize(SIDE_W + 12, ROW_H)
  row.bg = UI.Round(row, 8)
  row.bg:SetColor(C.surface, 0)
  row:SetScript("OnEnter", function(self) if not self.picked then self.bg:SetColor(C.surface, 1) end end)
  row:SetScript("OnLeave", function(self) if not self.picked then self.bg:SetColor(C.surface, 0) end end)
  row.time = UI.Label(row, 14, C.dim)
  row.time:SetPoint("LEFT", 10, 0)
  row.icon = UI.Icon(row, 22)
  row.icon:SetPoint("LEFT", 58, 0)
  row.city = UI.Label(row, 15, C.text)
  row.city:SetPoint("LEFT", row.icon, "RIGHT", 10, 0)
  row.city:SetWidth(120)
  row.gold = UI.Title(row, 15, C.text, "RIGHT")
  row.gold:SetPoint("RIGHT", -10, 0)
  row.tip = UI.Label(row, 12, C.dim, nil, "RIGHT")
  row.tip:SetPoint("TOPRIGHT", row.gold, "BOTTOMRIGHT", 0, -1)
  row:SetScript("OnClick", function(self) toggleSale(self.index) end)
  return row
end

local function buildLegendLine(side)
  local line = CreateFrame("Frame", nil, side)
  line:SetSize(SIDE_W, 18)
  line.swatch = line:CreateTexture(nil, "ARTWORK")
  line.swatch:SetSize(10, 10)
  line.swatch:SetPoint("LEFT", 0, 0)
  line.name = UI.Label(line, 14, C.soft)
  line.name:SetPoint("LEFT", 18, 0)
  line.share = UI.Label(line, 14, C.dim, nil, "RIGHT")
  line.share:SetPoint("RIGHT", 0, 0)
  line.share:SetWidth(40)
  line.count = UI.Title(line, 14, C.text, "RIGHT")
  line.count:SetPoint("RIGHT", line.share, "LEFT", -6, 0)
  return line
end

local function buildSide(detail)
  local side = CreateFrame("Frame", nil, detail)
  Place(side, detail, SIDE_X, 0, SIDE_W, DETAIL_H)
  pieces.side = side
  local title = UI.Title(side, 14, C.soft)
  Place(title, side, 0, 22)
  title:SetText(L["Where they went"])
  pieces.segments = UI.Pool(function()
    local segment = CreateFrame("Frame", nil, side)
    segment.shape = UI.Round(segment, 4, "ARTWORK")
    return segment
  end)
  pieces.legend = UI.Pool(function() return buildLegendLine(side) end)
  pieces.listTitle = UI.Title(side, 14, C.soft)
  local scroll = CreateFrame("ScrollFrame", nil, side)
  UI.Scroll(scroll, ROW_H * 2)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(SIDE_W + 12, ROW_H)
  scroll:SetScrollChild(child)
  pieces.scroll, pieces.scrollChild = scroll, child
  pieces.rows = UI.Pool(function() return buildRow(child) end)
end

local function buildDetail()
  local detail = CreateFrame("Frame", nil, frame)
  Place(detail, frame, 0, DETAIL_Y, WIDTH, DETAIL_H)
  local bg = detail:CreateTexture(nil, "BACKGROUND", nil, -6)
  bg:SetAllPoints()
  UI.Paint(bg, INK.panel)
  local rule = detail:CreateTexture(nil, "BACKGROUND", nil, -5)
  rule:SetPoint("TOPLEFT")
  rule:SetPoint("TOPRIGHT")
  rule:SetHeight(1)
  UI.Paint(rule, C.edge)
  pieces.detail = detail
  pieces.date = UI.Title(detail, 17, C.text)
  Place(pieces.date, detail, PAD, 22)
  pieces.live = chip(detail)
  pieces.live:SetPoint("LEFT", pieces.date, "RIGHT", 12, 0)
  pieces.hero = buildMoney(detail)
  pieces.delta = UI.Label(detail, 15, C.dim)
  Place(pieces.delta, detail, PAD, 108)
  pieces.stats = {}
  for i = 1, 4 do pieces.stats[i] = figure(detail, PAD + (i - 1) * STAT_GAP, 134, 13, 19) end
  pieces.dayTitle = UI.Title(detail, 14, C.soft)
  Place(pieces.dayTitle, detail, PAD, 192)
  pieces.dayTitle:SetText(L["Through the day"])
  pieces.note = UI.Wrapped(UI.Label(detail, 15, C.dim), DAY_W)
  buildDayChart(detail)
  buildSide(detail)
end

local function buildFooter()
  pieces.allTime = UI.Label(frame, 14, C.dim)
  pieces.allTime:SetPoint("BOTTOMLEFT", PAD, 13)
  pieces.bestEver = UI.Label(frame, 14, C.dim)
  pieces.bestEver:SetPoint("LEFT", pieces.allTime, "RIGHT", 30, 0)
end

local function build()
  frame = CreateFrame("Frame", NAME, UIParent)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  UI.Movable(frame)
  UI.Window(frame)
  UI.Closable(NAME)
  buildHeader()
  buildSummary()
  buildChart()
  buildDetail()
  buildFooter()
  frame:SetScript("OnShow", function() Earnings:Refresh() end)
  frame:Hide()
end

local function refreshHeader()
  local index = Stats.MonthIndex(view.year, view.month)
  local year, current = Stats.DateParts(time())
  local canBack = index > Stats.FirstMonth(days(), time())
  local canForward = index < Stats.MonthIndex(year, current)
  pieces.month:SetText(monthName(view.month) .. " " .. view.year)
  pieces.prev:SetEnabled(canBack)
  pieces.next:SetEnabled(canForward)
  UI.Color(pieces.prev.glyph, canBack and C.soft or C.edge)
  UI.Color(pieces.next.glyph, canForward and C.soft or C.edge)
end

local function refreshSummary(totals)
  setFigure(pieces.summary[1], string.format(L["Earned in %s"], monthName(view.month)), UI.Coins(totals.gold, 14))
  setFigure(pieces.summary[2], L["Portals"], tostring(totals.portals))
  setFigure(pieces.summary[3], L["Average day"], UI.Coins(totals.average, 14))
  setFigure(pieces.summary[4], L["Days open"],
    totals.open .. UI.Colored(" " .. string.format(L["of %d"], totals.elapsed), C.dim))
end

local function columnColors(entry, picked)
  local base = picked and INK.barPicked or (entry.today and INK.barToday or INK.bar)
  local over = picked and INK.barPicked or UI.Shade(base, HOVER_BRIGHTEN)
  return base, over
end

local function dayNumberColor(entry, picked)
  if entry.future then return INK.closed end
  if picked then return C.gold end
  if entry.wday == 1 or entry.wday == 7 then return C.soft end
  return C.dim
end

local function showColumn(column, entry, x, slot, scale)
  local picked = entry.key == view.picked
  local gold = Stats.GoldOf(entry)
  local height = gold > 0 and math.max(BAR_MIN, math.floor(gold * scale + 0.5)) or 0
  column:ClearAllPoints()
  column:SetPoint("TOPLEFT", pieces.plot, "TOPLEFT", x, 0)
  column:SetWidth(slot)
  column.barHeight = height
  column.bar:SetHeight(math.max(1, height))
  column.bar:SetShown(height > 0)
  column.baseColor, column.hoverColor = columnColors(entry, picked)
  column.fill:SetColor(column.baseColor)
  column.well:SetColor(INK.well, picked and 1 or 0)
  column.closed:SetShown(not entry.future and gold == 0)
  column.number:SetText(entry.day)
  UI.Color(column.number, dayNumberColor(entry, picked))
  column:SetEnabled(not entry.future)
  column:Show()
end

local function drawAverage(average, yOf)
  pieces.dashes.Reset()
  pieces.average:SetShown(average > 0)
  if average <= 0 then return end
  local at = math.floor(yOf(average) + 0.5)
  local x = 0
  while x < PLOT_W do
    Place(pieces.dashes.Get(), pieces.chart, GUTTER + x, at, math.min(DASH, PLOT_W - x), 1)
    x = x + DASH + DASH_GAP
  end
  pieces.average.text:SetText(string.format(L["Average %s"], UI.Coins(average, 10)))
  pieces.average:SetWidth(width(pieces.average.text) + 8)
  pieces.average:ClearAllPoints()
  pieces.average:SetPoint("BOTTOMRIGHT", pieces.chart, "TOPRIGHT", 0, -(at - 3))
end

local function refreshChart(list, average)
  local best = Stats.Best(list)
  local step, top = Stats.Scale(best and Stats.GoldOf(best) or 0)
  local scale = (BAR_BASE - BAR_TOP) / top
  local function yOf(value) return BAR_BASE - value * scale end
  pieces.grid.Reset()
  pieces.gridLabels.Reset()
  drawGrid(pieces.grid, pieces.gridLabels, pieces.chart, GUTTER, GUTTER + PLOT_W, top, step, yOf, GUTTER - 10)
  local slot = PLOT_W / #list
  for i, column in ipairs(pieces.columns) do
    local entry = list[i]
    column.entry = entry
    if entry then showColumn(column, entry, (i - 1) * slot, slot, scale) else column:Hide() end
  end
  drawAverage(average, yOf)
end

local function deltaLine(gold, list, entry)
  local average = Stats.AverageWithout(list, entry)
  if not average then return L["Your first day in this month"], C.dim end
  local diff = ns.Money.RoundSilver(gold - average)
  local line = diff >= 0 and string.format(L["%s more than your average day"], UI.Coins(diff, 12))
    or string.format(L["%s less than your average day"], UI.Coins(-diff, 12))
  if Stats.Best(list) == entry then line = line .. L[", best day this month"] end
  return line, diff >= 0 and C.good or C.dim
end

local function dayFigures(entry, gold)
  local data = entry.data
  local figures = { { L["Portals"], tostring(data.count or 0) } }
  local open = data.open or 0
  if open >= SHOP_OPEN_MIN then
    figures[#figures + 1] = { isLive(entry) and L["Open so far"] or L["Shop open"], span(open) }
  end
  if open >= PER_HOUR_MIN then
    figures[#figures + 1] = { L["Per hour"], UI.Coins(ns.Money.RoundSilver(gold / open * HOUR), 12) }
  end
  if data.tips then figures[#figures + 1] = { L["Tips"], data.tips > 0 and UI.Coins(data.tips, 12) or L["None"] } end
  return figures
end

local function refreshStats(entry, list)
  local gold = Stats.GoldOf(entry)
  setMoney(pieces.hero, pieces.detail, gold)
  local line, color = deltaLine(gold, list, entry)
  pieces.delta:SetText(line)
  UI.Color(pieces.delta, color)
  local figures = dayFigures(entry, gold)
  for i = 1, 4 do
    local item = figures[i]
    setFigure(pieces.stats[i], item and item[1], item and item[2])
  end
end

local function hideDayChart()
  pieces.day.marks = nil
  pieces.cross:Hide()
  for _, name in ipairs({ "dayGrid", "dayLabels", "area", "line", "rug" }) do pieces[name].Reset() end
  for _, name in ipairs({ "endRing", "endDot", "markRing", "markDot", "mark" }) do pieces[name]:Hide() end
end

local function hourLabels(chart, from, to, xOf)
  local every = (to - from) > 5 * HOUR and 2 * HOUR or HOUR
  for stamp = from, to, every do
    local label = pieces.dayLabels.Get()
    label:SetJustifyH("CENTER")
    label:SetWidth(50)
    label:ClearAllPoints()
    label:SetPoint("TOP", chart, "TOPLEFT", xOf(stamp), -(DAY_BASE + 22))
    label:SetText(date("%H:%M", stamp))
  end
end

local function refreshDayChart(entry)
  hideDayChart()
  local data, sales = entry.data, entry.data.sales
  local chart = pieces.day
  local first, last, from, to = Stats.DayRange(data, isLive(entry), time())
  local step, top = Stats.Scale(Stats.SalesTotal(sales))
  local function xOf(stamp)
    return math.floor(DAY_LEFT + (stamp - from) / (to - from) * (DAY_RIGHT - DAY_LEFT) + 0.5)
  end
  local function yOf(value) return DAY_BASE - value / top * (DAY_BASE - DAY_TOP) end
  drawGrid(pieces.dayGrid, pieces.dayLabels, chart, DAY_LEFT, DAY_RIGHT, top, step, yOf, DAY_LEFT - 8)
  hourLabels(chart, from, to, xOf)

  local function horizontal(start, stop, height)
    local left, right = xOf(start), xOf(stop)
    if right - left < 1 then return end
    local y = yOf(height)
    Place(pieces.line.Get(), chart, left, y - 1, right - left + 1, 2)
    if height > 0 then Place(pieces.area.Get(), chart, left, y, right - left, DAY_BASE - y) end
  end
  local running, at = 0, first
  local marks = {}
  for i, sale in ipairs(sales) do
    horizontal(at, sale.at, running)
    local before = running
    running = running + (sale.gold or 0)
    local x = xOf(sale.at)
    Place(pieces.line.Get(), chart, x - 1, yOf(running), 2, yOf(before) - yOf(running) + 1)
    local tick = pieces.rug.Get()
    Place(tick, chart, x - 1, DAY_BASE + 6, 2, 8)
    UI.Paint(tick, view.sale == i and C.accent or INK.rug)
    marks[i] = { x = x, y = yOf(running), total = running, sale = sale }
    at = sale.at
  end
  horizontal(at, last, running)

  pin(pieces.endRing, chart, xOf(last), yOf(running))
  pin(pieces.endDot, chart, xOf(last), yOf(running))
  pieces.endRing:Show()
  pieces.endDot:Show()
  chart.marks = marks
  showMark(view.sale and marks[view.sale])
end

local function drawShares(order, counts, total)
  pieces.segments.Reset()
  local gap = 2
  local room = SIDE_W - gap * (#order - 1)
  local x = 0
  for i, key in ipairs(order) do
    local share = i == #order and (SIDE_W - x) or math.floor(room * counts[key] / total + 0.5)
    local segment = pieces.segments.Get()
    Place(segment, pieces.side, x, 44, math.max(2, share), 8)
    segment.shape:SetColor(UI.CityColor(key))
    x = x + share + gap
  end
  pieces.legend.Reset()
  local y = 62
  for _, key in ipairs(order) do
    local line = pieces.legend.Get()
    Place(line, pieces.side, 0, y)
    UI.Paint(line.swatch, UI.CityColor(key))
    line.name:SetText(cityName(key))
    line.count:SetText(counts[key])
    line.share:SetText(math.floor(counts[key] / total * 100 + 0.5) .. "%")
    y = y + LEGEND_ROW
  end
  return y
end

local function showSale(row, sale)
  local portal = ns.PortalByKey(sale.city)
  row.time:SetText(date("%H:%M", sale.at))
  row.icon:SetTexture(portal and ns.SpellIcon(portal.spell) or UI.UNKNOWN_ICON)
  row.city:SetText(cityName(sale.city))
  row.gold:SetText(UI.Coins(sale.gold or 0, 12))
  local tip = sale.tip or 0
  row.tip:SetShown(tip > 0)
  row.tip:SetText(tip > 0 and string.format(L["%s tip"], UI.Coins(tip, 10)) or "")
  row.gold:ClearAllPoints()
  row.gold:SetPoint("RIGHT", row, "RIGHT", -10, tip > 0 and 7 or 0)
end

local function refreshSide(entry)
  local sales = entry.data.sales
  local order, counts = Stats.Cities(sales)
  local y = drawShares(order, counts, #sales) + 16
  Place(pieces.listTitle, pieces.side, 0, y)
  pieces.listTitle:SetText(#sales == 1 and L["1 portal"] or string.format(L["%d portals"], #sales))
  y = y + 24
  Place(pieces.scroll, pieces.side, -6, y, SIDE_W + 12, DETAIL_H - y - 14)
  pieces.scrollChild:SetHeight(math.max(ROW_H, #sales * ROW_H))
  pieces.rows.Reset()
  for n = #sales, 1, -1 do
    local row = pieces.rows.Get()
    row.index = n
    row.picked = view.sale == n
    Place(row, pieces.scrollChild, 0, (#sales - n) * ROW_H)
    row.bg:SetColor(row.picked and INK.picked or C.surface, row.picked and 1 or 0)
    showSale(row, sales[n])
  end
end

local function showNote(text, y)
  pieces.note:ClearAllPoints()
  pieces.note:SetShown(text ~= nil)
  if not text then return end
  pieces.note:SetPoint("TOPLEFT", pieces.detail, "TOPLEFT", PAD, -y)
  pieces.note:SetText(text)
end

local function refreshDetail(list)
  local entry = Stats.Find(list, view.picked)
  pieces.date:SetText((entry.today and L["Today, "] or "") .. longDate(entry.stamp))
  pieces.live:SetShown(isLive(entry) and true or false)
  local sold = Stats.GoldOf(entry) > 0
  local detailed = sold and entry.data.sales ~= nil and #entry.data.sales > 0
  if not sold then hideMoney(pieces.hero) end
  pieces.delta:SetShown(sold)
  pieces.dayTitle:SetShown(detailed)
  pieces.side:SetShown(detailed)
  pieces.day:SetShown(detailed)
  if sold then
    refreshStats(entry, list)
  else
    for i = 1, 4 do setFigure(pieces.stats[i], nil) end
  end
  if not sold then
    showNote(entry.today and L["Nothing sold yet today."] or L["Shop closed. No portals sold that day."], 56)
  elseif not detailed then
    showNote(L["This day only has its total. Each portal is kept from PortalShop 1.2 on."], DAY_Y - 14)
  else
    showNote(nil)
  end
  if detailed then
    refreshDayChart(entry)
    refreshSide(entry)
  else
    hideDayChart()
  end
end

local function refreshFooter()
  local all = Stats.AllTime(days())
  local total, count = all.gold, all.count
  if not ns.Demo:Active() then
    local stats = ns.db.global.stats
    total, count = stats.total, stats.count
  end
  local gold = UI.Colored(UI.Coins(total, 12), C.text)
  pieces.allTime:SetText(string.format(L["All time %s from %d portals"], gold, count))
  pieces.bestEver:SetShown(all.bestKey ~= nil)
  if all.bestKey then
    pieces.bestEver:SetText(string.format(L["Best day ever %s on %s"], UI.Colored(UI.Coins(all.best, 12), C.text),
      shortDate(Stats.KeyStamp(all.bestKey))))
  end
end

function Earnings:Refresh()
  if not frame or not frame:IsShown() then return end
  local list = month()
  local totals = Stats.MonthTotals(list)
  refreshHeader()
  refreshSummary(totals)
  refreshChart(list, totals.average)
  refreshDetail(list)
  refreshFooter()
end

function Earnings:Toggle()
  if not frame then build() end
  if frame:IsShown() then
    frame:Hide()
    return
  end
  setMonth(Stats.DateParts(time()))
  frame:Show()
  self:Refresh()
end

function Earnings:OnEnable()
  self:RegisterMessage(ns.CHANGED, "Refresh")
end
