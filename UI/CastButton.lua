local _, ns = ...

local L = ns.L
local UI = ns.UI
local C = UI.C
local Customers, Templates = ns.Customers, ns.Templates

local CastButton = ns.addon:NewModule("CastButton", "AceEvent-3.0")
ns.CastButton = CastButton

local ICON_SIZE = 54
local ICON_LEFT = 13
local TEXT_GAP = 14
local KEY_ROOM = 62
local NO_KEY_ROOM = 14
local CAST_NAME = "PortalShopCastButton"
local MARK_NAME = "PortalShopMarkButton"
local MARK_MACRO = "/tm [@player] "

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
local appliedCast, armedMark

local function markMacro()
  return MARK_MACRO .. ns.db.profile.markIcon
end

local function castAction()
  local portal = Customers:Next()
  local spell = portal and not ns.Demo:Active() and portal.spellName or nil
  if not ns.Group:NeedsMark() then return spell and "spell" or nil, spell, nil end
  local macro = markMacro()
  if spell then macro = macro .. "\n/cast " .. spell end
  return "macro", nil, macro
end

local function applyCast()
  local kind, spell, macro = castAction()
  local wanted = tostring(kind) .. "|" .. tostring(spell) .. "|" .. tostring(macro)
  if wanted == appliedCast then return end
  ns.Secure.Run("cast", function()
    button:SetAttribute("type", kind)
    button:SetAttribute("spell", spell)
    button:SetAttribute("macrotext", macro)
    appliedCast = wanted
  end)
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
  local wanted = ns.Group:NeedsMark() and ns.db.profile.markIcon or nil
  if wanted == armedMark then return end
  ns.Secure.Run("mark", function()
    ClearOverrideBindings(markButton)
    markButton:SetAttribute("macrotext", wanted and (MARK_MACRO .. wanted) or nil)
    if wanted then
      for _, key in ipairs(markKeys()) do
        SetOverrideBindingClick(markButton, true, key, MARK_NAME, "LeftButton")
      end
    end
    armedMark = wanted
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
  button:HookScript("PostClick", function(clicked, _, down)
    if down or clicked:GetAttribute("type") ~= "macro" then return end
    ns.Group:MarkSent()
    ns.Changed()
  end)
  button.bg = UI.Round(button, 10)
  button.icon = UI.Icon(button, ICON_SIZE)
  button.icon:SetPoint("LEFT", ICON_LEFT, 0)
  button.title = UI.Title(button, 24, C.text)
  button.title:SetPoint("TOPLEFT", button.icon, "TOPRIGHT", TEXT_GAP, -5)
  button.sub = UI.Label(button, 15, C.soft)
  button.sub:SetPoint("BOTTOMLEFT", button.icon, "BOTTOMRIGHT", TEXT_GAP, 6)
  local key = CreateFrame("Frame", nil, button)
  key:SetSize(38, 32)
  key:SetPoint("RIGHT", -13, 0)
  button.keyBg = UI.Round(key, 8, "ARTWORK")
  button.keyText = UI.Title(key, 16, C.text, "CENTER")
  button.keyText:SetPoint("CENTER", 0, 0)
  UI.Round(button, 10, "HIGHLIGHT"):SetColor(C.white, 0.05)
  button.textRoom = width - ICON_SIZE - ICON_LEFT - TEXT_GAP
  markButton = buildMarkButton()
  return button
end

local function paidLine(portal)
  local names = {}
  for _, customer in ipairs(Customers:WithStatus("paid", portal.key)) do
    names[#names + 1] = Templates.FirstName(customer.name)
  end
  if #names == 1 then return string.format(L["%s has paid"], names[1]) end
  if #names == 2 then return string.format(L["%s and %s have paid"], names[1], names[2]) end
  if #names > 2 then return string.format(L["%s, %s and %d more have paid"], names[1], names[2], #names - 2) end
  return ""
end

local function idleLine()
  local owing = Customers:WithStatus("joined")[1]
  if owing then
    return L["Waiting for payment"],
      string.format(L["%s owes %s"], Templates.FirstName(owing.name), UI.Coins(Customers:Owed(owing)))
  end
  local invited = Customers:WithStatus("invited")[1]
  if invited then return string.format(L["Waiting for %s"], Templates.FirstName(invited.name)), L["Invite sent"] end
  if not ns.Session:IsOpen() and not ns.Demo:Active() then
    return L["Shop is closed"], L["Open it to answer requests"]
  end
  return L["No portal due"], L["Lights up once someone pays"]
end

local function look(icon, title, sub, colors)
  button.icon:SetTexture(icon or UI.UNKNOWN_ICON)
  button.icon:SetDesaturated(colors.faded == true)
  button.icon:SetAlpha(colors.faded and 0.35 or 1)
  button.title:SetText(title)
  button.sub:SetText(sub)
  button.bg:SetColor(colors.bg)
  button.keyBg:SetColor(colors.keyBg)
  UI.Color(button.title, colors.title)
  UI.Color(button.sub, colors.sub)
  UI.Color(button.keyText, colors.key)
end

local function showPortal(portal)
  local tint = UI.TINTS[portal.key] or C.accent
  look(ns.SpellIcon(portal.spell), portal.name, paidLine(portal), {
    bg = UI.Shade(tint, 0.24),
    keyBg = UI.Shade(tint, 0.12),
    title = UI.Lighten(tint, 0.9),
    sub = UI.Lighten(tint, 0.6),
    key = UI.Lighten(tint, 0.75),
  })
end

local function showMark()
  look(UI.RAID_MARK .. ns.db.profile.markIcon, L["Mark yourself"], L["Your next key press marks you"], {
    bg = C.surface, keyBg = C.raised, title = C.text, sub = C.soft, key = C.text,
  })
end

local function showIdle()
  local first = ns.Portals:First()
  local title, sub = idleLine()
  look(first and ns.SpellIcon(first.spell), title, sub, {
    faded = true, bg = C.sunk, keyBg = C.surface, title = C.soft, sub = C.dim, key = C.dim,
  })
end

function CastButton:Refresh()
  if not button then return end
  local key = ns.db.profile.castKey
  button.keyBg:SetShown(key ~= "")
  button.keyText:SetShown(key ~= "")
  button.keyText:SetText(key)
  local room = button.textRoom - (key ~= "" and KEY_ROOM or NO_KEY_ROOM)
  button.title:SetWidth(room)
  button.sub:SetWidth(room)
  local portal = Customers:Next()
  if portal then
    showPortal(portal)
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
