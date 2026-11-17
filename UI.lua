local _, ns = ...

local Shop = ns.Shop

local WIDTH = 360
local PAD = 8
local INNER = WIDTH - PAD * 2
local ROWS = 8
local ROW_HEIGHT = 30
local HERO_TOP = 60
local HERO_HEIGHT = 76
local CELL_HEIGHT = 36
local CELL_GAP = 6
local CELLS_PER_ROW = 3
local FOOTER_HEIGHT = 42
local TITLE_FONT = "Fonts\\FRIZQT__.TTF"
local BODY_FONT = "Fonts\\ARIALN.TTF"
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:11:11:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:11:11:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:11:11:2:0|t"

local C = {
  ground = { 0, 0, 0 },
  edge = { 0.14, 0.14, 0.14 },
  surface = { 0.082, 0.082, 0.082 },
  raised = { 0.12, 0.12, 0.12 },
  sunk = { 0.051, 0.051, 0.051 },
  footer = { 0.02, 0.02, 0.02 },
  text = { 0.93, 0.93, 0.93 },
  soft = { 0.79, 0.79, 0.79 },
  dim = { 0.55, 0.55, 0.55 },
  faint = { 0.43, 0.43, 0.43 },
  accent = { 0.55, 0.77, 1 },
  gold = { 0.95, 0.77, 0.26 },
  bad = { 1, 0.54, 0.48 },
  good = { 0.43, 0.9, 0.6 },
}

local NOTICE = {
  bad = { bg = { 0.118, 0.043, 0.051 }, text = { 1, 0.71, 0.66 } },
  good = { bg = { 0.043, 0.133, 0.078 }, text = C.good },
  warn = { bg = { 0.13, 0.1, 0.03 }, text = C.gold },
  accent = { bg = { 0.04, 0.09, 0.16 }, text = C.accent },
}

local TINTS = {
  orgrimmar = { 1, 0.47, 0.16 },
  undercity = { 0.6, 0.86, 0.3 },
  thunderbluff = { 0.3, 0.8, 0.95 },
  silvermoon = { 1, 0.35, 0.45 },
  stonard = { 0.85, 0.6, 0.3 },
  stormwind = { 0.35, 0.6, 1 },
  ironforge = { 1, 0.6, 0.25 },
  darnassus = { 0.75, 0.5, 1 },
  exodar = { 0.5, 0.7, 1 },
  theramore = { 0.4, 0.75, 0.9 },
}

local UI = { C = C, TITLE_FONT = TITLE_FONT, BODY_FONT = BODY_FONT }
ns.UI = UI

function UI.Paint(texture, color, alpha)
  texture:SetColorTexture(color[1], color[2], color[3], alpha or 1)
end

function UI.Color(text, color)
  text:SetTextColor(color[1], color[2], color[3])
end

function UI.Hex(color)
  local function byte(value) return math.floor(value * 255 + 0.5) end
  return string.format("|cff%02x%02x%02x", byte(color[1]), byte(color[2]), byte(color[3]))
end

function UI.Label(parent, size, color, face, justify)
  local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetFont(face or BODY_FONT, size or 13, "")
  text:SetJustifyH(justify or "LEFT")
  text:SetWordWrap(false)
  UI.Color(text, color or C.text)
  return text
end

function UI.Title(parent, size, color)
  return UI.Label(parent, size, color or C.accent, TITLE_FONT)
end

function UI.Coins(copper)
  copper = math.max(0, math.floor(copper or 0))
  local gold = math.floor(copper / 10000)
  local silver = math.floor(copper % 10000 / 100)
  local rest = copper % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. GOLD_ICON end
  if silver > 0 then parts[#parts + 1] = silver .. SILVER_ICON end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. COPPER_ICON end
  return table.concat(parts, " ")
end

local COIN_ICONS = { g = GOLD_ICON, s = SILVER_ICON, c = COPPER_ICON }

function UI.Iconize(text)
  return (string.gsub(text, "(%d+)([gsc])%f[^%a]", function(amount, unit) return amount .. COIN_ICONS[unit] end))
end

function UI.Hover(widget, texture, base, over, baseAlpha, overAlpha)
  UI.Paint(texture, base, baseAlpha)
  widget:HookScript("OnEnter", function() UI.Paint(texture, over, overAlpha) end)
  widget:HookScript("OnLeave", function() UI.Paint(texture, base, baseAlpha) end)
end

function UI.Tooltip(widget, title, body)
  widget:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    if body then GameTooltip:AddLine(body, 0.79, 0.79, 0.79, true) end
    GameTooltip:Show()
  end)
  widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

