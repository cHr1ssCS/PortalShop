local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Customers, Templates = ns.Customers, ns.Templates

local CastButton = ns.addon:NewModule("CastButton", "AceEvent-3.0")
ns.CastButton = CastButton

local ICON_SIZE = 44
local ICON_LEFT = 11
local TEXT_GAP = 12
local KEY_ROOM = 56
local GLOW_WIDTH = 130
local GLOW_CROP = 0.33
local GLOW_ALPHA = 0.3
local EDGE_ALPHA = 0.5
local NO_KEY_ROOM = 14
local CAST_NAME = "PortalShopCastButton"
local MARK_NAME = "PortalShopMarkButton"
local MARK_MACRO = "/tm [@player] "
local USE_SCROLL = "/use [@%s] item:%d"
local HELD_RETRY = 0.2

local KEEP_KEYS = { PRINTSCREEN = true, BUTTON1 = true, BUTTON2 = true }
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

local owner, button, markButton
local appliedCast, armedMark, castMarks, castPickup
local heldKeys, retryQueued

local function markMacro()
  return MARK_MACRO .. ns.db.profile.markIcon
end

local function pickupTarget()
  if ns.Demo:Active() or ns.Pickup:Scrolls() == 0 or Customers:Dealing() then return nil end
  return Customers:Away()
end

local function homeStep()
  if ns.Demo:Active() or not ns.Pickup:GoingHome() then return nil end
  local home = ns.Pickup:Home()
  if home and ns.Portals:IsOpen(home) then return "portal" end
  local portal = ns.Pickup:HomeTeleport()
  if portal and ns.Pickup:CanTeleport() then return "teleport", portal end
  return "stuck", portal
end

