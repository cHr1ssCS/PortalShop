local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Stats = ns.Stats
local Kit = UI.EarningsKit
local INK = Kit.INK
local Place = UI.Place

local SaleList = {}
Kit.SaleList = SaleList

local SIDE_W = Kit.SIDE_W
local SIDE_X = Kit.WIDTH - Kit.PAD - SIDE_W
local LEGEND_ROW = 22
local ROW_H = 38
local SHARE_GAP = 2

local pieces = {}

local function buildRow(child, onToggle)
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
  row.city:SetWidth(150)
  row.gold = UI.Title(row, 15, C.text, "RIGHT")
  row.gold:SetPoint("RIGHT", -10, 0)
  row.tip = UI.Label(row, 12, C.dim, nil, "RIGHT")
  row.tip:SetPoint("TOPRIGHT", row.gold, "BOTTOMRIGHT", 0, -1)
  row:SetScript("OnClick", function(self) onToggle(self.index) end)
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

function SaleList.Build(detail, onToggle)
  local side = CreateFrame("Frame", nil, detail)
  Place(side, detail, SIDE_X, 0, SIDE_W, Kit.DETAIL_H)
  pieces.side = side
  local title = UI.Title(side, 11, C.accent)
  Place(title, side, 0, 24)
  title:SetText(string.upper(L["Where they went"]))
  pieces.segments = UI.Pool(function()
    local segment = CreateFrame("Frame", nil, side)
    segment.shape = UI.Round(segment, 4, "ARTWORK")
    return segment
  end)
  pieces.legend = UI.Pool(function() return buildLegendLine(side) end)
  pieces.listTitle = UI.Title(side, 11, C.accent)
  local scroll = CreateFrame("ScrollFrame", nil, side)
  UI.Scroll(scroll, ROW_H * 2)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(SIDE_W + 12, ROW_H)
  scroll:SetScrollChild(child)
  UI.ScrollThumb(scroll)
  pieces.scroll, pieces.scrollChild = scroll, child
  pieces.rows = UI.Pool(function() return buildRow(child, onToggle) end)
end

function SaleList.SetShown(shown)
  pieces.side:SetShown(shown)
end

local function drawShares(order, counts, total)
  pieces.segments.Reset()
  local room = SIDE_W - SHARE_GAP * (#order - 1)
  local x = 0
  for i, key in ipairs(order) do
    local share = i == #order and (SIDE_W - x) or math.floor(room * counts[key] / total + 0.5)
    local segment = pieces.segments.Get()
    Place(segment, pieces.side, x, 44, math.max(2, share), 8)
    segment.shape:SetColor(UI.CityColor(key))
    x = x + share + SHARE_GAP
  end
  pieces.legend.Reset()
  local y = 62
  for _, key in ipairs(order) do
    local line = pieces.legend.Get()
    Place(line, pieces.side, 0, y)
    UI.Paint(line.swatch, UI.CityColor(key))
    line.name:SetText(Kit.CityName(key))
    line.count:SetText(counts[key])
    line.share:SetText(math.floor(counts[key] / total * 100 + 0.5) .. "%")
    y = y + LEGEND_ROW
  end
  return y
end

local function showSale(row, sale)
  row.time:SetText(date("%H:%M", sale.at))
  row.icon:SetTexture(Kit.SaleIcon(sale))
  row.city:SetText(Kit.SaleWho(sale))
  row.gold:SetText(UI.Coins(sale.gold or 0, 12))
  local tip = sale.tip or 0
  row.tip:SetShown(tip > 0)
  row.tip:SetText(tip > 0 and string.format(L["%s tip"], UI.Coins(tip, 10)) or "")
  row.gold:ClearAllPoints()
  row.gold:SetPoint("RIGHT", row, "RIGHT", -10, tip > 0 and 7 or 0)
end

local function regulars(sales)
  local count = 0
  for _, sale in ipairs(sales) do
    if ns.Regulars.IsRegular(sale.visit) then count = count + 1 end
  end
  return count
end

local function countText(sales)
  local count = #sales
  if Stats.Portals(sales) == count then return count == 1 and L["1 portal"] or string.format(L["%d portals"], count) end
  return count == 1 and L["1 sale"] or string.format(L["%d sales"], count)
end

function SaleList.Title(sales)
  local base, back = countText(sales), regulars(sales)
  if back == 0 then return base end
  return string.format(L["%s, %d from regulars"], base, back)
end

function SaleList.Refresh(entry, selected)
  local sales = entry.data.sales
  local order, counts = Stats.Cities(sales)
  local y = drawShares(order, counts, #sales) + 16
  Place(pieces.listTitle, pieces.side, 0, y)
  pieces.listTitle:SetText(string.upper(SaleList.Title(sales)))
  y = y + 24
  Place(pieces.scroll, pieces.side, -6, y, SIDE_W + 12, Kit.DETAIL_H - y - 14)
  pieces.scrollChild:SetHeight(math.max(ROW_H, #sales * ROW_H))
  pieces.rows.Reset()
  for n = #sales, 1, -1 do
    local row = pieces.rows.Get()
    row.index = n
    row.picked = selected == n
    Place(row, pieces.scrollChild, 0, (#sales - n) * ROW_H)
    row.bg:SetColor(row.picked and INK.picked or C.surface, row.picked and 1 or 0)
    showSale(row, sales[n])
  end
end
