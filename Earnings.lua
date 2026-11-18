local _, ns = ...

local Shop = ns.Shop
local UI = ns.UI
local C = UI.C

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
local HOUR = 3600
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local HERO_SIZE = 50
local HERO_COIN = 24
local HERO_Y = 46
local COIN_TEXTURES = {
  "Interface\\MoneyFrame\\UI-GoldIcon",
  "Interface\\MoneyFrame\\UI-SilverIcon",
  "Interface\\MoneyFrame\\UI-CopperIcon",
}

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

local CITY_COLORS = {
  { 0.88, 0.38, 0.16 },
  { 0.24, 0.56, 0.88 },
  { 0.33, 0.65, 0.28 },
  { 0.63, 0.48, 0.88 },
  { 0.81, 0.36, 0.54 },
  { 0.5, 0.5, 0.5 },
}

local CITY_SLOT = {
  orgrimmar = 1, ironforge = 1,
  thunderbluff = 2, stormwind = 2,
  undercity = 3, darnassus = 3,
  exodar = 4, silvermoon = 4,
  theramore = 5, stonard = 5,
  shattrath = 6, dalaran = 6,
}

local WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
  "November", "December" }

local frame
local view = {}
local pieces = {}

local function pool(make)
  local items, used = {}, 0
  local list = {}
  function list.Reset()
    for i = 1, #items do items[i]:Hide() end
    used = 0
  end
  function list.Get()
    used = used + 1
    local item = items[used]
    if not item then
      item = make()
      items[used] = item
    end
    item:Show()
    return item
  end
  return list
end

local function place(region, parent, x, y, width, height)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  if width then region:SetSize(math.max(1, width), math.max(1, height)) end
end

local function width(text)
  return text:GetStringWidth() or 0
end

local function source()
  return Shop.demo and Shop.demo.days or ns.db.stats.days
end

local function dayParts(stamp)
  local parts = date("*t", stamp)
  return parts.year, parts.month, parts.day, parts.wday
end

local function noon(year, month, day)
  return time({ year = year, month = month, day = day, hour = 12 })
end

local function daysIn(year, month)
  return date("*t", time({ year = year, month = month + 1, day = 0, hour = 12 })).day
end

local function longDate(stamp)
  local _, month, day, wday = dayParts(stamp)
  return WEEKDAYS[wday] .. " " .. day .. " " .. MONTHS[month]
end

local function shortDate(stamp)
  local _, month, day, wday = dayParts(stamp)
  return string.sub(WEEKDAYS[wday], 1, 3) .. " " .. day .. " " .. string.sub(MONTHS[month], 1, 3)
end

local function span(seconds)
  seconds = math.floor(seconds or 0)
  local hours = math.floor(seconds / HOUR)
  local minutes = math.floor(seconds % HOUR / 60)
  return hours .. "h " .. string.format("%02d", minutes) .. "m"
end

local function hourFloor(stamp)
  local parts = date("*t", stamp)
  return stamp - parts.min * 60 - parts.sec
end

local function hourCeil(stamp)
  local floor = hourFloor(stamp)
  if floor == stamp then return stamp end
  return floor + HOUR
end

local function niceStep(top)
  local wanted = math.max(1, top) / 3
  local step = 100
  while true do
    for _, factor in ipairs({ 1, 2, 5 }) do
      if step * factor >= wanted then return step * factor end
    end
    step = step * 10
  end
end

local function axisCoins(copper)
  if copper <= 0 then return "0" end
  return UI.Coins(copper, 10)
end

local function silverRound(copper)
  return math.floor(copper / 100 + 0.5) * 100
end

local function cityOf(key)
  for _, portal in ipairs(ns.PORTALS) do
    if portal.key == key then return portal end
  end
  return nil
end

local function cityColor(key)
  return CITY_COLORS[CITY_SLOT[key] or 6]
end

local function isLive(entry)
  return entry.today and ns.open and not Shop.demo
end

local function monthKey(year, month)
  return year * 12 + month - 1
end

local function firstMonth()
  local earliest
  for key in pairs(source()) do
    if not earliest or key < earliest then earliest = key end
  end
  local year, month = dayParts(time())
  if earliest then
    local y, m = string.match(earliest, "^(%d+)%-(%d+)")
    if y then year, month = tonumber(y), tonumber(m) end
  end
  return monthKey(year, month)
end

