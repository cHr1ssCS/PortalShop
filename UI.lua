local _, ns = ...

local Shop = ns.Shop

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
local SHORT_NAMES = {
  orgrimmar = "Org",
  undercity = "UC",
  thunderbluff = "TB",
  stormwind = "SW",
  ironforge = "IF",
  darnassus = "Darn",
  exodar = "Exo",
  silvermoon = "SMC",
  shattrath = "Shatt",
  dalaran = "Dala",
  theramore = "Thera",
}
local ADDON = "Interface\\AddOns\\PortalShop\\"
local TITLE_FONT = ADDON .. "fonts\\BarlowSemiCondensed-SemiBold.ttf"
local BODY_FONT = ADDON .. "fonts\\BarlowSemiCondensed-Medium.ttf"
local ROUND = ADDON .. "media\\round"
local ROUNDED = ADDON .. "media\\rounded"
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local function coinIcon(metal, size)
  return "|TInterface\\MoneyFrame\\UI-" .. metal .. "Icon:" .. size .. ":" .. size .. ":2:0|t"
end
local GOLD_ICON = coinIcon("Gold", 12)
local SILVER_ICON = coinIcon("Silver", 12)
local COPPER_ICON = coinIcon("Copper", 12)

local C = {
  ground = { 0, 0, 0 },
  edge = { 0.15, 0.15, 0.15 },
  surface = { 0.09, 0.09, 0.09 },
  raised = { 0.14, 0.14, 0.14 },
  sunk = { 0.055, 0.055, 0.055 },
  text = { 0.95, 0.95, 0.95 },
  soft = { 0.8, 0.8, 0.8 },
  dim = { 0.56, 0.56, 0.56 },
  faint = { 0.42, 0.42, 0.42 },
  accent = { 0.55, 0.77, 1 },
  gold = { 0.98, 0.79, 0.3 },
  bad = { 1, 0.54, 0.48 },
  good = { 0.43, 0.9, 0.6 },
}

