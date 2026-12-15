local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Customers = ns.Customers

local MainWindow = ns.addon:NewModule("MainWindow", "AceEvent-3.0")
ns.MainWindow = MainWindow

local WIDTH = 336
local PAD = 14
local INNER = WIDTH - PAD * 2
local HERO_TOP = 58
local HERO_HEIGHT = 66
local STRIP_TOP = HERO_TOP + HERO_HEIGHT + 10
local SEG_HEIGHT = 30
local SEG_GAP = 2
local SEG_INSET = 3
local SEGS_PER_LINE = 4
local SEG_ICON = 18
local CARD_GAP = 10
local CARD_HEAD = 32
local CARD_BOTTOM = 4
local ROWS = 8
local ROW_HEIGHT = 34
local ROW_ICON = 18
local BADGE = 14
local NAME_WIDTH = 150
local REGULAR_DOT = 6
local ORDER_RESEND = 10
local STACKS = { water = L["%dx water"], food = L["%dx food"] }
local ITEMS = { water = L["%d water"], food = L["%d food"] }
local PAY_ALPHA = 0.8
local NOTICE_PAD = 14
local EMPTY_HEIGHT = 34
local MORE_HEIGHT = 26
local FOOTER_HEIGHT = 44
local CREDIT_ROW = 30
local HEAD_ICON = 16
local TICK = 0.5
local MINUTE, HOUR = 60, 3600
local DEFAULT_POINT = { "CENTER", UIParent, "CENTER", 320, 60 }

local frame, strip, list, notice, emptyText, footer, header
local rows, cells, conjureCells = {}, {}, {}
local needs, needsKey = {}, ""
local stripHeight = SEG_HEIGHT + SEG_INSET * 2

local function paintCell(cell)
  cell.bg:SetColor(C.raised, cell.selected and 1 or cell.hover and 0.5 or 0)
end

local function newCell(name, body)
  local cell = CreateFrame("Button", name, frame, "SecureActionButtonTemplate")
  cell:SetHeight(SEG_HEIGHT)
  cell:RegisterForClicks("AnyUp", "AnyDown")
  cell.bg = UI.Round(cell, 6)
  cell.icon = UI.Icon(cell, SEG_ICON)
  cell.icon:SetPoint("CENTER")
  cell.count = UI.Title(cell, 14, C.soft)
  cell.count:SetPoint("LEFT", cell.icon, "RIGHT", 6, 0)
  cell:HookScript("OnEnter", function()
    cell.hover = true
    paintCell(cell)
  end)
  cell:HookScript("OnLeave", function()
    cell.hover = false
    paintCell(cell)
  end)
  UI.Tooltip(cell, function(self) return self.title or "" end, body)
  paintCell(cell)
  return cell
end

local function buildCell(index)
  cells[index] = newCell("PortalShopPortal" .. index, L["Opens this portal now, paid or not."])
  return cells[index]
end

local function buildConjureCell(index)
  conjureCells[index] = newCell("PortalShopConjure" .. index,
    L["Click conjures it. New stacks go right into an open trade."])
  return conjureCells[index]
end

local function layoutCell(cell, index, count)
  local line = math.floor((index - 1) / SEGS_PER_LINE)
  local column = (index - 1) % SEGS_PER_LINE
  local inLine = math.min(SEGS_PER_LINE, count - line * SEGS_PER_LINE)
  local width = math.floor((INNER - SEG_INSET * 2 - SEG_GAP * (inLine - 1)) / inLine)
  cell:SetWidth(width)
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + SEG_INSET + column * (width + SEG_GAP),
    -(STRIP_TOP + SEG_INSET + line * (SEG_HEIGHT + SEG_GAP)))
end