local function buildMonth()
  local list, days = {}, source()
  local todayKey = ns.DayKey()
  for d = 1, daysIn(view.year, view.month) do
    local stamp = noon(view.year, view.month, d)
    local key = ns.DayKey(stamp)
    local _, _, _, wday = dayParts(stamp)
    list[d] = {
      key = key,
      day = d,
      wday = wday,
      stamp = stamp,
      data = days[key],
      future = key > todayKey,
      today = key == todayKey,
    }
  end
  return list
end

local function goldOf(entry)
  return entry.data and entry.data.gold or 0
end

local function bestOf(list)
  local best
  for _, entry in ipairs(list) do
    if goldOf(entry) > 0 and (not best or goldOf(entry) > goldOf(best)) then best = entry end
  end
  return best
end

local function pickDefault(list)
  for _, entry in ipairs(list) do
    if entry.today then return entry.key end
  end
  local best = bestOf(list)
  return best and best.key or list[1].key
end

local function setMonth(year, month)
  view.year, view.month = year, month
  view.hover, view.sale = nil, nil
  view.picked = pickDefault(buildMonth())
end

local function moveMonth(step)
  local index = monthKey(view.year, view.month) + step
  setMonth(math.floor(index / 12), index % 12 + 1)
  ns.RefreshEarnings()
end

local function arrow(parent, glyph, step, label)
  local button = UI.Ghost(parent, 32)
  button.glyph = UI.Title(button, 20, C.soft)
  button.glyph:SetJustifyH("CENTER")
  button.glyph:SetPoint("CENTER", 0, 1)
  button.glyph:SetText(glyph)
  button:SetScript("OnClick", function() moveMonth(step) end)
  UI.Tooltip(button, label)
  return button
end

local function buildHeader()
  local title = UI.Title(frame, 19, C.text)
  title:SetPoint("TOPLEFT", PAD, -18)
  title:SetText("Earnings")

  local close = UI.Close(frame, function() frame:Hide() end)
  close:SetPoint("TOPRIGHT", -12, -12)
  local rule = frame:CreateTexture(nil, "ARTWORK")
  rule:SetSize(1, 18)
  rule:SetPoint("RIGHT", close, "LEFT", -8, 0)
  UI.Paint(rule, C.edge)
  pieces.next = arrow(frame, "\226\128\186", 1, "Next month")
  pieces.next:SetPoint("RIGHT", rule, "LEFT", -8, 0)
  pieces.month = UI.Title(frame, 16, C.text)
  pieces.month:SetJustifyH("CENTER")
  pieces.month:SetWidth(132)
  pieces.month:SetPoint("RIGHT", pieces.next, "LEFT", -2, 0)
  pieces.prev = arrow(frame, "\226\128\185", -1, "Previous month")
  pieces.prev:SetPoint("RIGHT", pieces.month, "LEFT", -2, 0)
end

local function figure(parent, x, y, labelSize, valueSize)
  local label = UI.Label(parent, labelSize, C.dim)
  place(label, parent, x, y)
  local value = UI.Title(parent, valueSize, C.text)
  place(value, parent, x, y + labelSize + 5)
  return { label = label, value = value }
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
  if entry.data and goldOf(entry) > 0 then
    tip.value:SetText(UI.Coins(goldOf(entry), 13) .. UI.Hex(C.dim) .. "   " .. (entry.data.count or 0) .. " portals|r")
  else
    tip.value:SetText(UI.Hex(C.dim) .. "Closed|r")
  end
  tip:SetSize(math.max(width(tip.date), width(tip.value)) + 24, 50)
  tip:ClearAllPoints()
  tip:SetPoint("BOTTOM", column, "BOTTOM", 0, CHART_H - BAR_BASE + barHeight + 10)
  tip:Show()
end

local function buildColumn()
  local chart = pieces.chart
  local column = CreateFrame("Button", nil, chart)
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
  column.number = UI.Title(marks, 13, C.dim)
  column.number:SetJustifyH("CENTER")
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
    if not self.entry or self.entry.future then return end
    view.picked, view.sale = self.entry.key, nil
    ns.RefreshEarnings()
  end)
  return column
end