function UI.Button(parent, text, width, height, fill, color)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  local base = fill or C.surface
  UI.Hover(button, button.bg, base, { base[1] + 0.05, base[2] + 0.05, base[3] + 0.05 })
  button.label = UI.Label(button, 14, color or C.text, nil, "CENTER")
  button.label:SetPoint("CENTER")
  button.label:SetText(text)
  return button
end

function UI.Close(parent, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(28, 26)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  UI.Hover(button, button.bg, C.raised, C.raised, 0, 1)
  button.glyph = UI.Label(button, 18, C.faint, nil, "CENTER")
  button.glyph:SetPoint("CENTER", 0, 1)
  button.glyph:SetText("×")
  button:HookScript("OnEnter", function() UI.Color(button.glyph, C.text) end)
  button:HookScript("OnLeave", function() UI.Color(button.glyph, C.faint) end)
  button:SetScript("OnClick", onClick)
  return button
end

function UI.Window(frame)
  local edge = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
  edge:SetPoint("TOPLEFT", -1, 1)
  edge:SetPoint("BOTTOMRIGHT", 1, -1)
  UI.Paint(edge, C.edge)
  local ground = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
  ground:SetAllPoints()
  UI.Paint(ground, C.ground, 0.97)
end

function ns.FlatButton(parent, text, width, height)
  return UI.Button(parent, text, width, height)
end

local function lighten(color, amount)
  return {
    color[1] + (1 - color[1]) * amount,
    color[2] + (1 - color[2]) * amount,
    color[3] + (1 - color[3]) * amount,
  }
end

local function shade(color, amount)
  return { color[1] * amount, color[2] * amount, color[3] * amount }
end

local function firstName(name)
  return string.match(name or "", "^(%S+)") or name or ""
end

local frame, castButton, statsText, emptyText, adText, adFill
local notice
local rows, portalButtons = {}, {}
local hereCell
local stripHeight = CELL_HEIGHT
local appliedSpell
local secureDirty = false

local function applyCast()
  local portal = Shop.Next()
  local wanted = portal and not Shop.demo and portal.spellName or nil
  if wanted == appliedSpell then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  castButton:SetAttribute("type", wanted and "spell" or nil)
  castButton:SetAttribute("spell", wanted)
  appliedSpell = wanted
end

function ns.ApplyKey()
  if not frame then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  ClearOverrideBindings(frame)
  local key = ns.db.castKey
  if key ~= "" and frame:IsShown() then
    SetOverrideBindingClick(frame, true, key, "PortalShopCastButton", "LeftButton")
  end
end

local function buildCell(parent, name, secure)
  local cell = CreateFrame("Button", name, parent, secure and "SecureActionButtonTemplate" or nil)
  cell:SetHeight(CELL_HEIGHT)
  cell.bg = cell:CreateTexture(nil, "BACKGROUND")
  cell.bg:SetAllPoints()
  cell.icon = cell:CreateTexture(nil, "ARTWORK")
  cell.icon:SetSize(26, 26)
  cell.icon:SetPoint("LEFT", 5, 0)
  cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  cell.name = UI.Label(cell, 14, C.soft)
  cell.name:SetPoint("LEFT", cell.icon, "RIGHT", 7, 0)
  cell.count = UI.Label(cell, 14, C.dim, nil, "RIGHT")
  cell.count:SetPoint("RIGHT", -8, 0)
  return cell
end

local function placeCell(cell, index, perRow)
  local width = math.floor((INNER - CELL_GAP * (perRow - 1)) / perRow)
  local column = (index - 1) % perRow
  local line = math.floor((index - 1) / perRow)
  cell:SetWidth(width)
  cell.name:SetWidth(width - 26 - 5 - 7 - 30)
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + column * (width + CELL_GAP),
    -(HERO_TOP + HERO_HEIGHT + 8 + line * (CELL_HEIGHT + CELL_GAP)))
