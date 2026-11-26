local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Customers = ns.Customers

local MainWindow = ns.addon:NewModule("MainWindow", "AceEvent-3.0")
ns.MainWindow = MainWindow

local WIDTH = 372
local PAD = 10
local INNER = WIDTH - PAD * 2
local ROWS = 8
local ROW_HEIGHT = 32
local HERO_TOP = 64
local HERO_HEIGHT = 80
local CELL_HEIGHT = 38
local CELL_GAP = 6
local CELLS_PER_ROW = 3
local FOOTER_HEIGHT = 42
local CREDIT_ROW = 30
local CELL_NAME_INSET = 6 + 26 + 8
local CELL_COUNT_ROOM = 26
local STRIP_TOP = HERO_TOP + HERO_HEIGHT + 8
local TICK = 0.5
local DEFAULT_POINT = { "CENTER", UIParent, "CENTER", 320, 60 }

local frame, statsText, emptyText, notice, footer
local rows, cells = {}, {}
local stripHeight = CELL_HEIGHT

local function buildCell(index)
  local cell = CreateFrame("Button", "PortalShopPortal" .. index, frame, "SecureActionButtonTemplate")
  cell:SetHeight(CELL_HEIGHT)
  cell:RegisterForClicks("AnyUp", "AnyDown")
  cell.bg = UI.Round(cell, 8)
  UI.Hover(cell, cell.bg, C.surface, C.raised)
  cell.icon = UI.Icon(cell, 26)
  cell.icon:SetPoint("LEFT", 6, 0)
  cell.name = UI.Title(cell, 14, C.soft)
  cell.name:SetPoint("LEFT", cell.icon, "RIGHT", 8, 0)
  cell.count = UI.Title(cell, 14, C.dim, "RIGHT")
  cell.count:SetPoint("RIGHT", -10, 0)
  UI.Tooltip(cell, function(self) return self.title or "" end, L["Opens this portal now, paid or not."])
  cells[index] = cell
  return cell
end

local function fitName(cell, portal, width)
  local room = width - CELL_NAME_INSET - CELL_COUNT_ROOM
  cell.name:SetWidth(room)
  cell.name:SetText(portal.name)
  if (cell.name:GetStringWidth() or 0) > room and portal.short then cell.name:SetText(portal.short) end
end

local function layoutCell(cell, index, count, portal)
  local line = math.floor((index - 1) / CELLS_PER_ROW)
  local column = (index - 1) % CELLS_PER_ROW
  local inRow = math.min(CELLS_PER_ROW, count - line * CELLS_PER_ROW)
  local width = math.floor((INNER - CELL_GAP * (inRow - 1)) / inRow)
  cell:SetWidth(width)
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + column * (width + CELL_GAP),
    -(STRIP_TOP + line * (CELL_HEIGHT + CELL_GAP)))
  fitName(cell, portal, width)
end

local function rebuildCells()
  local offered = ns.Portals:Offered()
  local count = #offered
  for i, portal in ipairs(offered) do
    local cell = cells[i] or buildCell(i)
    cell.key = portal.key
    cell.title = portal.spellName
    cell.icon:SetTexture(ns.SpellIcon(portal.spell) or UI.UNKNOWN_ICON)
    cell:SetAttribute("type", "spell")
    cell:SetAttribute("spell", portal.spellName)
    layoutCell(cell, i, count, portal)
    cell:Show()
  end
  for i = count + 1, #cells do cells[i]:Hide() end
  local lines = math.max(1, math.ceil(count / CELLS_PER_ROW))
  stripHeight = lines * CELL_HEIGHT + (lines - 1) * CELL_GAP
end

function MainWindow:RebuildPortals()
  if not frame then return end
  ns.Secure.Run("portals", function()
    rebuildCells()
    self:Refresh()
  end)
end

local STATUS = {
  lead = function(customer)
    if customer.offered then return L["Offer sent"], C.dim end
    return L["Asked in chat"], C.dim
  end,
  queued = function(customer)
    if Customers:Held(customer) then return L["Invite after the portal"], C.soft end
    return L["Waiting for a slot"], C.soft
  end,
  invited = function() return L["Invited"], C.accent end,
  busy = function() return L["In another group"], C.dim end,
  left = function() return L["Paid, left the group"], C.gold end,
  ported = function() return L["Portal open"], C.accent end,
  paid = function(customer)
    if not customer.dest then return L["Paid, needs a city"], C.gold end
    local tip = Customers:Tip(customer)
    if tip > 0 then return string.format(L["Paid +%s tip"], UI.Coins(tip)), C.gold end
    return L["Paid"], C.gold
  end,
  joined = function(customer)
    local owed = UI.Coins(Customers:Owed(customer))
    if customer.paid > 0 then return string.format(L["%s short"], owed), C.bad end
    return string.format(L["Owes %s"], owed), C.soft
  end,
}