local function buildChart()
  local chart = CreateFrame("Frame", nil, frame)
  place(chart, frame, PAD, CHART_Y, WIDTH - PAD * 2, CHART_H)
  pieces.chart = chart
  pieces.grid = pool(function() return chart:CreateTexture(nil, "BACKGROUND", nil, 1) end)
  pieces.gridLabels = pool(function()
    local label = UI.Label(chart, 13, C.dim, nil, "RIGHT")
    label:SetWidth(GUTTER - 10)
    return label
  end)
  pieces.dashes = pool(function()
    local dash = chart:CreateTexture(nil, "BORDER")
    UI.Paint(dash, INK.dash)
    return dash
  end)
  pieces.plot = CreateFrame("Frame", nil, chart)
  place(pieces.plot, chart, GUTTER, 0, PLOT_W, CHART_H)
  pieces.columns = {}
  for i = 1, 31 do pieces.columns[i] = buildColumn() end
  local average = CreateFrame("Frame", nil, chart)
  average:SetFrameLevel(chart:GetFrameLevel() + 5)
  average:SetSize(10, 18)
  average.bg = average:CreateTexture(nil, "BACKGROUND")
  average.bg:SetAllPoints()
  UI.Paint(average.bg, C.ground)
  average.text = UI.Label(average, 13, C.soft)
  average.text:SetPoint("RIGHT", 0, 0)
  pieces.average = average

  local tip = CreateFrame("Frame", nil, chart)
  tip:SetFrameStrata("TOOLTIP")
  tip.bg = UI.Round(tip, 8)
  tip.bg:SetColor(INK.tip)
  tip.date = UI.Label(tip, 13, C.soft)
  tip.date:SetPoint("TOPLEFT", 12, -8)
  tip.value = UI.Title(tip, 16, C.text)
  tip.value:SetPoint("TOPLEFT", 12, -26)
  tip:Hide()
  pieces.tip = tip
end

local function buildMoney(parent)
  local money = {}
  for i, texture in ipairs(COIN_TEXTURES) do
    local number = UI.Title(parent, HERO_SIZE, { 1, 1, 1 })
    local coin = parent:CreateTexture(nil, "ARTWORK")
    coin:SetTexture(texture)
    coin:SetSize(HERO_COIN, HERO_COIN)
    coin:SetPoint("LEFT", number, "RIGHT", 6, -2)
    money[i] = { number = number, coin = coin }
  end
  return money
end

local function setMoney(money, parent, copper)
  copper = math.max(0, math.floor(copper or 0))
  local values = { math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100 }
  if copper == 0 then values[3] = -1 end
  local left = PAD
  for i, part in ipairs(money) do
    local value = values[i]
    local shown = value ~= 0
    part.number:SetShown(shown)
    part.coin:SetShown(shown)
    if shown then
      part.number:SetText(math.max(0, value))
      place(part.number, parent, left, HERO_Y)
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
  local dot = UI.Dot(box, 6)
  dot:SetPoint("LEFT", 10, 0)
  dot:SetVertexColor(C.good[1], C.good[2], C.good[3])
  local label = UI.Title(box, 13, C.good)
  label:SetPoint("LEFT", dot, "RIGHT", 6, 0)
  label:SetText("Shop open")
  return box
end

local function showMark(mark)
  pieces.markRing:SetShown(mark ~= nil)
  pieces.markDot:SetShown(mark ~= nil)
  pieces.mark:SetShown(mark ~= nil)
  if not mark then return end
  local chart = pieces.day
  pieces.markRing:ClearAllPoints()
  pieces.markRing:SetPoint("CENTER", chart, "TOPLEFT", mark.x, -mark.y)
  pieces.markDot:ClearAllPoints()
  pieces.markDot:SetPoint("CENTER", chart, "TOPLEFT", mark.x, -mark.y)
  local sale = mark.sale
  local city = cityOf(sale.city)
  local line = date("%H:%M", sale.at) .. "  " .. (city and city.name or "No city") .. "  " .. UI.Coins(sale.gold or 0, 11)
  if (sale.tip or 0) > 0 then line = line .. UI.Hex(C.dim) .. " with " .. UI.Coins(sale.tip, 11) .. " tip|r" end
  pieces.mark.title:SetText(line)
  pieces.mark.value:SetText(UI.Coins(mark.total, 13) .. UI.Hex(C.dim) .. " so far|r")
  local boxWidth = math.max(width(pieces.mark.title), width(pieces.mark.value)) + 24
  pieces.mark:SetSize(boxWidth, 46)
  local left = math.max(0, math.min(DAY_W - boxWidth, mark.x - boxWidth / 2))
  place(pieces.mark, chart, left, math.max(-34, mark.y - 60))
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
  if mark then place(pieces.cross, chart, mark.x, DAY_TOP, 1, DAY_BASE - DAY_TOP) end
  showMark(mark)
end