end

local function herePortal()
  if not Shop.here then return nil end
  for _, portal in ipairs(ns.PORTALS) do
    if portal.key == Shop.here then return portal end
  end
  return nil
end

function ns.RebuildPortalButtons()
  if not frame then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  local here = herePortal()
  local cells = #Shop.offered + (here and 1 or 0)
  local perRow = math.max(1, math.min(CELLS_PER_ROW, cells))
  for i, portal in ipairs(Shop.offered) do
    local button = portalButtons[i]
    if not button then
      button = buildCell(frame, "PortalShopPortal" .. i, true)
      button:RegisterForClicks("AnyUp", "AnyDown")
      button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.title or "", 1, 1, 1)
        GameTooltip:AddLine("Opens this portal now, paid or not.", 0.79, 0.79, 0.79, true)
        GameTooltip:Show()
      end)
      button:SetScript("OnLeave", function() GameTooltip:Hide() end)
      UI.Hover(button, button.bg, C.surface, C.raised)
      portalButtons[i] = button
    end
    button.key = portal.key
    button.title = portal.spellName
    button.icon:SetTexture(ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
    button.name:SetText(portal.name)
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", portal.spellName)
    placeCell(button, i, perRow)
    button:Show()
  end
  for i = #Shop.offered + 1, #portalButtons do portalButtons[i]:Hide() end

  if here then
    hereCell.icon:SetTexture(ns.SpellIcon(here.spell) or UNKNOWN_ICON)
    placeCell(hereCell, cells, perRow)
    hereCell:Show()
  else
    hereCell:Hide()
  end
  local lines = math.max(1, math.ceil(cells / CELLS_PER_ROW))
  stripHeight = lines * CELL_HEIGHT + (lines - 1) * CELL_GAP
end

local STATUS = {
  lead = function(customer)
    if customer.offered then return "Offer sent", C.dim end
    return "Asked in chat", C.dim
  end,
  queued = function() return "Waiting for a slot", C.soft end,
  invited = function() return "Invited", C.accent end,
  busy = function() return "In another group", C.dim end,
  left = function() return "Paid, left the group", C.gold end,
  ported = function() return "Portal open", C.accent end,
  paid = function(customer)
    if not customer.dest then return "Paid, needs a city", C.gold end
    local tip = customer.paid - ns.db.price
    if tip > 0 then return "Paid +" .. UI.Coins(tip) .. " tip", C.gold end
    return "Paid", C.gold
  end,
  joined = function(customer)
    local owed = ns.db.price - customer.paid
    if customer.paid > 0 then return UI.Coins(owed) .. " short", C.bad end
    return "In group, owes " .. UI.Coins(owed), C.soft
  end,
}

local function removeButton(row)
  local button = CreateFrame("Button", nil, row)
  button:SetSize(24, 24)
  button:SetPoint("RIGHT", -3, 0)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  UI.Hover(button, button.bg, C.raised, C.raised, 0, 1)
  button.glyph = UI.Label(button, 16, C.faint, nil, "CENTER")
  button.glyph:SetPoint("CENTER", 0, 1)
  button.glyph:SetText("×")
  button:HookScript("OnEnter", function() UI.Color(button.glyph, C.text) end)
  button:HookScript("OnLeave", function() UI.Color(button.glyph, C.faint) end)
  button:SetScript("OnClick", function()
    local customer = row.customer
    if not customer then return end
    if IsShiftKeyDown() then Shop.Block(customer.name) else Shop.Remove(customer) end
  end)
  UI.Tooltip(button, "Remove", "Click removes this customer from the list. Shift-click blocks them for good.")
  return button
end

local function buildRow(index)
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(INNER, ROW_HEIGHT)
  row:RegisterForClicks("LeftButtonUp")
  row.bg = row:CreateTexture(nil, "BACKGROUND")
  row.bg:SetAllPoints()
  UI.Hover(row, row.bg, C.surface, C.surface, 0, 1)
  row.dest = CreateFrame("Button", nil, row)
  row.dest:SetSize(22, 22)
  row.dest:SetPoint("LEFT", 4, 0)
  row.dest.icon = row.dest:CreateTexture(nil, "ARTWORK")
  row.dest.icon:SetSize(18, 18)
  row.dest.icon:SetPoint("CENTER")
  row.dest.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.dest:SetScript("OnClick", function() if row.customer then Shop.CycleDest(row.customer) end end)
  UI.Tooltip(row.dest, "City", "Click to change the city for this customer.")
  row.name = UI.Label(row, 14, C.text)
  row.name:SetPoint("LEFT", row.dest, "RIGHT", 7, 0)
  row.name:SetWidth(150)
  row.status = UI.Label(row, 14, C.soft, nil, "RIGHT")
  row.status:SetPoint("RIGHT", -32, 0)
  row.status:SetWidth(140)
  row.remove = removeButton(row)
  row:SetScript("OnClick", function() if row.customer then Shop.Engage(row.customer) end end)
  UI.Tooltip(row, "Customer", "Click whispers the price and invites, if they are not in your group yet.")
  rows[index] = row
  return row
end

local function paidNames(portal)
  local names = {}
  for _, customer in ipairs(Shop.Visible()) do
    if customer.status == "paid" and customer.dest == portal.key then names[#names + 1] = firstName(customer.name) end
  end
  if #names == 1 then return names[1] .. " has paid" end
  if #names == 2 then return names[1] .. " and " .. names[2] .. " have paid" end
  if #names > 2 then return names[1] .. ", " .. names[2] .. " and " .. (#names - 2) .. " more have paid" end
  return ""
end

local function refreshCast()
  local portal = Shop.Next()
  local key = ns.db.castKey
  castButton.keyBg:SetShown(key ~= "")
  castButton.keyText:SetShown(key ~= "")
  castButton.keyText:SetText(key)
  if portal then
    local tint = TINTS[portal.key] or C.accent
    castButton.icon:SetTexture(ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
    castButton.icon:SetDesaturated(false)
    castButton.title:SetText(portal.name)
    castButton.sub:SetText(paidNames(portal))
    UI.Paint(castButton.bg, shade(tint, 0.16))
    UI.Color(castButton.title, lighten(tint, 0.88))
    UI.Color(castButton.sub, lighten(tint, 0.62))
    UI.Color(castButton.keyText, lighten(tint, 0.75))
    if CreateColor and castButton.glow.SetGradient then
      castButton.glow:SetColorTexture(1, 1, 1, 1)
      castButton.glow:SetGradient("HORIZONTAL", CreateColor(tint[1], tint[2], tint[3], 0.34),
        CreateColor(tint[1], tint[2], tint[3], 0))
      castButton.glow:Show()
    end
  else
    local first = Shop.offered[1]
    castButton.icon:SetTexture(first and ns.SpellIcon(first.spell) or UNKNOWN_ICON)
    castButton.icon:SetDesaturated(true)
    castButton.title:SetText("No portal due")
    castButton.sub:SetText("Lights up when someone has paid")
    UI.Paint(castButton.bg, C.sunk)
    UI.Color(castButton.title, C.dim)
    UI.Color(castButton.sub, C.faint)
    UI.Color(castButton.keyText, C.dim)
    castButton.glow:Hide()
  end
  applyCast()
end

local function refreshStrip(queue)
  local waiting, paid = {}, {}
  for _, customer in ipairs(queue) do
    if customer.dest and customer.status ~= "ported" then
      waiting[customer.dest] = (waiting[customer.dest] or 0) + 1
      if customer.status == "paid" then paid[customer.dest] = true end
    end
  end
  for _, button in ipairs(portalButtons) do
    if button:IsShown() then
      local count = waiting[button.key] or 0
      button.count:SetText(count > 0 and count or "")
      UI.Color(button.count, paid[button.key] and C.gold or C.dim)
      UI.Color(button.name, count > 0 and C.text or C.soft)
    end
  end
end

local function refreshStats()
  local day = Shop.demo or ns.Today()
  local runes = ns.RuneCount()
  local rate = Shop.demo and Shop.demo.rate or Shop.PerHour()
  local value = UI.Hex(C.text)
  local parts = { "Today " .. value .. UI.Coins(day.gold) .. "|r" }
  if rate then parts[#parts + 1] = "Hour " .. value .. UI.Coins(math.floor(rate / 100) * 100) .. "|r" end
  parts[#parts + 1] = "Portals " .. value .. day.count .. "|r"
  parts[#parts + 1] = "Runes " .. (runes < ns.db.runeWarn and UI.Hex(C.bad) or value) .. runes .. "|r"
  statsText:SetText(table.concat(parts, "    "))
end

local function refreshAd()
  local wait = Shop.AdReadyIn()
  local gap = math.max(30, tonumber(ns.db.adEvery) or 60)
  local progress = 1
  if wait > 0 then
    adText:SetText("Next ad in " .. wait .. "s")
    UI.Color(adText, C.dim)
    progress = 1 - wait / gap
  elseif Shop.AutoAdArmed() then
    adText:SetText("Ad goes out on your next key press")
    UI.Color(adText, C.accent)
  else
    adText:SetText("Ready to advertise")
    UI.Color(adText, C.soft)
  end
  progress = math.max(0, math.min(1, progress))
  adFill:SetWidth(math.max(1, WIDTH * progress))
  adFill:SetShown(progress > 0)
end

local function refreshNotice()
  local text, tone = Shop.TradeLine()
  if not text and Shop.notice then text, tone = Shop.notice.text, Shop.notice.tone end
  if not text then
    notice:Hide()
    return 0
  end
  local look = NOTICE[tone] or { bg = C.sunk, text = C.soft }
  UI.Paint(notice.bg, look.bg)
  UI.Color(notice.text, look.text)
  notice.text:SetText(UI.Iconize(text))
  local height = math.floor((notice.text:GetStringHeight() or 14) + 16)
  notice:SetHeight(height)
  notice:Show()
  return height
end

local function refreshState(button)
  local open = ns.open or Shop.demo ~= nil
  button.label:SetText(open and "Open" or "Closed")
  if open then
    UI.Paint(button.bg, { 0.043, 0.133, 0.078 })
    UI.Paint(button.dot, { 0.24, 0.86, 0.48 })
    UI.Color(button.label, C.good)
  else
    UI.Paint(button.bg, C.surface)
    UI.Paint(button.dot, C.faint)
    UI.Color(button.label, C.dim)
  end
end

function ns.Refresh()
  if not frame or not frame:IsShown() then return end
  refreshState(frame.state)
  refreshStats()
  refreshCast()
  refreshAd()
  local queue = Shop.Visible()
  refreshStrip(queue)
  local y = HERO_TOP + HERO_HEIGHT + 8 + stripHeight + 8
  local noticeHeight = refreshNotice()
  if noticeHeight > 0 then
    notice:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
    y = y + noticeHeight + 4
  end
  local shown = math.min(#queue, ROWS)
  for i = 1, ROWS do
    local row = rows[i] or buildRow(i)
    local customer = queue[i]
    row.customer = customer
    if customer then
      local portal = customer.dest and Shop.offeredByKey[customer.dest]
      local text, color = STATUS[customer.status](customer)
      if customer.unclear and not customer.dest then text, color = "City unclear", C.gold end
      row.dest.icon:SetTexture(portal and ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
      row.name:SetText(customer.name)
      UI.Color(row.name, customer.status == "lead" and C.soft or C.text)
      row.status:SetText(text)
      UI.Color(row.status, color)
      row:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(y + (i - 1) * ROW_HEIGHT))
      row:Show()
    else
      row:Hide()
    end
  end
  if shown == 0 then
    emptyText:SetText(ns.open and "Nobody is waiting." or "Shop is closed. Click Closed to start.")
    emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 6, -(y + 8))
    emptyText:Show()
    y = y + 32
  else
    emptyText:Hide()
    y = y + shown * ROW_HEIGHT
    if #queue > ROWS then
      emptyText:SetText("+" .. (#queue - ROWS) .. " more waiting")
      emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 6, -(y + 4))
      emptyText:Show()
      y = y + 22
    end
  end
  y = y + 8 + FOOTER_HEIGHT
  if InCombatLockdown() then
    secureDirty = true
  else
    frame:SetHeight(y)
  end
end

function ns.Toggle()
  if not frame then return end
  if InCombatLockdown() then
    ns.Print("The window cannot be shown or hidden in combat.")
    return
  end
  ns.db.shown = not frame:IsShown()
  frame:SetShown(ns.db.shown)
  ns.ApplyKey()
  ns.Refresh()
end

local function buildOptionsButton()
  local button = CreateFrame("Button", nil, frame)
  button:SetSize(28, 26)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  UI.Hover(button, button.bg, C.raised, C.raised, 0, 1)
  local parts = {}
  local function bar(width, height, x, y)
    local texture = button:CreateTexture(nil, "ARTWORK")
    texture:SetSize(width, height)
    texture:SetPoint("CENTER", x, y)
    UI.Paint(texture, C.faint)
    parts[#parts + 1] = texture
  end
  bar(14, 2, 0, 3)
  bar(14, 2, 0, -3)
  bar(3, 6, 3, 3)
  bar(3, 6, -3, -3)
  button:HookScript("OnEnter", function() for _, part in ipairs(parts) do UI.Paint(part, C.text) end end)
  button:HookScript("OnLeave", function() for _, part in ipairs(parts) do UI.Paint(part, C.faint) end end)
  button:SetScript("OnClick", function() ns.ToggleOptions() end)
  UI.Tooltip(button, "Options")
  return button
end

local function buildStateButton()
  local button = CreateFrame("Button", nil, frame)
  button:SetSize(70, 26)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  button.dot = button:CreateTexture(nil, "ARTWORK")
  button.dot:SetSize(6, 6)
  button.dot:SetPoint("LEFT", 10, 0)
  button.label = UI.Label(button, 14, C.good)
  button.label:SetPoint("LEFT", button.dot, "RIGHT", 7, 0)
  button:SetScript("OnClick", function() Shop.SetOpen(not ns.open) end)
  UI.Tooltip(button, "Shop", "Open: whispers and chat requests are answered and invited. Closed: nothing is sent.")
  return button
end

local function buildCastButton()
  local button = CreateFrame("Button", "PortalShopCastButton", frame, "SecureActionButtonTemplate")
  button:SetSize(INNER, HERO_HEIGHT)
  button:SetPoint("TOPLEFT", PAD, -HERO_TOP)
  button:RegisterForClicks("AnyUp", "AnyDown")
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  button.glow = button:CreateTexture(nil, "BORDER")
  button.glow:SetPoint("TOPLEFT")
  button.glow:SetPoint("BOTTOMLEFT")
  button.glow:SetWidth(INNER * 0.7)
  button.glow:Hide()
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetSize(52, 52)
  button.icon:SetPoint("LEFT", 12, 0)
  button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  button.title = UI.Title(button, 22, C.text)
  button.title:SetPoint("TOPLEFT", button.icon, "TOPRIGHT", 14, -4)
  button.sub = UI.Label(button, 14, C.soft)
  button.sub:SetPoint("BOTTOMLEFT", button.icon, "BOTTOMRIGHT", 14, 5)
  button.sub:SetWidth(INNER - 52 - 12 - 14 - 54)
  button.keyBg = button:CreateTexture(nil, "ARTWORK")
  button.keyBg:SetSize(34, 30)
  button.keyBg:SetPoint("RIGHT", -12, 0)
  UI.Paint(button.keyBg, C.ground, 0.4)
  button.keyText = UI.Label(button, 15, C.text, nil, "CENTER")
  button.keyText:SetPoint("CENTER", button.keyBg, "CENTER")
  button.shine = button:CreateTexture(nil, "HIGHLIGHT")
  button.shine:SetAllPoints()
  UI.Paint(button.shine, { 1, 1, 1 }, 0.05)
  return button
end

local function buildFooter()
  local bar = CreateFrame("Frame", nil, frame)
  bar:SetHeight(FOOTER_HEIGHT)
  bar:SetPoint("BOTTOMLEFT")
  bar:SetPoint("BOTTOMRIGHT")
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  UI.Paint(bg, C.footer)
  local track = bar:CreateTexture(nil, "BORDER")
  track:SetPoint("TOPLEFT")
  track:SetPoint("TOPRIGHT")
  track:SetHeight(2)
  UI.Paint(track, C.surface)
  adFill = bar:CreateTexture(nil, "ARTWORK")
  adFill:SetPoint("TOPLEFT")
  adFill:SetHeight(2)
  UI.Paint(adFill, C.accent)
  adText = UI.Label(bar, 14, C.dim)
  adText:SetPoint("LEFT", 14, -1)
  local advertise = UI.Button(bar, "Advertise now", 112, 28, { 0.063, 0.137, 0.247 }, { 0.81, 0.9, 1 })
  advertise:SetPoint("RIGHT", -PAD, -1)
  advertise:SetScript("OnClick", function() Shop.Advertise() end)
  UI.Tooltip(advertise, "Advertise", "Posts your ad line once. The game only allows this from a click.")
  return bar
end

local function buildNotice()
  local box = CreateFrame("Frame", nil, frame)
  box:SetWidth(INNER)
  box.bg = box:CreateTexture(nil, "BACKGROUND")
  box.bg:SetAllPoints()
  box.text = UI.Label(box, 14, C.soft)
  box.text:SetPoint("TOPLEFT", 10, -8)
  box.text:SetWidth(INNER - 20)
  box.text:SetWordWrap(true)
  box:Hide()
  return box
end

function ns.BuildUI()
  frame = CreateFrame("Frame", "PortalShopFrame", UIParent)
  frame:SetSize(WIDTH, 300)
  frame:SetFrameStrata("MEDIUM")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    if not InCombatLockdown() then self:StartMoving() end
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local left, top = self:GetLeft(), self:GetTop()
    if left and top then ns.db.position = { left, top } end
  end)
  local position = ns.db.position
  if position then
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", position[1], position[2])
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 320, 60)
  end
  UI.Window(frame)

  local title = UI.Title(frame, 17, C.accent)
  title:SetPoint("TOPLEFT", 14, -13)
  title:SetText("PortalShop")

  local close = UI.Close(frame, function() ns.Toggle() end)
  close:SetPoint("TOPRIGHT", -6, -7)
  local options = buildOptionsButton()
  options:SetPoint("RIGHT", close, "LEFT", -2, 0)
  frame.state = buildStateButton()
  frame.state:SetPoint("RIGHT", options, "LEFT", -6, 0)

  statsText = UI.Label(frame, 14, C.dim)
  statsText:SetPoint("TOPLEFT", 14, -38)

  castButton = buildCastButton()

  hereCell = buildCell(frame)
  UI.Paint(hereCell.bg, C.ground, 0)
  hereCell.icon:SetDesaturated(true)
  hereCell.icon:SetAlpha(0.45)
  hereCell.name:SetText("You are here")
  UI.Color(hereCell.name, C.faint)
  UI.Tooltip(hereCell, "You are here", "No portal is offered to the city you stand in.")
  hereCell:Hide()

  notice = buildNotice()

  emptyText = UI.Label(frame, 14, C.dim)
  emptyText:SetWidth(INNER - 12)

  buildFooter()

  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < 0.5 then return end
    elapsed = 0
    refreshAd()
    refreshStats()
  end)
  frame:SetScript("OnShow", function() ns.Changed() end)

  local listener = CreateFrame("Frame", "PortalShopAdListener", UIParent)
  if listener.SetPropagateKeyboardInput then
    listener:SetPropagateKeyboardInput(true)
    listener:EnableKeyboard(true)
    listener:SetScript("OnKeyDown", function() Shop.Input() end)
  end
  if WorldFrame then WorldFrame:HookScript("OnMouseDown", function() Shop.Input() end) end

  ns.RebuildPortalButtons()
  frame:SetShown(ns.db.shown)
  ns.ApplyKey()
  ns.Refresh()
end

ns.On("PLAYER_REGEN_ENABLED", function()
  if not secureDirty then return end
  secureDirty = false
  ns.RebuildPortalButtons()
  ns.ApplyKey()
  ns.Refresh()
end)