local function castAction()
  local portal = Customers:Next()
  local spell = portal and not ns.Demo:Active() and portal.spellName or nil
  local away = not portal and pickupTarget() or nil
  if away and not ns.IsResting() then away = nil end
  if not portal and not away then
    local step, home = homeStep()
    if step == "teleport" then spell = ns.SpellName(home.teleport) end
  end
  local use = away and string.format(USE_SCROLL, away.unit, ns.LIMINAL_SCROLL) or nil
  local marks = ns.Group:NeedsMark()
  if not marks and not use then return spell and "spell" or nil, spell, nil, false end
  local lines = {}
  if marks then lines[#lines + 1] = markMacro() end
  if spell then lines[#lines + 1] = "/cast " .. spell end
  if use then lines[#lines + 1] = use end
  return "macro", nil, table.concat(lines, "\n"), marks, away and away.key
end

local function applyCast()
  local kind, spell, macro, marks, away = castAction()
  local wanted = tostring(kind) .. "|" .. tostring(spell) .. "|" .. tostring(macro)
  if wanted == appliedCast then
    castPickup = away
    return
  end
  ns.Secure.Run("cast", function()
    button:SetAttribute("type", kind)
    button:SetAttribute("spell", spell)
    button:SetAttribute("macrotext", macro)
    appliedCast, castMarks, castPickup = wanted, marks, away
  end)
end

local function clicked()
  local away = castPickup and Customers:Find(castPickup)
  if away then ns.Pickup:Attempt(away) end
  if castMarks then ns.Group:MarkSent() end
  ns.Changed()
end

local function markKeys()
  local castKey = ns.db.profile.castKey
  local keys, seen = {}, {}
  local function add(key)
    if type(key) == "string" and key ~= "" and not KEEP_KEYS[key] and key ~= castKey and not seen[key] then
      seen[key] = true
      keys[#keys + 1] = key
    end
  end
  for _, key in ipairs(PLAIN_KEYS) do add(key) end
  for i = 1, GetNumBindings() do
    local _, _, first, second = GetBinding(i)
    add(first)
    add(second)
  end
  return keys
end

local function keyHeld(key)
  if not IsKeyDown then return false end
  local ok, down = pcall(IsKeyDown, string.match(key, "[^-]+$") or key)
  return ok and not ns.IsSecret(down) and down == true
end

local function bindMark(key)
  SetOverrideBindingClick(markButton, true, key, MARK_NAME, "LeftButton")
end

local bindReleased

local function retryHeld()
  if retryQueued then return end
  retryQueued = true
  C_Timer.After(HELD_RETRY, function()
    retryQueued = false
    bindReleased()
  end)
end

bindReleased = function()
  if not heldKeys then return end
  ns.Secure.Run("markHeld", function()
    if not heldKeys then return end
    local still = {}
    for _, key in ipairs(heldKeys) do
      if keyHeld(key) then still[#still + 1] = key else bindMark(key) end
    end
    heldKeys = #still > 0 and still or nil
    if heldKeys then retryHeld() end
  end)
end

local function applyMarkKeys()
  if not markButton then return end
  local wanted = ns.Group:NeedsMark() and ns.db.profile.markIcon or nil
  if wanted == armedMark then return end
  ns.Secure.Run("mark", function()
    ClearOverrideBindings(markButton)
    markButton:SetAttribute("macrotext", wanted and (MARK_MACRO .. wanted) or nil)
    local held = {}
    if wanted then
      for _, key in ipairs(markKeys()) do
        if keyHeld(key) then held[#held + 1] = key else bindMark(key) end
      end
    end
    heldKeys = #held > 0 and held or nil
    armedMark = wanted
    if heldKeys then retryHeld() end
  end)
end

local function buildMarkButton()
  local mark = CreateFrame("Button", MARK_NAME, UIParent, "SecureActionButtonTemplate")
  mark:SetSize(1, 1)
  mark:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
  mark:EnableMouse(false)
  mark:SetAttribute("type", "macro")
  mark:RegisterForClicks("AnyDown", "AnyUp")
  mark:HookScript("PostClick", function(_, _, down)
    if down then return end
    ns.Group:MarkSent()
    applyMarkKeys()
    ns.Changed()
  end)
  return mark
end

function CastButton:ApplyKey()
  if not owner then return end
  ns.Secure.Run("castKey", function()
    ClearOverrideBindings(owner)
    local key = ns.db.profile.castKey
    if key ~= "" and owner:IsShown() then
      SetOverrideBindingClick(owner, true, key, CAST_NAME, "LeftButton")
    end
  end)
end

function CastButton:Build(parent, width, height)
  owner = parent
  button = CreateFrame("Button", CAST_NAME, parent, "SecureActionButtonTemplate")
  button:SetSize(width, height)
  button:RegisterForClicks("AnyUp", "AnyDown")
  button:HookScript("PostClick", function(self, _, down)
    if down or self:GetAttribute("type") ~= "macro" then return end
    clicked()
  end)
  button.card = UI.Card(button, 8)
  button.glow = UI.Glow(button, GLOW_WIDTH, height - 2)
  button.glow:SetPoint("LEFT", 1, 0)
  button.glow:SetTexCoord(GLOW_CROP, 1, 0, 1)
  button.icon = UI.Icon(button, ICON_SIZE)
  button.icon:SetPoint("LEFT", ICON_LEFT, 0)
  button.title = UI.Title(button, 20, C.text)
  button.title:SetPoint("TOPLEFT", button.icon, "TOPRIGHT", TEXT_GAP, -3)
  button.sub = UI.Label(button, 13, C.soft)
  button.sub:SetPoint("BOTTOMLEFT", button.icon, "BOTTOMRIGHT", TEXT_GAP, 4)
  local key = CreateFrame("Frame", nil, button)
  key:SetSize(34, 28)
  key:SetPoint("RIGHT", -11, 0)
  button.key = UI.Card(key, 6, C.raised, C.rim)
  button.keyText = UI.Title(key, 14, C.text, "CENTER")
  button.keyText:SetPoint("CENTER", 0, 0)
  button.keyFrame = key
  UI.Round(button, 8, "HIGHLIGHT"):SetColor(C.white, 0.04)
  button.textRoom = width - ICON_SIZE - ICON_LEFT - TEXT_GAP
  markButton = buildMarkButton()
  return button
end

local function paidLine(portal)
  local names = {}
  for _, customer in ipairs(Customers:WithStatus("paid", portal.key)) do
    names[#names + 1] = Templates.FirstName(customer.name)
  end
  if ns.TipsOnly() then
    if #names == 1 then return string.format(L["%s is ready"], names[1]) end
    if #names == 2 then return string.format(L["%s and %s are ready"], names[1], names[2]) end
    if #names > 2 then return string.format(L["%s, %s and %d more are ready"], names[1], names[2], #names - 2) end
    return ""
  end
  if #names == 1 then return string.format(L["%s has paid"], names[1]) end
  if #names == 2 then return string.format(L["%s and %s have paid"], names[1], names[2]) end
  if #names > 2 then return string.format(L["%s, %s and %d more have paid"], names[1], names[2], #names - 2) end
  return ""
end

local function idleLine()
  local away = Customers:Away()
  if away then
    return string.format(L["%s waits in %s"], Templates.FirstName(away.name), away.zone or L["another zone"]),
      L["No Scroll of Liminal Passage in your bags"]
  end
  local owing = Customers:WithStatus("joined")[1]
  if owing and Customers:Owed(owing) > 0 then
    return L["Waiting for payment"],
      string.format(L["%s owes %s"], Templates.FirstName(owing.name), UI.Coins(Customers:Owed(owing)))
  end
  local invited = Customers:WithStatus("invited")[1]
  if invited then return string.format(L["Waiting for %s"], Templates.FirstName(invited.name)), L["Invite sent"] end
  if not ns.Session:IsOpen() and not ns.Demo:Active() then
    return L["Shop is closed"], L["Open it to answer requests"]
  end
  if not ns.Portals:Any() then return L["Food and water only"], L["You know no portal spell yet"] end
  if ns.TipsOnly() then return L["No portal due"], L["Lights up once someone joins"] end
  return L["No portal due"], L["Lights up once someone pays"]
end

local function look(icon, title, sub, tint)
  local faded = tint == nil
  button.icon:SetTexture(icon or UI.UNKNOWN_ICON)
  button.icon:SetDesaturated(faded)
  button.icon:SetAlpha(faded and 0.45 or 1)
  button.title:SetText(title)
  button.sub:SetText(sub)
  if faded then button.card.SetColors(C.card, C.line) else button.card.SetColors(C.card, tint, EDGE_ALPHA) end
  button.glow:SetShown(not faded)
  if not faded then UI.Tint(button.glow, tint, GLOW_ALPHA) end
  UI.Color(button.title, faded and C.soft or C.text)
  UI.Color(button.sub, faded and C.dim or C.soft)
  UI.Color(button.keyText, faded and C.dim or C.text)
end

local function showPortal(portal)
  look(ns.SpellIcon(portal.spell), portal.name, paidLine(portal), UI.TINTS[portal.key] or C.accent)
end

local function showPickup(customer)
  local where = customer.zone or L["another zone"]
  local title = string.format(L["Pick up %s"], Templates.FirstName(customer.name))
  if not ns.IsResting() then
    look(ns.ItemIcon(ns.LIMINAL_SCROLL), title, L["Rest in an inn or a city first"])
    return
  end
  local sub = string.format(L["%s, %d scrolls left"], where, ns.Pickup:Scrolls())
  if customer.restAsked then sub = string.format(L["%s, asked to go into the inn"], where) end
  look(ns.ItemIcon(ns.LIMINAL_SCROLL), title, sub, C.accent)
end

local function showHome(step, portal)
  local name = ns.Pickup:HomeName()
  if not name then
    look(nil, L["Go back to a city"], L["Ads and invites wait until then"])
  elseif step == "portal" then
    local open = ns.PortalByKey(ns.Pickup:Home())
    look(ns.SpellIcon(open.spell), L["Step into your portal"], string.format(L["It takes you home to %s"], name),
      UI.TINTS[open.key] or C.accent)
  elseif step == "teleport" then
    look(ns.SpellIcon(portal.teleport), L["Teleport home"], string.format(L["Back to %s"], name),
      UI.TINTS[portal.key] or C.accent)
  else
    look(portal and ns.SpellIcon(portal.teleport), string.format(L["Go back to %s"], name),
      portal and L["No Rune of Teleportation"] or L["You know no teleport there"])
  end
end

local function showMark()
  look(UI.RAID_MARK .. ns.db.profile.markIcon, L["Mark yourself"], L["Your next key press marks you"], C.gold)
end

local function showIdle()
  local first = ns.Portals:First()
  local title, sub = idleLine()
  look(first and ns.SpellIcon(first.spell), title, sub)
end

function CastButton:Refresh()
  if not button then return end
  local key = ns.db.profile.castKey
  button.keyFrame:SetShown(key ~= "")
  button.keyText:SetText(key)
  local room = button.textRoom - (key ~= "" and KEY_ROOM or NO_KEY_ROOM)
  button.title:SetWidth(room)
  button.sub:SetWidth(room)
  local portal = Customers:Next()
  local away = not portal and pickupTarget()
  local step, home
  if not portal and not away then step, home = homeStep() end
  if portal then
    showPortal(portal)
  elseif away then
    showPickup(away)
  elseif step then
    showHome(step, home)
  elseif ns.Group:NeedsMark() then
    showMark()
  else
    showIdle()
  end
  applyCast()
end

function CastButton:OnEnable()
  self:RegisterMessage(ns.CHANGED, applyMarkKeys)
end