local function buildDayChart(detail)
  local chart = CreateFrame("Frame", nil, detail)
  place(chart, detail, PAD, DAY_Y, DAY_W, DAY_H)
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
    if not index then return end
    view.sale = view.sale ~= index and index or nil
    ns.RefreshEarnings()
  end)
  pieces.cross = chart:CreateTexture(nil, "ARTWORK", nil, -1)
  UI.Paint(pieces.cross, INK.dash)
  pieces.cross:Hide()
  pieces.dayGrid = pool(function() return chart:CreateTexture(nil, "BACKGROUND", nil, 1) end)
  pieces.dayLabels = pool(function() return UI.Label(chart, 12, C.dim) end)
  pieces.area = pool(function()
    local area = chart:CreateTexture(nil, "BORDER")
    UI.Paint(area, C.gold, 0.1)
    return area
  end)
  pieces.line = pool(function()
    local line = chart:CreateTexture(nil, "ARTWORK")
    UI.Paint(line, C.gold)
    return line
  end)
  pieces.rug = pool(function() return chart:CreateTexture(nil, "ARTWORK") end)
  local function dot(size, layer, color)
    local mark = UI.Dot(chart, size, layer)
    mark:SetVertexColor(color[1], color[2], color[3])
    return mark
  end
  pieces.endRing = dot(16, "OVERLAY", INK.panel)
  pieces.endDot = dot(12, "OVERLAY", C.gold)
  pieces.markRing = dot(16, "OVERLAY", INK.panel)
  pieces.markDot = dot(12, "OVERLAY", C.accent)
  pieces.endDot:SetDrawLayer("OVERLAY", 2)
  pieces.markDot:SetDrawLayer("OVERLAY", 2)
  local mark = CreateFrame("Frame", nil, chart)
  mark:SetFrameLevel(chart:GetFrameLevel() + 5)
  mark.bg = UI.Round(mark, 8)
  mark.bg:SetColor(INK.tip)
  mark:SetFrameStrata("TOOLTIP")
  mark:EnableMouse(false)
  mark.title = UI.Label(mark, 13, C.soft)
  mark.title:SetPoint("TOPLEFT", 12, -8)
  mark.value = UI.Title(mark, 15, C.text)
  mark.value:SetPoint("TOPLEFT", 12, -25)
  mark:Hide()
  pieces.mark = mark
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
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(22, 22)
  row.icon:SetPoint("LEFT", 58, 0)
  row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  UI.RoundIcon(row, row.icon)
  row.city = UI.Label(row, 15, C.text)
  row.city:SetPoint("LEFT", row.icon, "RIGHT", 10, 0)
  row.city:SetWidth(120)
  row.gold = UI.Title(row, 15, C.text)
  row.gold:SetJustifyH("RIGHT")
  row.gold:SetPoint("RIGHT", -10, 0)
  row.tip = UI.Label(row, 12, C.dim)
  row.tip:SetJustifyH("RIGHT")
  row.tip:SetPoint("TOPRIGHT", row.gold, "BOTTOMRIGHT", 0, -1)
  row:SetScript("OnClick", function(self)
    view.sale = view.sale ~= self.index and self.index or nil
    ns.RefreshEarnings()
  end)
  return row
end

local function buildSide(detail)
  local side = CreateFrame("Frame", nil, detail)
  place(side, detail, SIDE_X, 0, SIDE_W, DETAIL_H)
  pieces.side = side
  pieces.sideTitle = UI.Title(side, 14, C.soft)
  place(pieces.sideTitle, side, 0, 22)
  pieces.sideTitle:SetText("Where they went")
  pieces.segments = pool(function()
    local segment = CreateFrame("Frame", nil, side)
    segment.shape = UI.Round(segment, 4, "ARTWORK")
    return segment
  end)
  pieces.legend = pool(function()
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
    line.count = UI.Title(line, 14, C.text)
    line.count:SetJustifyH("RIGHT")
    line.count:SetPoint("RIGHT", line.share, "LEFT", -6, 0)
    return line
  end)
  pieces.listTitle = UI.Title(side, 14, C.soft)

  local scroll = CreateFrame("ScrollFrame", nil, side)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    local range = self:GetVerticalScrollRange() or 0
    self:SetVerticalScroll(math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * ROW_H * 2)))
  end)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(SIDE_W + 12, ROW_H)
  scroll:SetScrollChild(child)
  pieces.scroll, pieces.scrollChild = scroll, child
  pieces.rows = pool(function() return buildRow(child) end)
end