local function statusOf(customer)
  if customer.unclear and not customer.dest then return L["City unclear"], C.gold end
  return STATUS[customer.status](customer)
end

local function removeClicked(row)
  local customer = row.customer
  if not customer then return end
  if IsShiftKeyDown() then ns.Group:Block(customer.name) else Customers:Remove(customer) end
end

local function buildRow(index)
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(INNER, ROW_HEIGHT)
  row:RegisterForClicks("LeftButtonUp")
  row.bg = UI.Round(row, 8)
  UI.Hover(row, row.bg, C.surface, C.surface, 0, 1)
  row.dest = CreateFrame("Button", nil, row)
  row.dest:SetSize(24, 24)
  row.dest:SetPoint("LEFT", 6, 0)
  row.dest.icon = UI.Icon(row.dest, 20)
  row.dest.icon:SetPoint("CENTER")
  row.dest:SetScript("OnClick", function() if row.customer then Customers:CycleDest(row.customer) end end)
  UI.Tooltip(row.dest, L["City"], L["Click to change the city for this customer."])
  row.name = UI.Label(row, 15, C.text)
  row.name:SetPoint("LEFT", row.dest, "RIGHT", 8, 0)
  row.name:SetWidth(160)
  row.status = UI.Title(row, 14, C.soft, "RIGHT")
  row.status:SetPoint("RIGHT", -34, 0)
  row.status:SetWidth(140)
  row.remove = UI.Close(row, function() removeClicked(row) end, 24, 17)
  row.remove:SetPoint("RIGHT", -4, 0)
  UI.Tooltip(row.remove, L["Remove"], L["Click removes this customer from the list. Shift-click blocks them for good."])
  row:SetScript("OnClick", function() if row.customer then ns.Group:Engage(row.customer) end end)
  UI.Tooltip(row, L["Customer"], L["Click whispers the price and invites, if they are not in your group yet."])
  rows[index] = row
  return row
end

local function showRow(row, customer, y)
  local portal = ns.Portals:Get(customer.dest)
  local text, color = statusOf(customer)
  row.dest.icon:SetTexture(portal and ns.SpellIcon(portal.spell) or UI.UNKNOWN_ICON)
  row.name:SetText(customer.name)
  UI.Color(row.name, customer.status == "lead" and C.soft or C.text)
  row.status:SetText(text)
  UI.Color(row.status, color)
  row:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
  row:Show()
end

local function refreshStrip()
  local waiting, paid = Customers:Waiting()
  for _, cell in ipairs(cells) do
    if cell:IsShown() then
      local count = waiting[cell.key] or 0
      cell.count:SetText(count > 0 and count or "")
      UI.Color(cell.count, paid[cell.key] and C.gold or C.dim)
      UI.Color(cell.name, count > 0 and C.text or C.soft)
    end
  end
end