local function conjureCellsFor(shown)
  for i, need in ipairs(needs) do
    local cell = conjureCells[i] or buildConjureCell(i)
    cell.icon:SetTexture(ns.Stock.Icon(need.entry) or UI.UNKNOWN_ICON)
    cell:SetAttribute("type", "spell")
    cell:SetAttribute("spell", need.entry.spell)
    cell:Show()
    shown[#shown + 1] = cell
  end
  for i = #needs + 1, #conjureCells do conjureCells[i]:Hide() end
  needsKey = ns.Conjure.Key(needs)
end

local function rebuildCells()
  local offered = ns.Portals:Offered()
  local shown = {}
  for i, portal in ipairs(offered) do
    local cell = cells[i] or buildCell(i)
    cell.key = portal.key
    cell.title = portal.spellName
    cell.icon:SetTexture(ns.SpellIcon(portal.spell) or UI.UNKNOWN_ICON)
    cell:SetAttribute("type", "spell")
    cell:SetAttribute("spell", portal.spellName)
    cell:Show()
    shown[#shown + 1] = cell
  end
  for i = #offered + 1, #cells do cells[i]:Hide() end
  conjureCellsFor(shown)
  local count = #shown
  for i, cell in ipairs(shown) do layoutCell(cell, i, count) end
  local lines = math.max(1, math.ceil(count / SEGS_PER_LINE))
  stripHeight = lines * SEG_HEIGHT + (lines - 1) * SEG_GAP + SEG_INSET * 2
  strip:SetHeight(stripHeight)
end

local function showCount(cell, count, color)
  cell.count:SetText(count > 0 and count or "")
  UI.Color(cell.count, color)
  cell.icon:ClearAllPoints()
  local shift = count > 0 and -((cell.count:GetStringWidth() or 8) + 6) / 2 or 0
  cell.icon:SetPoint("CENTER", shift, 0)
end

local function refreshConjure()
  needs = ns.Conjure.Needs()
  if ns.Conjure.Key(needs) ~= needsKey then ns.Secure.Run("portals", rebuildCells) end
  for i, cell in ipairs(conjureCells) do
    local need = needs[i]
    if need and cell:IsShown() then
      local name = ns.Stock.Name(need.entry)
      cell.title = string.format(L["%s for %s"], name, table.concat(need.names, ", "))
      showCount(cell, math.ceil(need.missing / ns.Conjured.STACK), C.gold)
    end
  end
end

local function refreshStrip()
  local waiting, paid = Customers:Waiting()
  local due = Customers:Next()
  for _, cell in ipairs(cells) do
    if cell:IsShown() then
      showCount(cell, waiting[cell.key] or 0, paid[cell.key] and C.gold or C.soft)
      cell.selected = due ~= nil and due.key == cell.key
      paintCell(cell)
    end
  end
end

function MainWindow:RebuildPortals()
  if not frame then return end
  ns.Secure.Run("portals", function()
    rebuildCells()
    self:Refresh()
  end)
end

local function place(customer)
  return customer.zone or L["another zone"]
end

local STATUS = {
  lead = function(customer)
    if customer.offerWaits then return L["Offer waits"], C.dim end
    if customer.pickup and customer.offered then
      return string.format(L["Offer sent, in %s"], place(customer)), C.dim
    end
    if customer.pickup then return string.format(L["Asked in %s"], place(customer)), C.dim end
    if customer.offered then return L["Offer sent"], C.dim end
    return L["Asked in chat"], C.dim
  end,
  queued = function(customer)
    if Customers:Held(customer) and ns.Pickup:OnTrip() then return L["Invite after the pickup"], C.soft end
    if Customers:Held(customer) then return L["Invite after the portal"], C.soft end
    return L["Waiting for a slot"], C.soft
  end,
  invited = function(customer)
    if customer.pickup then return string.format(L["Invited, in %s"], place(customer)), C.accent end
    return L["Invited"], C.accent
  end,
  payfirst = function() return L["Reported, pays first"], C.bad end,
  busy = function() return L["In another group"], C.dim end,
  left = function(customer)
    if customer.paid == 0 then return L["Left the group"], C.dim end
    return L["Paid, left the group"], C.gold
  end,
  unpaid = function() return L["Left without paying"], C.bad end,
  ported = function() return L["Portal open"], C.accent end,
  paid = function(customer)
    if ns.TipsOnly() then
      if not customer.dest then return L["Needs a city"], C.gold end
      if customer.paid > 0 then return string.format(L["Tipped %s"], UI.Coins(customer.paid)), C.text end
      return L["Ready"], C.text
    end
    if not customer.dest then return L["Paid, needs a city"], C.gold end
    local tip = Customers:Tip(customer)
    if tip > 0 then return string.format(L["Paid +%s tip"], UI.Coins(tip)), C.text end
    return L["Paid"], C.text
  end,
  joined = function(customer)
    if customer.pickup and customer.unit and ns.IsGone(customer.unit) then
      if customer.restAsked then return L["Asked to go into the inn"], C.gold end
      return string.format(L["In %s"], place(customer)), C.accent
    end
    if Customers:Owed(customer) <= 0 then return L["Joined"], C.soft end
    local owed = UI.Coins(Customers:Owed(customer))
    if customer.paid > 0 then return string.format(L["%s short"], owed), C.bad end
    return string.format(L["Owes %s"], owed), C.soft
  end,
}

local function statusOf(customer)
  if customer.unclear and not customer.dest then return L["City unclear"], C.gold end
  return STATUS[customer.status](customer)
end

local function classColor(customer)
  local colors = RAID_CLASS_COLORS
  local color = colors and customer.class and colors[customer.class]
  if not color then return nil end
  return { color.r, color.g, color.b }
end

local function paidShare(customer)
  if ns.Flow.Is(customer.status, "settled") then return 1 end
  local paid, owed = customer.paid or 0, Customers:Owed(customer)
  if owed <= 0 then return 1 end
  if paid <= 0 then return 0 end
  return paid / (paid + owed)
end

local function removeClicked(row)
  local customer = row.customer or row.order
  if not customer then return end
  if IsShiftKeyDown() then
    ns.Group:Block(customer.name)
  elseif row.order then
    ns.Supplies:Remove(row.order)
  else
    Customers:Remove(customer)
  end
end

local function rowClicked(row)
  if row.customer then
    ns.Group:Engage(row.customer)
  elseif row.order then
    ns.Messages:Reply(row.order, row.order.source == "channel" and "supplyOffer" or "supplyQuote", ORDER_RESEND)
  end
end

local function orderText(order)
  local parts = {}
  for _, kind in ipairs(ns.Conjured.KINDS) do
    local entry = order[kind] and ns.Conjure.Promise(order, kind)
    if entry then
      parts[#parts + 1] = string.format(L["%dx %s"], order[kind], ns.Stock.Short(entry))
    elseif order[kind] then
      parts[#parts + 1] = string.format(STACKS[kind], order[kind])
    end
  end
  return table.concat(parts, ", ")
end

local function orderIcon(order)
  for _, kind in ipairs(ns.Conjured.KINDS) do
    if order[kind] then
      local entry = ns.Conjure.Promise(order, kind) or ns.Stock.Wanted(kind, ns.Conjure.LevelOf(order, kind))
      return entry and ns.Stock.Icon(entry)
    end
  end
  return nil
end

local function portalsText(count)
  return count == 1 and L["1 portal"] or string.format(L["%d portals"], count)
end

local function timesText(count)
  return count == 1 and L["once"] or string.format(L["%d times"], count)
end

local function historyText(key)
  local entry = ns.Regulars:Get(key)
  local lines = {}
  if entry and entry.visits > 0 then
    local head = string.format(L["Bought %s before, last on %s"], portalsText(entry.visits),
      UI.EarningsKit.ShortDate(entry.last))
    if ns.Regulars.IsRegular(entry.visits + 1) then head = UI.Colored(L["Regular"], C.accent) .. "  " .. head end
    lines[#lines + 1] = head
    local paid = ns.Money.Text(entry.paid)
    lines[#lines + 1] = entry.tips > 0 and string.format(L["Paid %s in all, %s of it tips"], paid,
      ns.Money.Text(entry.tips)) or string.format(L["Paid %s in all"], paid)
  end
  if entry and (entry.left or 0) > 0 then
    lines[#lines + 1] = UI.Colored(string.format(L["Left before paying %s"], timesText(entry.left)), C.gold)
  end
  if #lines == 0 then return UI.Colored(L["New customer"], C.dim) end
  return table.concat(lines, "\n")
end

local function customerHint(row)
  local hint = L["Click whispers the price and invites, if they are not in your group yet."]
  if not row.customer then return hint end
  hint = historyText(row.customer.key) .. "\n\n" .. hint
  local reports = UI.ReportLines(row.customer.key)
  if not reports then return hint end
  return hint .. "\n\n" .. UI.Colored(L["Reported by other mages:"], C.bad) .. "\n" .. reports
end

local function buildRow(index)
  local row = CreateFrame("Button", nil, list)
  row:SetSize(INNER, ROW_HEIGHT)
  row:RegisterForClicks("LeftButtonUp")
  local rule = row:CreateTexture(nil, "BORDER")
  rule:SetPoint("TOPLEFT")
  rule:SetPoint("TOPRIGHT")
  rule:SetHeight(1)
  UI.Paint(rule, C.line)
  local over = row:CreateTexture(nil, "HIGHLIGHT")
  over:SetAllPoints()
  UI.Paint(over, C.white, 0.03)
  row.dest = CreateFrame("Button", nil, row)
  row.dest:SetSize(ROW_ICON + 6, ROW_ICON + 6)
  row.dest:SetPoint("LEFT", 9, 0)
  row.dest.icon = UI.Icon(row.dest, ROW_ICON)
  row.dest.icon:SetPoint("CENTER")
  row.dest:SetScript("OnClick", function() if row.customer then Customers:CycleDest(row.customer) end end)
  UI.Tooltip(row.dest, L["City"], L["Click to change the city for this customer."])
  row.name = UI.Title(row, 14, C.text)
  row.name:SetPoint("LEFT", row.dest, "RIGHT", 7, 0)
  row.name:SetWidth(NAME_WIDTH)
  row.status = UI.Title(row, 13, C.soft, "RIGHT")
  row.status:SetPoint("RIGHT", -32, 0)
  row.status:SetWidth(120)
  row.remove = UI.Close(row, function() removeClicked(row) end, 22, 16)
  row.remove:SetPoint("RIGHT", -6, 0)
  UI.Tooltip(row.remove, L["Remove"], L["Click removes this customer from the list. Shift-click blocks them for good."])
  row.pay = row:CreateTexture(nil, "ARTWORK")
  row.pay:SetPoint("BOTTOMLEFT", 0, 0)
  row.pay:SetHeight(2)
  row.badge = UI.Icon(row, BADGE)
  row.regular = UI.Dot(row, REGULAR_DOT, "ARTWORK", C.accent)
  row:SetScript("OnClick", function() rowClicked(row) end)
  UI.Tooltip(row, L["Customer"], customerHint)
  rows[index] = row
  return row
end

local function showPay(row, customer, color)
  local share = math.max(0, math.min(1, paidShare(customer)))
  row.pay:SetShown(share > 0)
  if share <= 0 then return end
  row.pay:SetWidth(math.max(1, INNER * share))
  UI.Paint(row.pay, color or C.gold, PAY_ALPHA)
end

local function showRow(row, customer, y)
  local portal = ns.Portals:Get(customer.dest)
  local text, color = statusOf(customer)
  local class = classColor(customer)
  row.dest.icon:SetTexture(portal and ns.SpellIcon(portal.spell) or UI.UNKNOWN_ICON)
  local flag = ns.Reports.Count(customer.key) > 0 and UI.Colored("! ", C.bad) or ""
  row.name:SetText(flag .. customer.name)
  UI.Color(row.name, class or C.text)
  row.name:SetAlpha(customer.status == "lead" and 0.7 or 1)
  row.status:SetText(text)
  UI.Color(row.status, color)
  showPay(row, customer, class)
  local nameEnd = math.min(row.name:GetStringWidth() or 0, NAME_WIDTH)
  local regular = ns.Regulars.IsRegular(ns.Regulars:Visits(customer.key) + 1)
  row.regular:SetShown(regular)
  if regular then
    row.regular:ClearAllPoints()
    row.regular:SetPoint("LEFT", row.name, "LEFT", nameEnd + 6, 0)
    nameEnd = nameEnd + REGULAR_DOT + 6
  end
  local order = ns.Supplies:Find(customer.key)
  row.badge:SetShown(order ~= nil)
  if order then
    row.badge:SetTexture(orderIcon(order) or UI.UNKNOWN_ICON)
    row.badge:ClearAllPoints()
    row.badge:SetPoint("LEFT", row.name, "LEFT", nameEnd + 5, 0)
  end
  row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
  row:Show()
end

local function showOrder(row, order, y)
  row.dest.icon:SetTexture(orderIcon(order) or UI.UNKNOWN_ICON)
  row.name:SetText(order.name)
  UI.Color(row.name, classColor(order) or C.text)
  row.name:SetAlpha(order.source == "channel" and not order.offered and 0.7 or 1)
  row.status:SetText(orderText(order))
  UI.Color(row.status, C.soft)
  row.pay:Hide()
  row.badge:Hide()
  row.regular:Hide()
  row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
  row:Show()
end

local function runesText()
  if not ns.Portals:Any() or ns.db.profile.runesFree then return nil end
  local runes = ns.RuneCount()
  if runes <= 0 and ns.Portals:RunesFree() then return nil end
  local color = runes < ns.db.profile.runeWarn and C.bad or C.dim
  return UI.Colored(string.format(L["%d runes"], runes), color)
end

local function stockText(parts)
  if not ns.Supplies:On() then return end
  for _, kind in ipairs(ns.Conjured.KINDS) do
    local _, count = ns.Stock.Top(kind)
    parts[#parts + 1] = UI.Colored(string.format(ITEMS[kind], count), count > 0 and C.dim or C.bad)
  end
end

local function refreshCaption(waiting)
  local parts = { string.format(L["%d waiting"], waiting) }
  local runes = runesText()
  if runes then parts[#parts + 1] = runes end
  stockText(parts)
  list.caption:SetText(table.concat(parts, UI.Colored(", ", C.dim)))
end

local function refreshNotice(y)
  local text, tone = ns.Trade:Line()
  local current = ns.CurrentNotice()
  notice.action = nil
  if not text and current then text, tone, notice.action = current.text, current.tone, current.action end
  notice:EnableMouse(notice.action ~= nil)
  if not text then
    notice:Hide()
    return y
  end
  local style = UI.NOTICE[tone] or UI.NOTICE.info
  UI.Paint(notice.bg, style.bg)
  UI.Paint(notice.bar, style.text)
  UI.Color(notice.text, style.text)
  notice.text:SetText(UI.Iconize(text))
  local height = math.floor((notice.text:GetStringHeight() or 14) + NOTICE_PAD)
  notice:SetHeight(height)
  notice:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
  notice:Show()
  return y + height
end

local function placeEmpty(text, y)
  emptyText:SetText(text)
  emptyText:ClearAllPoints()
  emptyText:SetPoint("TOPLEFT", list, "TOPLEFT", 14, -(y + 10))
  emptyText:Show()
end

local function refreshRows(y)
  local queue, orders = Customers:Visible(), ns.Supplies:Visible()
  local total = #queue + #orders
  for i = 1, ROWS do
    local row = rows[i] or buildRow(i)
    local customer, order = queue[i], orders[i - #queue]
    row.customer, row.order = customer, not customer and order or nil
    if customer then
      showRow(row, customer, y + (i - 1) * ROW_HEIGHT)
    elseif row.order then
      showOrder(row, row.order, y + (i - 1) * ROW_HEIGHT)
    else
      row:Hide()
    end
  end
  refreshCaption(#queue)
  local shown = math.min(total, ROWS)
  if shown == 0 then
    placeEmpty(ns.Session:IsOpen() and L["Nobody is waiting."] or L["Shop is closed. Turn it on to start."], y)
    return y + EMPTY_HEIGHT
  end
  emptyText:Hide()
  y = y + shown * ROW_HEIGHT
  if total <= ROWS then return y end
  placeEmpty(string.format(L["+%d more waiting"], total - ROWS), y - 4)
  return y + MORE_HEIGHT
end

local function openText()
  local seconds = ns.Session:OpenFor()
  if not seconds then return L["Open"] end
  if seconds < HOUR then return string.format(L["Open for %d min"], math.floor(seconds / MINUTE)) end
  return string.format(L["Open for %d h %d min"], math.floor(seconds / HOUR), math.floor(seconds % HOUR / MINUTE))
end

local function tripText()
  local trip = ns.Pickup:Trip()
  local minutes = math.floor((GetTime() - (trip.since or GetTime())) / MINUTE)
  if trip.to then return string.format(L["Picking up %s, %d min"], ns.Templates.FirstName(trip.to), minutes) end
  return string.format(L["On a pickup, %d min"], minutes)
end

local function refreshHeader()
  local open = ns.Session:IsOpen() or ns.Demo:Active()
  local away = open and ns.Pickup:OnTrip() and not ns.Demo:Active()
  header.toggle.Set(open)
  UI.Tint(header.dot, away and C.gold or open and C.good or C.faint)
  header.state:SetText(away and tripText() or open and openText() or L["Closed"])
end

local function adState()
  local demo = ns.Demo:Figures()
  local wait = demo and demo.adIn or ns.Ads:ReadyIn()
  local open = ns.Session:IsOpen()
  if wait > 0 then
    return string.format(L["Ad in %ds"], wait), string.format(L["Next ad in %ds"], wait), C.dim
  end
  if open and ns.Portals:Paused() then return L["Ads paused"], L["Ads wait until the portal closes"], C.dim end
  if open and ns.Pickup:OnTrip() then return L["Ads paused"], L["Ads wait until you are back"], C.dim end
  if ns.Ads:AutoArmed() then return L["Ad on next key"], L["Ad goes out on your next key press"], C.accent end
  if ns.db.profile.autoAd and not open then
    return L["Ads wait"], L["Ads start when the shop is open"], C.dim
  end
  return L["Ready to post"], L["Ready to advertise"], C.soft
end

local function refreshFooter()
  local demo = ns.Demo:Figures()
  local day = demo or ns.Database.Today()
  footer.today:SetText(UI.Coins(ns.Money.FloorSilver(day.gold)) .. " " .. UI.Colored(L["today"], C.dim))
  local short, long, color = adState()
  footer.ad:SetText(short)
  footer.ad.long = long
  UI.Color(footer.ad, color)
  footer.post:SetShown(ns.db.profile.autoAd ~= true)
  footer.ad:ClearAllPoints()
  if footer.post:IsShown() then
    footer.ad:SetPoint("RIGHT", footer.post, "LEFT", -8, 0)
  else
    footer.ad:SetPoint("RIGHT", -PAD - 2, 0)
  end
end

function MainWindow:Refresh()
  if not frame or not frame:IsShown() then return end
  refreshHeader()
  ns.CastButton:Refresh()
  refreshFooter()
  refreshConjure()
  refreshStrip()
  local top = STRIP_TOP + stripHeight + CARD_GAP
  local y = refreshRows(refreshNotice(CARD_HEAD)) + CARD_BOTTOM
  ns.Secure.Run("height", function()
    list:SetHeight(y)
    frame:SetHeight(top + y + FOOTER_HEIGHT + CREDIT_ROW)
  end)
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

local function buildHeader()
  header = {}
  local title = UI.Title(frame, 19, C.text)
  title:SetPoint("TOPLEFT", PAD + 2, -14)
  title:SetText("PortalShop")
  header.dot = UI.Dot(frame, 6)
  header.dot:SetPoint("TOPLEFT", PAD + 3, -42)
  header.state = UI.Label(frame, 12, C.dim)
  header.state:SetPoint("LEFT", header.dot, "RIGHT", 6, 0)
  local close = UI.Close(frame, function() MainWindow:Toggle() end)
  close:SetPoint("TOPRIGHT", -8, -10)
  local options = UI.IconButton(frame, 28, "options", HEAD_ICON)
  options:SetPoint("RIGHT", close, "LEFT", -2, 0)
  options:SetScript("OnClick", function() ns.Options:Toggle() end)
  UI.Tooltip(options, L["Options"])
  local earnings = UI.IconButton(frame, 28, "earnings", HEAD_ICON)
  earnings:SetPoint("RIGHT", options, "LEFT", -2, 0)
  earnings:SetScript("OnClick", function() ns.Earnings:Toggle() end)
  UI.Tooltip(earnings, L["Earnings"], L["What you made each day."])
  header.toggle = UI.Toggle(frame, function() ns.Session:SetOpen(not ns.Session:IsOpen()) end)
  header.toggle:SetPoint("RIGHT", earnings, "LEFT", -8, 0)
  UI.Tooltip(header.toggle, L["Shop"],
    L["Open: whispers and chat requests are answered and invited. Closed: nothing is sent."])
end

local function buildStrip()
  strip = CreateFrame("Frame", nil, frame)
  strip:SetSize(INNER, stripHeight)
  strip:SetPoint("TOPLEFT", PAD, -STRIP_TOP)
  UI.Card(strip, 8, C.field, C.line)
end

local function buildList()
  list = CreateFrame("Frame", nil, frame)
  list:SetSize(INNER, CARD_HEAD)
  list:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -CARD_GAP)
  UI.Card(list, 8)
  local title = UI.Title(list, 14, C.text)
  title:SetPoint("TOPLEFT", 14, -10)
  title:SetText(L["Customers"])
  list.caption = UI.Label(list, 12, C.dim)
  list.caption:SetPoint("LEFT", title, "RIGHT", 8, 0)
  notice = CreateFrame("Frame", nil, list)
  notice:SetWidth(INNER)
  notice.bg = notice:CreateTexture(nil, "BACKGROUND")
  notice.bg:SetAllPoints()
  notice.bar = notice:CreateTexture(nil, "BORDER")
  notice.bar:SetPoint("TOPLEFT")
  notice.bar:SetPoint("BOTTOMLEFT")
  notice.bar:SetWidth(2)
  notice.text = UI.Wrapped(UI.Title(notice, 13, C.soft), INNER - 28)
  notice.text:SetPoint("TOPLEFT", 14, -7)
  notice:SetScript("OnMouseUp", function()
    local action = notice.action
    if not action then return end
    ns.Notify(nil)
    action()
  end)
  notice:Hide()
  emptyText = UI.Label(list, 13, C.dim)
  emptyText:SetWidth(INNER - 28)
end

local function buildFooter()
  footer = CreateFrame("Frame", nil, frame)
  footer:SetHeight(FOOTER_HEIGHT)
  footer:SetPoint("BOTTOMLEFT", 0, CREDIT_ROW)
  footer:SetPoint("BOTTOMRIGHT", 0, CREDIT_ROW)
  local credit = UI.Credit(frame, nil, string.format(L["Made by the team behind Streambliss: %s"], UI.WEBSITE))
  credit:SetPoint("BOTTOM", frame, "BOTTOM", 0, 8)
  footer.today = UI.Title(footer, 13, C.text)
  footer.today:SetPoint("LEFT", PAD + 2, 0)
  local today = CreateFrame("Frame", nil, footer)
  today:SetAllPoints(footer.today)
  UI.Tooltip(today, L["Today"], function()
    local demo = ns.Demo:Figures()
    local day = demo or ns.Database.Today()
    local rate = demo and demo.rate or ns.Session:PerHour()
    local lines = { string.format(L["Portals %s"], day.count) }
    if rate then lines[#lines + 1] = string.format(L["Hour %s"], UI.Coins(ns.Money.FloorSilver(rate))) end
    return table.concat(lines, "\n")
  end)
  footer.post = CreateFrame("Button", nil, footer)
  footer.post:SetSize(62, 24)
  footer.post:SetPoint("RIGHT", -PAD + 4, 0)
  local label = UI.Title(footer.post, 13, C.accent, "RIGHT")
  label:SetPoint("RIGHT")
  label:SetText(L["Post now"])
  footer.post:HookScript("OnEnter", function() UI.Color(label, C.text) end)
  footer.post:HookScript("OnLeave", function() UI.Color(label, C.accent) end)
  footer.post:SetScript("OnClick", function() ns.Ads:Advertise() end)
  UI.Tooltip(footer.post, L["Advertise"], L["Posts your ad line once. The game only allows this from a click."])
  footer.ad = UI.Label(footer, 13, C.dim, nil, "RIGHT")
  local ad = CreateFrame("Frame", nil, footer)
  ad:SetAllPoints(footer.ad)
  UI.Tooltip(ad, L["Ads"], function() return footer.ad.long end)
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
  ns.CastButton:Build(frame, INNER, HERO_HEIGHT):SetPoint("TOPLEFT", PAD, -HERO_TOP)
  buildStrip()
  buildList()
  buildFooter()
  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < TICK then return end
    elapsed = 0
    refreshHeader()
    refreshFooter()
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