local function buildDetail()
  local detail = CreateFrame("Frame", nil, frame)
  place(detail, frame, 0, DETAIL_Y, WIDTH, DETAIL_H)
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
  place(pieces.date, detail, PAD, 22)
  pieces.live = chip(detail)
  pieces.live:SetPoint("LEFT", pieces.date, "RIGHT", 12, 0)
  pieces.hero = buildMoney(detail)
  pieces.delta = UI.Label(detail, 15, C.dim)
  place(pieces.delta, detail, PAD, 108)
  pieces.stats = {}
  for i = 1, 4 do pieces.stats[i] = figure(detail, PAD + (i - 1) * STAT_GAP, 134, 13, 19) end
  pieces.dayTitle = UI.Title(detail, 14, C.soft)
  place(pieces.dayTitle, detail, PAD, 192)
  pieces.dayTitle:SetText("Through the day")
  pieces.note = UI.Label(detail, 15, C.dim)
  pieces.note:SetWordWrap(true)
  pieces.note:SetWidth(DAY_W)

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
  frame = CreateFrame("Frame", "PortalShopEarnings", UIParent)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  UI.Window(frame)
  if UISpecialFrames then table.insert(UISpecialFrames, "PortalShopEarnings") end
  buildHeader()
  buildSummary()
  buildChart()
  buildDetail()
  buildFooter()
  frame:SetScript("OnShow", function() ns.RefreshEarnings() end)
  frame:Hide()
end

local function setFigure(item, label, value)
  item.label:SetShown(label ~= nil)
  item.value:SetShown(label ~= nil)
  if not label then return end
  item.label:SetText(label)
  item.value:SetText(value)
end

local function refreshHeader()
  local index = monthKey(view.year, view.month)
  local year, month = dayParts(time())
  pieces.month:SetText(MONTHS[view.month] .. " " .. view.year)
  pieces.prev:SetEnabled(index > firstMonth())
  pieces.next:SetEnabled(index < monthKey(year, month))
  UI.Color(pieces.prev.glyph, index > firstMonth() and C.soft or C.edge)
  UI.Color(pieces.next.glyph, index < monthKey(year, month) and C.soft or C.edge)
end

local function monthFigures(list)
  local gold, portals, open, elapsed = 0, 0, 0, 0
  for _, entry in ipairs(list) do
    if not entry.future then elapsed = elapsed + 1 end
    if goldOf(entry) > 0 then
      gold = gold + goldOf(entry)
      portals = portals + (entry.data.count or 0)
      open = open + 1
    end
  end
  return gold, portals, open, elapsed
end

local function refreshSummary(list)
  local gold, portals, open, elapsed = monthFigures(list)
  local average = open > 0 and silverRound(gold / open) or 0
  setFigure(pieces.summary[1], "Earned in " .. MONTHS[view.month], UI.Coins(gold, 14))
  setFigure(pieces.summary[2], "Portals", tostring(portals))
  setFigure(pieces.summary[3], "Average day", UI.Coins(average, 14))
  setFigure(pieces.summary[4], "Days open", open .. UI.Hex(C.dim) .. " of " .. elapsed .. "|r")
  return average
end