local function refreshStats()
  local demo = ns.Demo:Figures()
  local day = demo or ns.Database.Today()
  local runes = ns.RuneCount()
  local rate = demo and demo.rate or ns.Session:PerHour()
  local function value(text, color) return UI.Colored(text, color or C.text) end
  local parts = { string.format(L["Today %s"], value(UI.Coins(ns.Money.FloorSilver(day.gold)))) }
  if rate then parts[#parts + 1] = string.format(L["Hour %s"], value(UI.Coins(ns.Money.FloorSilver(rate)))) end
  parts[#parts + 1] = string.format(L["Portals %s"], value(day.count))
  if runes > 0 or not ns.Portals:RunesFree() then
    local warn = runes < ns.db.profile.runeWarn and C.bad or C.text
    parts[#parts + 1] = string.format(L["Runes %s"], value(runes, warn))
  end
  statsText:SetText(table.concat(parts, "   "))
end

local function adState()
  local demo = ns.Demo:Figures()
  local wait = demo and demo.adIn or ns.Ads:ReadyIn()
  local open = ns.Session:IsOpen()
  if wait > 0 then return string.format(L["Next ad in %ds"], wait), C.dim, 1 - wait / ns.Ads:Gap() end
  if open and ns.Portals:Paused() then return L["Ads wait until the portal closes"], C.dim, 1 end
  if ns.Ads:AutoArmed() then return L["Ad goes out on your next key press"], C.accent, 1 end
  if ns.db.profile.autoAd and not open then return L["Ads start when the shop is open"], C.dim, 1 end
  return L["Ready to advertise"], C.soft, 1
end

local function refreshAd()
  local text, color, progress = adState()
  footer.text:SetText(text)
  UI.Color(footer.text, color)
  footer.advertise:SetShown(ns.db.profile.autoAd ~= true)
  progress = math.max(0, math.min(1, progress))
  footer.fill:SetWidth(math.max(1, (INNER - 12) * progress))
  footer.fill:SetShown(progress > 0)
end

local function refreshNotice()
  local text, tone = ns.Trade:Line()
  local current = ns.CurrentNotice()
  if not text and current then text, tone = current.text, current.tone end
  if not text then
    notice:Hide()
    return 0
  end
  local style = UI.NOTICE[tone] or UI.NOTICE.info
  notice.bg:SetColor(style.bg)
  UI.Color(notice.text, style.text)
  notice.text:SetText(UI.Iconize(text))
  local height = math.floor((notice.text:GetStringHeight() or 14) + 18)
  notice:SetHeight(height)
  notice:Show()
  return height
end

local function refreshState(button)
  local open = ns.Session:IsOpen() or ns.Demo:Active()
  button.label:SetText(open and L["Open"] or L["Closed"])
  button.bg:SetColor(open and C.openBg or C.surface)
  UI.Tint(button.dot, open and C.openDot or C.faint)
  UI.Color(button.label, open and C.good or C.dim)
end

local function placeEmpty(text, y)
  emptyText:SetText(text)
  emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 8, -y)
  emptyText:Show()
end

local function refreshRows(y)
  local queue = Customers:Visible()
  for i = 1, ROWS do
    local row = rows[i] or buildRow(i)
    local customer = queue[i]
    row.customer = customer
    if customer then showRow(row, customer, y + (i - 1) * ROW_HEIGHT) else row:Hide() end
  end
  local shown = math.min(#queue, ROWS)
  if shown == 0 then
    placeEmpty(ns.Session:IsOpen() and L["Nobody is waiting."] or L["Shop is closed. Click Closed to start."], y + 8)
    return y + 32
  end
  emptyText:Hide()
  y = y + shown * ROW_HEIGHT
  if #queue <= ROWS then return y end
  placeEmpty(string.format(L["+%d more waiting"], #queue - ROWS), y + 4)
  return y + 22
end

function MainWindow:Refresh()
  if not frame or not frame:IsShown() then return end
  refreshState(frame.state)
  refreshStats()
  ns.CastButton:Refresh()
  refreshAd()
  refreshStrip()
  local y = STRIP_TOP + stripHeight + 10
  local noticeHeight = refreshNotice()
  if noticeHeight > 0 then
    notice:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
    y = y + noticeHeight + 6
  end
  y = refreshRows(y) + 12 + FOOTER_HEIGHT + CREDIT_ROW
  ns.Secure.Run("height", function() frame:SetHeight(y) end)
end

function MainWindow:Toggle()
  if not frame then return end
  if InCombatLockdown() then
    ns.Print(L["The window cannot be shown or hidden in combat."])
    return
  end
  ns.db.profile.shown = not frame:IsShown()
  frame:SetShown(ns.db.profile.shown)
  ns.CastButton:ApplyKey()
  self:Refresh()
end

function MainWindow:Frame()
  return frame
end

local function optionsGlyph(button, color)
  if not button.parts then
    button.parts = {}
    local function bar(width, height, x, y, round)
      local texture = round and UI.Dot(button, width) or button:CreateTexture(nil, "ARTWORK")
      if not round then texture:SetSize(width, height) end
      texture:SetPoint("CENTER", x, y)
      button.parts[#button.parts + 1] = { texture = texture, round = round }
    end
    bar(14, 2, 0, 3)
    bar(14, 2, 0, -3)
    bar(6, 6, 3, 3, true)
    bar(6, 6, -3, -3, true)
  end
  for _, part in ipairs(button.parts) do
    if part.round then UI.Tint(part.texture, color) else UI.Paint(part.texture, color) end
  end
end

local function earningsGlyph(button, color)
  if not button.bars then
    button.bars = {}
    for i, height in ipairs({ 6, 12, 9 }) do
      local bar = button:CreateTexture(nil, "ARTWORK")
      bar:SetSize(3, height)
      bar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 8 + (i - 1) * 5, 8)
      button.bars[i] = bar
    end
  end
  for _, bar in ipairs(button.bars) do UI.Paint(bar, color) end
end

local function buildStateButton()
  local button = CreateFrame("Button", nil, frame)
  button:SetSize(78, 28)
  button.bg = UI.Round(button, 14)
  button.dot = UI.Dot(button, 8)
  button.dot:SetPoint("LEFT", 12, 0)
  button.label = UI.Title(button, 14, C.good)
  button.label:SetPoint("LEFT", button.dot, "RIGHT", 7, 0)
  button:SetScript("OnClick", function() ns.Session:SetOpen(not ns.Session:IsOpen()) end)
  UI.Tooltip(button, L["Shop"],
    L["Open: whispers and chat requests are answered and invited. Closed: nothing is sent."])
  return button
end

local function buildHeader()
  local _, close = UI.Header(frame, "PortalShop", function() MainWindow:Toggle() end, { left = PAD + 6 })
  local options = UI.GlyphButton(frame, 28, optionsGlyph)
  options:SetPoint("RIGHT", close, "LEFT", -2, 0)
  options:SetScript("OnClick", function() ns.Options:Toggle() end)
  UI.Tooltip(options, L["Options"])
  local earnings = UI.GlyphButton(frame, 28, earningsGlyph)
  earnings:SetPoint("RIGHT", options, "LEFT", -2, 0)
  earnings:SetScript("OnClick", function() ns.Earnings:Toggle() end)
  UI.Tooltip(earnings, L["Earnings"], L["What you made each day."])
  frame.state = buildStateButton()
  frame.state:SetPoint("RIGHT", earnings, "LEFT", -6, 0)
end

local function buildFooter()
  footer = CreateFrame("Frame", nil, frame)
  footer:SetHeight(FOOTER_HEIGHT)
  footer:SetPoint("BOTTOMLEFT", 0, CREDIT_ROW)
  footer:SetPoint("BOTTOMRIGHT", 0, CREDIT_ROW)
  local credit = UI.Credit(frame, nil, string.format(L["Made by the team behind Streambliss: %s"], UI.WEBSITE))
  credit:SetPoint("BOTTOM", frame, "BOTTOM", 0, 8)
  local track = footer:CreateTexture(nil, "BORDER")
  track:SetPoint("TOPLEFT", PAD + 6, 0)
  track:SetPoint("TOPRIGHT", -PAD - 6, 0)
  track:SetHeight(2)
  UI.Paint(track, C.surface)
  footer.fill = footer:CreateTexture(nil, "ARTWORK")
  footer.fill:SetPoint("TOPLEFT", PAD + 6, 0)
  footer.fill:SetHeight(2)
  UI.Paint(footer.fill, C.accent)
  footer.text = UI.Label(footer, 14, C.dim)
  footer.text:SetPoint("LEFT", PAD + 6, -1)
  footer.advertise = UI.Button(footer, L["Advertise now"], 120, 30, C.advertiseBg, C.advertiseText)
  footer.advertise:SetPoint("RIGHT", -PAD, -1)
  footer.advertise:SetScript("OnClick", function() ns.Ads:Advertise() end)
  UI.Tooltip(footer.advertise, L["Advertise"], L["Posts your ad line once. The game only allows this from a click."])
end

local function buildNotice()
  local box = CreateFrame("Frame", nil, frame)
  box:SetWidth(INNER)
  box.bg = UI.Round(box, 8)
  box.text = UI.Wrapped(UI.Label(box, 15, C.soft), INNER - 24)
  box.text:SetPoint("TOPLEFT", 12, -9)
  box:Hide()
  return box
end

local function savePosition(self)
  local left, top = self:GetLeft(), self:GetTop()
  if left and top then ns.db.profile.position = { left, top } end
end

local function build()
  frame = CreateFrame("Frame", "PortalShopFrame", UIParent)
  frame:SetSize(WIDTH, 300)
  frame:SetFrameStrata("MEDIUM")
  UI.Movable(frame, savePosition, function() return not InCombatLockdown() end)
  local position = ns.db.profile.position
  if position then
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", position[1], position[2])
  else
    frame:SetPoint(unpack(DEFAULT_POINT))
  end
  UI.Window(frame)
  buildHeader()
  statsText = UI.Label(frame, 13, C.dim)
  statsText:SetPoint("TOPLEFT", PAD + 6, -42)
  statsText:SetWidth(INNER - 12)
  ns.CastButton:Build(frame, INNER, HERO_HEIGHT):SetPoint("TOPLEFT", PAD, -HERO_TOP)
  notice = buildNotice()
  emptyText = UI.Label(frame, 15, C.dim)
  emptyText:SetWidth(INNER - 16)
  buildFooter()
  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < TICK then return end
    elapsed = 0
    refreshAd()
    refreshStats()
  end)
  frame:SetScript("OnShow", ns.Changed)
end

function MainWindow:OnEnable()
  build()
  rebuildCells()
  frame:SetShown(ns.db.profile.shown)
  ns.CastButton:ApplyKey()
  self:Refresh()
  self:RegisterMessage(ns.CHANGED, "Refresh")
  self:RegisterMessage(ns.PORTALS_CHANGED, "RebuildPortals")
end