local NOTICE = {
  bad = { bg = { 0.15, 0.05, 0.06 }, text = { 1, 0.72, 0.67 } },
  good = { bg = { 0.05, 0.15, 0.09 }, text = C.good },
  warn = { bg = { 0.16, 0.12, 0.03 }, text = C.gold },
  accent = { bg = { 0.05, 0.1, 0.18 }, text = C.accent },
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

local UI = { C = C, BODY_FONT = BODY_FONT }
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
  text:SetFont(face or BODY_FONT, size or 14, "")
  text:SetJustifyH(justify or "LEFT")
  text:SetWordWrap(false)
  UI.Color(text, color or C.text)
  return text
end

function UI.Title(parent, size, color)
  return UI.Label(parent, size, color or C.text, TITLE_FONT)
end

function UI.Round(parent, radius, layer, sublevel, inset)
  inset = inset or 0
  local shape = { parts = {}, corners = {}, rects = {} }
  local function piece(corner)
    local texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
    if corner then
      texture:SetTexture(ROUND)
      shape.corners[#shape.corners + 1] = texture
    else
      shape.rects[#shape.rects + 1] = texture
    end
    shape.parts[#shape.parts + 1] = texture
    return texture
  end
  local spots = {
    { "TOPLEFT", 1, -1, 0, 0.5, 0, 0.5 },
    { "TOPRIGHT", -1, -1, 0.5, 1, 0, 0.5 },
    { "BOTTOMLEFT", 1, 1, 0, 0.5, 0.5, 1 },
    { "BOTTOMRIGHT", -1, 1, 0.5, 1, 0.5, 1 },
  }
  for _, spot in ipairs(spots) do
    local corner = piece(true)
    corner:SetSize(radius, radius)
    corner:SetPoint(spot[1], spot[2] * inset, spot[3] * inset)
    corner:SetTexCoord(spot[4], spot[5], spot[6], spot[7])
  end
  local edge = radius + inset
  local top = piece()
  top:SetPoint("TOPLEFT", edge, -inset)
  top:SetPoint("BOTTOMRIGHT", parent, "TOPRIGHT", -edge, -edge)
  local bottom = piece()
  bottom:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", edge, edge)
  bottom:SetPoint("BOTTOMRIGHT", -edge, inset)
  local middle = piece()
  middle:SetPoint("TOPLEFT", inset, -edge)
  middle:SetPoint("BOTTOMRIGHT", -inset, edge)
  function shape:SetColor(color, alpha)
    for _, texture in ipairs(self.corners) do texture:SetVertexColor(color[1], color[2], color[3], alpha or 1) end
    for _, texture in ipairs(self.rects) do texture:SetColorTexture(color[1], color[2], color[3], alpha or 1) end
  end
  function shape:SetShown(shown)
    for _, texture in ipairs(self.parts) do texture:SetShown(shown) end
  end
  return shape
end

function UI.Dot(parent, size, layer)
  local dot = parent:CreateTexture(nil, layer or "ARTWORK")
  dot:SetTexture(ROUND)
  dot:SetSize(size, size)
  return dot
end

function UI.RoundIcon(parent, icon)
  if not parent.CreateMaskTexture or not icon.AddMaskTexture then return end
  local mask = parent:CreateMaskTexture()
  if not mask then return end
  mask:SetTexture(ROUNDED, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(icon)
  icon:AddMaskTexture(mask)
end

function UI.Coins(copper, size)
  copper = math.max(0, math.floor(copper or 0))
  local gold = math.floor(copper / 10000)
  local silver = math.floor(copper % 10000 / 100)
  local rest = copper % 100
  local goldIcon = size and coinIcon("Gold", size) or GOLD_ICON
  local silverIcon = size and coinIcon("Silver", size) or SILVER_ICON
  local copperIcon = size and coinIcon("Copper", size) or COPPER_ICON
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. goldIcon end
  if silver > 0 then parts[#parts + 1] = silver .. silverIcon end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. copperIcon end
  return table.concat(parts, " ")
end

local COIN_ICONS = { g = GOLD_ICON, s = SILVER_ICON, c = COPPER_ICON }

function UI.Iconize(text)
  return (string.gsub(text, "(%d+)([gsc])%f[^%a]", function(amount, unit) return amount .. COIN_ICONS[unit] end))
end

function UI.Hover(widget, shape, base, over, baseAlpha, overAlpha)
  shape:SetColor(base, baseAlpha)
  widget:HookScript("OnEnter", function() shape:SetColor(over, overAlpha) end)
  widget:HookScript("OnLeave", function() shape:SetColor(base, baseAlpha) end)
end

function UI.Tooltip(widget, title, body)
  widget:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    if body then GameTooltip:AddLine(body, 0.8, 0.8, 0.8, true) end
    GameTooltip:Show()
  end)
  widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local LOGO = ADDON .. "media\\streambliss"
local LOGO_WIDTH, LOGO_HEIGHT = 96, 24
UI.WEBSITE = "streambliss.cloud"
UI.CREDIT_HEIGHT = LOGO_HEIGHT

function UI.Credit(parent, onClick, clickHint)
  local holder = CreateFrame("Frame", nil, parent)
  local made = UI.Label(holder, 13, C.dim)
  made:SetPoint("LEFT", 0, 0)
  made:SetText("Made by")
  local logo = CreateFrame("Button", nil, holder)
  logo:SetSize(LOGO_WIDTH, LOGO_HEIGHT)
  logo:SetPoint("LEFT", made, "RIGHT", 8, 0)
  local art = logo:CreateTexture(nil, "ARTWORK")
  art:SetAllPoints()
  art:SetTexture(LOGO)
  art:SetAlpha(0.8)
  holder:SetSize((made:GetStringWidth() or 44) + 8 + LOGO_WIDTH, LOGO_HEIGHT)
  logo:SetScript("OnEnter", function(self)
    art:SetAlpha(1)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Streambliss", 1, 1, 1)
    GameTooltip:AddLine("A clip recorder for games: press a key and your last moments are saved, ready to share.", 0.8, 0.8, 0.8, true)
    GameTooltip:AddLine(clickHint or UI.WEBSITE, C.accent[1], C.accent[2], C.accent[3], true)
    GameTooltip:Show()
  end)
  logo:SetScript("OnLeave", function()
    art:SetAlpha(0.8)
    GameTooltip:Hide()
  end)
  if onClick then logo:SetScript("OnClick", onClick) end
  return holder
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

function UI.Button(parent, text, width, height, fill, color)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  local base = fill or C.surface
  button.bg = UI.Round(button, 7)
  UI.Hover(button, button.bg, base, lighten(base, 0.08))
  button.label = UI.Title(button, 14, color or C.text)
  button.label:SetPoint("CENTER")
  button.label:SetText(text)
  return button
end

function UI.Ghost(parent, size)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(size, size)
  button.bg = UI.Round(button, 7)
  UI.Hover(button, button.bg, C.raised, C.raised, 0, 1)
  return button
end

function UI.Close(parent, onClick)
  local button = UI.Ghost(parent, 28)
  button.glyph = UI.Label(button, 20, C.faint, nil, "CENTER")
  button.glyph:SetPoint("CENTER", 0, 1)
  button.glyph:SetText("×")
  button:HookScript("OnEnter", function() UI.Color(button.glyph, C.text) end)
  button:HookScript("OnLeave", function() UI.Color(button.glyph, C.faint) end)
  button:SetScript("OnClick", onClick)
  return button
end

function UI.Window(frame)
  UI.Round(frame, 12, "BACKGROUND", -8, -1):SetColor(C.edge)
  UI.Round(frame, 12, "BACKGROUND", -7):SetColor(C.ground)
end

local function firstName(name)
  return string.match(name or "", "^(%S+)") or name or ""
end

local frame, castButton, statsText, emptyText, adText, adFill, advertise
local notice
local rows, portalButtons = {}, {}
local stripHeight = CELL_HEIGHT
local appliedSpell
local secureDirty = false

local function castAction()
  local portal = Shop.Next()
  local spell = portal and not Shop.demo and portal.spellName or nil
  if not Shop.NeedsMark() then
    return spell and "spell" or nil, spell, nil
  end
  local macro = "/tm [@player] " .. ns.db.markIcon
  if spell then macro = macro .. "\n/cast " .. spell end
  return "macro", nil, macro
end

local function applyCast()
  local kind, spell, macro = castAction()
  local wanted = tostring(kind) .. "|" .. tostring(spell) .. "|" .. tostring(macro)
  if wanted == appliedSpell then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  castButton:SetAttribute("type", kind)
  castButton:SetAttribute("spell", spell)
  castButton:SetAttribute("macrotext", macro)
  appliedSpell = wanted
end

local KEEP_KEYS = { "PRINTSCREEN", "BUTTON1", "BUTTON2" }
local PLAIN_KEYS = {
  "SPACE", "ENTER", "ESCAPE", "UP", "DOWN", "LEFT", "RIGHT", "MOUSEWHEELUP", "MOUSEWHEELDOWN",
  "TAB", "BACKSPACE", "DELETE", "INSERT", "HOME", "END", "PAGEUP", "PAGEDOWN", "MINUS", "EQUALS",
  "LSHIFT", "RSHIFT", "LCTRL", "RCTRL", "LALT", "RALT", "CAPSLOCK",
}
for code = string.byte("A"), string.byte("Z") do PLAIN_KEYS[#PLAIN_KEYS + 1] = string.char(code) end
for digit = 0, 9 do
  PLAIN_KEYS[#PLAIN_KEYS + 1] = tostring(digit)
  PLAIN_KEYS[#PLAIN_KEYS + 1] = "NUMPAD" .. digit
end
for f = 1, 12 do PLAIN_KEYS[#PLAIN_KEYS + 1] = "F" .. f end

local markButton, markArmed

local function markKeys()
  local skip = {}
  for _, key in ipairs(KEEP_KEYS) do skip[key] = true end
  if ns.db.castKey ~= "" then skip[ns.db.castKey] = true end
  local keys, seen = {}, {}
  local function add(key)
    if type(key) == "string" and key ~= "" and not skip[key] and not seen[key] then
      seen[key] = true
      keys[#keys + 1] = key
    end
  end
  for _, key in ipairs(PLAIN_KEYS) do add(key) end
  if GetNumBindings and GetBinding then
    for i = 1, GetNumBindings() do
      local _, _, first, second = GetBinding(i)
      add(first)
      add(second)
    end
  end
  return keys
end

local function applyMarkKeys()
  if not markButton then return end
  local wanted = Shop.NeedsMark() and ns.db.markIcon or nil
  if wanted == markArmed then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  ClearOverrideBindings(markButton)
  markButton:SetAttribute("macrotext", wanted and ("/tm [@player] " .. wanted) or nil)
  if wanted then
    for _, key in ipairs(markKeys()) do
      SetOverrideBindingClick(markButton, true, key, "PortalShopMarkButton", "LeftButton")
    end
  end
  markArmed = wanted
end

local function buildMarkButton()
  local button = CreateFrame("Button", "PortalShopMarkButton", UIParent, "SecureActionButtonTemplate")
  button:SetSize(1, 1)
  button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
  button:EnableMouse(false)
  button:SetAttribute("type", "macro")
  button:RegisterForClicks("AnyDown", "AnyUp")
  button:HookScript("PostClick", function(_, _, down)
    if down then return end
    Shop.MarkSent()
    applyMarkKeys()
    ns.Changed()
  end)
  return button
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
  cell.bg = UI.Round(cell, 8)
  cell.icon = cell:CreateTexture(nil, "ARTWORK")
  cell.icon:SetSize(26, 26)
  cell.icon:SetPoint("LEFT", 6, 0)
  cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  UI.RoundIcon(cell, cell.icon)
  cell.name = UI.Title(cell, 14, C.soft)
  cell.name:SetPoint("LEFT", cell.icon, "RIGHT", 8, 0)
  cell.count = UI.Title(cell, 14, C.dim)
  cell.count:SetJustifyH("RIGHT")
  cell.count:SetPoint("RIGHT", -10, 0)
  return cell
end

local function placeCell(cell, x, line, width)
  cell:SetWidth(width)
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + x, -(HERO_TOP + HERO_HEIGHT + 8 + line * (CELL_HEIGHT + CELL_GAP)))
end

local function fitName(cell, portal, width)
  local room = width - CELL_NAME_INSET - CELL_COUNT_ROOM
  cell.name:SetWidth(room)
  cell.name:SetText(portal.name)
  if (cell.name:GetStringWidth() or 0) > room and SHORT_NAMES[portal.key] then
    cell.name:SetText(SHORT_NAMES[portal.key])
  end
end

function ns.RebuildPortalButtons()
  if not frame then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  local count = #Shop.offered
  local lines = math.max(1, math.ceil(count / CELLS_PER_ROW))
  for i, portal in ipairs(Shop.offered) do
    local button = portalButtons[i]
    if not button then
      button = buildCell(frame, "PortalShopPortal" .. i, true)
      button:RegisterForClicks("AnyUp", "AnyDown")
      button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.title or "", 1, 1, 1)
        GameTooltip:AddLine("Opens this portal now, paid or not.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
      end)
      button:SetScript("OnLeave", function() GameTooltip:Hide() end)
      UI.Hover(button, button.bg, C.surface, C.raised)
      portalButtons[i] = button
    end
    button.key = portal.key
    button.title = portal.spellName
    button.icon:SetTexture(ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", portal.spellName)
    local line = math.floor((i - 1) / CELLS_PER_ROW)
    local column = (i - 1) % CELLS_PER_ROW
    local inRow = math.min(CELLS_PER_ROW, count - line * CELLS_PER_ROW)
    local width = math.floor((INNER - CELL_GAP * (inRow - 1)) / inRow)
    placeCell(button, column * (width + CELL_GAP), line, width)
    fitName(button, portal, width)
    button:Show()
  end
  for i = count + 1, #portalButtons do portalButtons[i]:Hide() end
  stripHeight = lines * CELL_HEIGHT + (lines - 1) * CELL_GAP
end

local STATUS = {
  lead = function(customer)
    if customer.offered then return "Offer sent", C.dim end
    return "Asked in chat", C.dim
  end,
  queued = function(customer)
    if Shop.Held(customer) then return "Invite after the portal", C.soft end
    return "Waiting for a slot", C.soft
  end,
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
    return "Owes " .. UI.Coins(owed), C.soft
  end,
}

local function removeButton(row)
  local button = UI.Ghost(row, 24)
  button:SetPoint("RIGHT", -4, 0)
  button.glyph = UI.Label(button, 17, C.faint, nil, "CENTER")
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
  row.bg = UI.Round(row, 8)
  UI.Hover(row, row.bg, C.surface, C.surface, 0, 1)
  row.dest = CreateFrame("Button", nil, row)
  row.dest:SetSize(24, 24)
  row.dest:SetPoint("LEFT", 6, 0)
  row.dest.icon = row.dest:CreateTexture(nil, "ARTWORK")
  row.dest.icon:SetSize(20, 20)
  row.dest.icon:SetPoint("CENTER")
  row.dest.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  UI.RoundIcon(row.dest, row.dest.icon)
  row.dest:SetScript("OnClick", function() if row.customer then Shop.CycleDest(row.customer) end end)
  UI.Tooltip(row.dest, "City", "Click to change the city for this customer.")
  row.name = UI.Label(row, 15, C.text)
  row.name:SetPoint("LEFT", row.dest, "RIGHT", 8, 0)
  row.name:SetWidth(160)
  row.status = UI.Title(row, 14, C.soft)
  row.status:SetJustifyH("RIGHT")
  row.status:SetPoint("RIGHT", -34, 0)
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

local function idleLine()
  for _, customer in ipairs(Shop.Visible()) do
    if customer.status == "joined" then
      local owed = ns.db.price - customer.paid
      return "Waiting for payment", firstName(customer.name) .. " owes " .. UI.Coins(owed)
    end
  end
  for _, customer in ipairs(Shop.Visible()) do
    if customer.status == "invited" then
      return "Waiting for " .. firstName(customer.name), "Invite sent"
    end
  end
  if not ns.open and not Shop.demo then return "Shop is closed", "Open it to answer requests" end
  return "No portal due", "Lights up once someone pays"
end

local function refreshCast()
  local portal = Shop.Next()
  local key = ns.db.castKey
  castButton.keyBg:SetShown(key ~= "")
  castButton.keyText:SetShown(key ~= "")
  castButton.keyText:SetText(key)
  local textWidth = INNER - 54 - 13 - 14 - (key ~= "" and 62 or 14)
  castButton.title:SetWidth(textWidth)
  castButton.sub:SetWidth(textWidth)
  if portal then
    local tint = TINTS[portal.key] or C.accent
    castButton.icon:SetTexture(ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
    castButton.icon:SetDesaturated(false)
    castButton.icon:SetAlpha(1)
    castButton.title:SetText(portal.name)
    castButton.sub:SetText(paidNames(portal))
    castButton.bg:SetColor(shade(tint, 0.24))
    castButton.keyBg:SetColor(shade(tint, 0.12))
    UI.Color(castButton.title, lighten(tint, 0.9))
    UI.Color(castButton.sub, lighten(tint, 0.6))
    UI.Color(castButton.keyText, lighten(tint, 0.75))
  elseif Shop.NeedsMark() then
    castButton.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. ns.db.markIcon)
    castButton.icon:SetDesaturated(false)
    castButton.icon:SetAlpha(1)
    castButton.title:SetText("Mark yourself")
    castButton.sub:SetText("Your next key press marks you")
    castButton.bg:SetColor(C.surface)
    castButton.keyBg:SetColor(C.raised)
    UI.Color(castButton.title, C.text)
    UI.Color(castButton.sub, C.soft)
    UI.Color(castButton.keyText, C.text)
  else
    local first = Shop.offered[1]
    local title, sub = idleLine()
    castButton.icon:SetTexture(first and ns.SpellIcon(first.spell) or UNKNOWN_ICON)
    castButton.icon:SetDesaturated(true)
    castButton.icon:SetAlpha(0.35)
    castButton.title:SetText(title)
    castButton.sub:SetText(sub)
    castButton.bg:SetColor(C.sunk)
    castButton.keyBg:SetColor(C.surface)
    UI.Color(castButton.title, C.soft)
    UI.Color(castButton.sub, C.dim)
    UI.Color(castButton.keyText, C.dim)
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
  local parts = { "Today " .. value .. UI.Coins(math.floor(day.gold / 100) * 100) .. "|r" }
  if rate then parts[#parts + 1] = "Hour " .. value .. UI.Coins(math.floor(rate / 100) * 100) .. "|r" end
  parts[#parts + 1] = "Portals " .. value .. day.count .. "|r"
  if runes > 0 or not ns.RunesFree() then
    parts[#parts + 1] = "Runes " .. (runes < ns.db.runeWarn and UI.Hex(C.bad) or value) .. runes .. "|r"
  end
  statsText:SetText(table.concat(parts, "   "))
end

local function refreshAd()
  local wait = Shop.demo and Shop.demo.adIn or Shop.AdReadyIn()
  local gap = math.max(30, tonumber(ns.db.adEvery) or 60)
  local progress = 1
  if wait > 0 then
    adText:SetText("Next ad in " .. wait .. "s")
    UI.Color(adText, C.dim)
    progress = 1 - wait / gap
  elseif ns.open and Shop.Paused() then
    adText:SetText("Ads wait until the portal closes")
    UI.Color(adText, C.dim)
  elseif Shop.AutoAdArmed() then
    adText:SetText("Ad goes out on your next key press")
    UI.Color(adText, C.accent)
  elseif ns.db.autoAd and not ns.open then
    adText:SetText("Ads start when the shop is open")
    UI.Color(adText, C.dim)
  else
    adText:SetText("Ready to advertise")
    UI.Color(adText, C.soft)
  end
  advertise:SetShown(ns.db.autoAd ~= true)
  progress = math.max(0, math.min(1, progress))
  adFill:SetWidth(math.max(1, (INNER - 12) * progress))
  adFill:SetShown(progress > 0)
end

local function refreshNotice()
  local text, tone = Shop.TradeLine()
  if not text and Shop.notice then text, tone = Shop.notice.text, Shop.notice.tone end
  if not text then
    notice:Hide()
    return 0
  end
  local look = NOTICE[tone] or { bg = C.surface, text = C.soft }
  notice.bg:SetColor(look.bg)
  UI.Color(notice.text, look.text)
  notice.text:SetText(UI.Iconize(text))
  local height = math.floor((notice.text:GetStringHeight() or 14) + 18)
  notice:SetHeight(height)
  notice:Show()
  return height
end

local function refreshState(button)
  local open = ns.open or Shop.demo ~= nil
  button.label:SetText(open and "Open" or "Closed")
  if open then
    button.bg:SetColor({ 0.05, 0.16, 0.09 })
    button.dot:SetVertexColor(0.3, 0.9, 0.55)
    UI.Color(button.label, C.good)
  else
    button.bg:SetColor(C.surface)
    button.dot:SetVertexColor(C.faint[1], C.faint[2], C.faint[3])
    UI.Color(button.label, C.dim)
  end
end

function ns.Refresh()
  applyMarkKeys()
  if not frame or not frame:IsShown() then return end
  refreshState(frame.state)
  refreshStats()
  refreshCast()
  refreshAd()
  local queue = Shop.Visible()
  refreshStrip(queue)
  local y = HERO_TOP + HERO_HEIGHT + 8 + stripHeight + 10
  local noticeHeight = refreshNotice()
  if noticeHeight > 0 then
    notice:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
    y = y + noticeHeight + 6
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
    emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 8, -(y + 8))
    emptyText:Show()
    y = y + 32
  else
    emptyText:Hide()
    y = y + shown * ROW_HEIGHT
    if #queue > ROWS then
      emptyText:SetText("+" .. (#queue - ROWS) .. " more waiting")
      emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 8, -(y + 4))
      emptyText:Show()
      y = y + 22
    end
  end
  y = y + 12 + FOOTER_HEIGHT + CREDIT_ROW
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
  local button = UI.Ghost(frame, 28)
  local parts = {}
  local function bar(width, height, x, y, round)
    local texture = round and UI.Dot(button, width) or button:CreateTexture(nil, "ARTWORK")
    if not round then texture:SetSize(width, height) end
    texture:SetPoint("CENTER", x, y)
    parts[#parts + 1] = { texture = texture, round = round }
  end
  bar(14, 2, 0, 3)
  bar(14, 2, 0, -3)
  bar(6, 6, 3, 3, true)
  bar(6, 6, -3, -3, true)
  local function paint(color)
    for _, part in ipairs(parts) do
      if part.round then
        part.texture:SetVertexColor(color[1], color[2], color[3])
      else
        UI.Paint(part.texture, color)
      end
    end
  end
  paint(C.faint)
  button:HookScript("OnEnter", function() paint(C.text) end)
  button:HookScript("OnLeave", function() paint(C.faint) end)
  button:SetScript("OnClick", function() ns.ToggleOptions() end)
  UI.Tooltip(button, "Options")
  return button
end

local function buildEarningsButton()
  local button = UI.Ghost(frame, 28)
  local bars = {}
  for i, height in ipairs({ 6, 12, 9 }) do
    local bar = button:CreateTexture(nil, "ARTWORK")
    bar:SetSize(3, height)
    bar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 8 + (i - 1) * 5, 8)
    bars[i] = bar
  end
  local function paint(color)
    for _, bar in ipairs(bars) do UI.Paint(bar, color) end
  end
  paint(C.faint)
  button:HookScript("OnEnter", function() paint(C.text) end)
  button:HookScript("OnLeave", function() paint(C.faint) end)
  button:SetScript("OnClick", function() ns.ToggleEarnings() end)
  UI.Tooltip(button, "Earnings", "What you made each day.")
  return button
end

local function buildStateButton()
  local button = CreateFrame("Button", nil, frame)
  button:SetSize(78, 28)
  button.bg = UI.Round(button, 14)
  button.dot = UI.Dot(button, 8)
  button.dot:SetPoint("LEFT", 12, 0)
  button.label = UI.Title(button, 14, C.good)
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
  button:HookScript("PostClick", function(self, _, down)
    if down or self:GetAttribute("type") ~= "macro" then return end
    Shop.MarkSent()
    ns.Changed()
  end)
  button.bg = UI.Round(button, 10)
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetSize(54, 54)
  button.icon:SetPoint("LEFT", 13, 0)
  button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  UI.RoundIcon(button, button.icon)
  button.title = UI.Title(button, 24, C.text)
  button.title:SetPoint("TOPLEFT", button.icon, "TOPRIGHT", 14, -5)
  button.sub = UI.Label(button, 15, C.soft)
  button.sub:SetPoint("BOTTOMLEFT", button.icon, "BOTTOMRIGHT", 14, 6)
  button.sub:SetWidth(INNER - 54 - 13 - 14 - 60)
  local key = CreateFrame("Frame", nil, button)
  key:SetSize(38, 32)
  key:SetPoint("RIGHT", -13, 0)
  button.keyBg = UI.Round(key, 8, "ARTWORK")
  button.keyText = UI.Title(key, 16, C.text)
  button.keyText:SetJustifyH("CENTER")
  button.keyText:SetPoint("CENTER", 0, 0)
  local shine = UI.Round(button, 10, "HIGHLIGHT")
  shine:SetColor({ 1, 1, 1 }, 0.05)
  return button
end

local function buildFooter()
  local bar = CreateFrame("Frame", nil, frame)
  bar:SetHeight(FOOTER_HEIGHT)
  bar:SetPoint("BOTTOMLEFT", 0, CREDIT_ROW)
  bar:SetPoint("BOTTOMRIGHT", 0, CREDIT_ROW)
  local credit = UI.Credit(frame, nil, "Made by the team behind Streambliss: " .. UI.WEBSITE)
  credit:SetPoint("BOTTOM", frame, "BOTTOM", 0, 8)
  local track = bar:CreateTexture(nil, "BORDER")
  track:SetPoint("TOPLEFT", PAD + 6, 0)
  track:SetPoint("TOPRIGHT", -PAD - 6, 0)
  track:SetHeight(2)
  UI.Paint(track, C.surface)
  adFill = bar:CreateTexture(nil, "ARTWORK")
  adFill:SetPoint("TOPLEFT", PAD + 6, 0)
  adFill:SetHeight(2)
  UI.Paint(adFill, C.accent)
  adText = UI.Label(bar, 14, C.dim)
  adText:SetPoint("LEFT", PAD + 6, -1)
  advertise = UI.Button(bar, "Advertise now", 120, 30, { 0.08, 0.19, 0.34 }, { 0.84, 0.92, 1 })
  advertise:SetPoint("RIGHT", -PAD, -1)
  advertise:SetScript("OnClick", function() Shop.Advertise() end)
  UI.Tooltip(advertise, "Advertise", "Posts your ad line once. The game only allows this from a click.")
end

local function buildNotice()
  local box = CreateFrame("Frame", nil, frame)
  box:SetWidth(INNER)
  box.bg = UI.Round(box, 8)
  box.text = UI.Label(box, 15, C.soft)
  box.text:SetPoint("TOPLEFT", 12, -9)
  box.text:SetWidth(INNER - 24)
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

  local title = UI.Title(frame, 18, C.text)
  title:SetPoint("TOPLEFT", PAD + 6, -15)
  title:SetText("PortalShop")

  local close = UI.Close(frame, function() ns.Toggle() end)
  close:SetPoint("TOPRIGHT", -8, -9)
  local options = buildOptionsButton()
  options:SetPoint("RIGHT", close, "LEFT", -2, 0)
  local earnings = buildEarningsButton()
  earnings:SetPoint("RIGHT", options, "LEFT", -2, 0)
  frame.state = buildStateButton()
  frame.state:SetPoint("RIGHT", earnings, "LEFT", -6, 0)

  statsText = UI.Label(frame, 13, C.dim)
  statsText:SetPoint("TOPLEFT", PAD + 6, -42)
  statsText:SetWidth(INNER - 12)

  castButton = buildCastButton()
  markButton = buildMarkButton()


  notice = buildNotice()

  emptyText = UI.Label(frame, 15, C.dim)
  emptyText:SetWidth(INNER - 16)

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