local function refreshChart(list, average)
  local best = bestOf(list)
  local peak = best and goldOf(best) or 0
  local step = niceStep(peak * 1.05)
  local top = math.max(step, math.ceil(peak * 1.05 / step) * step)
  local function y(value) return BAR_BASE - value / top * (BAR_BASE - BAR_TOP) end
  pieces.grid.Reset()
  pieces.gridLabels.Reset()
  local value = 0
  while value <= top do
    local line = pieces.grid.Get()
    place(line, pieces.chart, GUTTER, y(value), PLOT_W, 1)
    UI.Paint(line, value == 0 and INK.base or INK.grid)
    local label = pieces.gridLabels.Get()
    label:ClearAllPoints()
    label:SetPoint("RIGHT", pieces.chart, "TOPLEFT", GUTTER - 10, -y(value))
    label:SetText(axisCoins(value))
    value = value + step
  end

  local slot = PLOT_W / #list
  for i, column in ipairs(pieces.columns) do
    local entry = list[i]
    column.entry = entry
    if entry then
      local picked = entry.key == view.picked
      local gold = goldOf(entry)
      local height = gold > 0 and math.max(6, math.floor(gold / top * (BAR_BASE - BAR_TOP) + 0.5)) or 0
      column:ClearAllPoints()
      column:SetPoint("TOPLEFT", pieces.plot, "TOPLEFT", (i - 1) * slot, 0)
      column:SetWidth(slot)
      column.barHeight = height
      column.bar:SetHeight(math.max(1, height))
      column.bar:SetShown(height > 0)
      column.baseColor = picked and INK.barPicked or (entry.today and INK.barToday or INK.bar)
      column.hoverColor = picked and INK.barPicked or { column.baseColor[1] * 1.3, column.baseColor[2] * 1.3, column.baseColor[3] * 1.3 }
      column.fill:SetColor(column.baseColor)
      column.well:SetColor(INK.well, picked and 1 or 0)
      column.closed:SetShown(not entry.future and gold == 0)
      column.number:SetText(entry.day)
      local weekend = entry.wday == 1 or entry.wday == 7
      local color = C.dim
      if entry.future then color = INK.closed elseif picked then color = C.gold elseif weekend then color = C.soft end
      UI.Color(column.number, color)
      column:SetEnabled(not entry.future)
      column:Show()
    else
      column:Hide()
    end
  end

  pieces.dashes.Reset()
  local hasAverage = average > 0
  pieces.average:SetShown(hasAverage)
  if hasAverage then
    local at = math.floor(y(average) + 0.5)
    local x = 0
    while x < PLOT_W do
      local dash = pieces.dashes.Get()
      place(dash, pieces.chart, GUTTER + x, at, math.min(DASH, PLOT_W - x), 1)
      x = x + DASH + DASH_GAP
    end
    pieces.average.text:SetText("Average " .. UI.Coins(average, 10))
    pieces.average:SetWidth(width(pieces.average.text) + 8)
    pieces.average:ClearAllPoints()
    pieces.average:SetPoint("BOTTOMRIGHT", pieces.chart, "TOPRIGHT", 0, -(at - 3))
  end
end

local function pickedEntry(list)
  for _, entry in ipairs(list) do
    if entry.key == view.picked then return entry end
  end
  return list[1]
end

local function otherAverage(list, picked)
  local gold, days = 0, 0
  for _, entry in ipairs(list) do
    if entry ~= picked and goldOf(entry) > 0 then
      gold = gold + goldOf(entry)
      days = days + 1
    end
  end
  return days > 0 and gold / days or nil
end

local function refreshStats(entry, list)
  local data = entry.data
  local gold = goldOf(entry)
  setMoney(pieces.hero, pieces.detail, gold)
  local average = otherAverage(list, entry)
  local best = bestOf(list)
  if average then
    local diff = silverRound(gold - average)
    local line = diff >= 0 and (UI.Coins(diff, 12) .. " more than your average day") or
      (UI.Coins(-diff, 12) .. " less than your average day")
    if best == entry then line = line .. ", best day this month" end
    pieces.delta:SetText(line)
    UI.Color(pieces.delta, diff >= 0 and C.good or C.dim)
  else
    pieces.delta:SetText("Your first day in this month")
    UI.Color(pieces.delta, C.dim)
  end
  local figures = { { "Portals", tostring(data.count or 0) } }
  local open = data.open or 0
  if open >= 60 then figures[#figures + 1] = { isLive(entry) and "Open so far" or "Shop open", span(open) } end
  if open >= 600 then figures[#figures + 1] = { "Per hour", UI.Coins(silverRound(gold / open * HOUR), 12) } end
  if data.tips then figures[#figures + 1] = { "Tips", data.tips > 0 and UI.Coins(data.tips, 12) or "None" } end
  for i = 1, 4 do
    local item = figures[i]
    setFigure(pieces.stats[i], item and item[1], item and item[2])
  end
end

local function hideDayChart()
  pieces.day.marks = nil
  pieces.cross:Hide()
  pieces.dayGrid.Reset()
  pieces.dayLabels.Reset()
  pieces.area.Reset()
  pieces.line.Reset()
  pieces.rug.Reset()
  pieces.endRing:Hide()
  pieces.endDot:Hide()
  pieces.markRing:Hide()
  pieces.markDot:Hide()
  pieces.mark:Hide()
end

local function refreshDayChart(entry)
  hideDayChart()
  local data, sales = entry.data, entry.data.sales
  local chart = pieces.day
  local first, last = data.first or sales[1].at, data.last or sales[#sales].at
  first = math.min(first, sales[1].at)
  last = math.max(last, sales[#sales].at)
  if isLive(entry) then last = math.max(last, time()) end
  local t0, t1 = hourFloor(first), hourCeil(last)
  if t1 - t0 < HOUR then t1 = t0 + HOUR end
  local total = 0
  for _, sale in ipairs(sales) do total = total + (sale.gold or 0) end
  local step = niceStep(total * 1.05)
  local top = math.max(step, math.ceil(total * 1.05 / step) * step)
  local function x(stamp) return math.floor(DAY_LEFT + (stamp - t0) / (t1 - t0) * (DAY_RIGHT - DAY_LEFT) + 0.5) end
  local function y(value) return DAY_BASE - value / top * (DAY_BASE - DAY_TOP) end

  local value = 0
  while value <= top do
    local line = pieces.dayGrid.Get()
    place(line, chart, DAY_LEFT, y(value), DAY_RIGHT - DAY_LEFT, 1)
    UI.Paint(line, value == 0 and INK.base or INK.grid)
    local label = pieces.dayLabels.Get()
    label:SetJustifyH("RIGHT")
    label:SetWidth(DAY_LEFT - 8)
    label:ClearAllPoints()
    label:SetPoint("RIGHT", chart, "TOPLEFT", DAY_LEFT - 8, -y(value))
    label:SetText(axisCoins(value))
    value = value + step
  end
  local every = (t1 - t0) > 5 * HOUR and 2 * HOUR or HOUR
  for stamp = t0, t1, every do
    local label = pieces.dayLabels.Get()
    label:SetJustifyH("CENTER")
    label:SetWidth(50)
    label:ClearAllPoints()
    label:SetPoint("TOP", chart, "TOPLEFT", x(stamp), -(DAY_BASE + 22))
    label:SetText(date("%H:%M", stamp))
  end

  local function horizontal(from, to, height)
    local left, right = x(from), x(to)
    if right - left < 1 then return end
    local top = y(height)
    place(pieces.line.Get(), chart, left, top - 1, right - left + 1, 2)
    if height > 0 then place(pieces.area.Get(), chart, left, top, right - left, DAY_BASE - top) end
  end
  local running, at = 0, first
  local marks = {}
  for i, sale in ipairs(sales) do
    horizontal(at, sale.at, running)
    local before = running
    running = running + (sale.gold or 0)
    local left = x(sale.at)
    place(pieces.line.Get(), chart, left - 1, y(running), 2, y(before) - y(running) + 1)
    local tick = pieces.rug.Get()
    place(tick, chart, left - 1, DAY_BASE + 6, 2, 8)
    UI.Paint(tick, view.sale == i and C.accent or INK.rug)
    marks[i] = { x = left, y = y(running), total = running, sale = sale }
    at = sale.at
  end
  horizontal(at, last, running)

  local endX, endY = x(last), y(running)
  pieces.endRing:ClearAllPoints()
  pieces.endRing:SetPoint("CENTER", chart, "TOPLEFT", endX, -endY)
  pieces.endDot:ClearAllPoints()
  pieces.endDot:SetPoint("CENTER", chart, "TOPLEFT", endX, -endY)
  pieces.endRing:Show()
  pieces.endDot:Show()

  chart.marks = marks
  showMark(view.sale and marks[view.sale])
end

local function refreshSide(entry)
  local sales = entry.data.sales
  local counts, order = {}, {}
  for _, sale in ipairs(sales) do
    local key = sale.city or "none"
    if not counts[key] then order[#order + 1] = key end
    counts[key] = (counts[key] or 0) + 1
  end
  table.sort(order, function(a, b)
    if counts[a] ~= counts[b] then return counts[a] > counts[b] end
    return a < b
  end)

  pieces.segments.Reset()
  local gap = 2
  local room = SIDE_W - gap * (#order - 1)
  local x = 0
  for i, key in ipairs(order) do
    local segment = pieces.segments.Get()
    local share = i == #order and (SIDE_W - x) or math.floor(room * counts[key] / #sales + 0.5)
    place(segment, pieces.side, x, 44, math.max(2, share), 8)
    segment.shape:SetColor(cityColor(key))
    x = x + share + gap
  end

  pieces.legend.Reset()
  local y = 62
  for _, key in ipairs(order) do
    local line = pieces.legend.Get()
    place(line, pieces.side, 0, y)
    local color = cityColor(key)
    UI.Paint(line.swatch, color)
    local city = cityOf(key)
    line.name:SetText(city and city.name or "No city")
    line.count:SetText(counts[key])
    line.share:SetText(math.floor(counts[key] / #sales * 100 + 0.5) .. "%")
    y = y + LEGEND_ROW
  end

  y = y + 16
  place(pieces.listTitle, pieces.side, 0, y)
  pieces.listTitle:SetText(#sales .. (#sales == 1 and " portal" or " portals"))
  y = y + 24
  local height = DETAIL_H - y - 14
  place(pieces.scroll, pieces.side, -6, y, SIDE_W + 12, height)
  pieces.scrollChild:SetHeight(math.max(ROW_H, #sales * ROW_H))

  pieces.rows.Reset()
  for n = #sales, 1, -1 do
    local sale = sales[n]
    local row = pieces.rows.Get()
    row.index = n
    row.picked = view.sale == n
    place(row, pieces.scrollChild, 0, (#sales - n) * ROW_H)
    row.bg:SetColor(row.picked and INK.picked or C.surface, row.picked and 1 or 0)
    local city = cityOf(sale.city)
    row.time:SetText(date("%H:%M", sale.at))
    row.icon:SetTexture(city and ns.SpellIcon(city.spell) or UNKNOWN_ICON)
    row.city:SetText(city and city.name or "No city")
    row.gold:SetText(UI.Coins(sale.gold or 0, 12))
    local tip = sale.tip or 0
    row.tip:SetShown(tip > 0)
    row.tip:SetText(tip > 0 and (UI.Coins(tip, 10) .. " tip") or "")
    row.gold:ClearAllPoints()
    row.gold:SetPoint("RIGHT", row, "RIGHT", -10, tip > 0 and 7 or 0)
  end
end

local function refreshDetail(list)
  local entry = pickedEntry(list)
  local data = entry.data
  pieces.date:SetText((entry.today and "Today, " or "") .. longDate(entry.stamp))
  pieces.live:SetShown(isLive(entry) and true or false)
  local sold = data and goldOf(entry) > 0
  local detailed = sold and data.sales and #data.sales > 0
  if not sold then hideMoney(pieces.hero) end
  pieces.delta:SetShown(sold and true or false)
  pieces.dayTitle:SetShown(detailed and true or false)
  pieces.side:SetShown(detailed and true or false)
  pieces.day:SetShown(detailed and true or false)
  if sold then
    refreshStats(entry, list)
  else
    for i = 1, 4 do setFigure(pieces.stats[i], nil) end
  end
  pieces.note:ClearAllPoints()
  if not sold then
    pieces.note:SetPoint("TOPLEFT", pieces.detail, "TOPLEFT", PAD, -56)
    pieces.note:SetText(entry.today and "Nothing sold yet today." or "Shop closed. No portals sold that day.")
    pieces.note:Show()
  elseif not detailed then
    pieces.note:SetPoint("TOPLEFT", pieces.detail, "TOPLEFT", PAD, -DAY_Y + 14)
    pieces.note:SetText("This day only has its total. Each portal is kept from PortalShop 1.2 on.")
    pieces.note:Show()
  else
    pieces.note:Hide()
  end
  if detailed then
    refreshDayChart(entry)
    refreshSide(entry)
  else
    hideDayChart()
  end
end

local function refreshFooter()
  local stats = ns.db.stats
  local total, count = stats.total, stats.count
  local best, bestKey = 0, nil
  for key, day in pairs(source()) do
    if (day.gold or 0) > best then best, bestKey = day.gold, key end
  end
  if Shop.demo then
    total, count = 0, 0
    for _, day in pairs(source()) do
      total = total + (day.gold or 0)
      count = count + (day.count or 0)
    end
  end
  local value = UI.Hex(C.text)
  pieces.allTime:SetText("All time " .. value .. UI.Coins(total, 12) .. "|r from " .. count .. " portals")
  pieces.bestEver:SetShown(bestKey ~= nil)
  if bestKey then
    local y, m, d = string.match(bestKey, "^(%d+)%-(%d+)%-(%d+)$")
    local stamp = noon(tonumber(y), tonumber(m), tonumber(d))
    pieces.bestEver:SetText("Best day ever " .. value .. UI.Coins(best, 12) .. "|r on " .. shortDate(stamp))
  end
end

function ns.RefreshEarnings()
  if not frame or not frame:IsShown() then return end
  local list = buildMonth()
  refreshHeader()
  local average = refreshSummary(list)
  refreshChart(list, average)
  refreshDetail(list)
  refreshFooter()
end

function ns.ToggleEarnings()
  if not frame then build() end
  if frame:IsShown() then
    frame:Hide()
    return
  end
  local year, month = dayParts(time())
  setMonth(year, month)
  frame:Show()
  ns.RefreshEarnings()
end
