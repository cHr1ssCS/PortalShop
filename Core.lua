local ADDON, ns = ...

ns.RUNE_ITEM = 17032
ns.FOREVER = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
ns.open = false

local KEEP_SALES_DAYS = 400

local DEFAULTS = {
  price = 4000,
  autoInvite = true,
  readChannels = true,
  inviteChat = true,
  autoOffer = false,
  holdWhileOpen = false,
  autoRaid = true,
  markSelf = false,
  markIcon = 1,
  thank = true,
  autoKick = true,
  adTrade = true,
  adServices = true,
  adGeneral = false,
  adYell = false,
  autoAd = true,
  declineInvites = true,
  paidSound = true,
  adEvery = 60,
  adText = "",
  runeWarn = 5,
  castKey = "",
  shown = true,
  minimapIcon = true,
}

local handlers = {}
local events = CreateFrame("Frame")

function ns.On(event, handler)
  local list = handlers[event]
  if not list then
    list = {}
    handlers[event] = list
    pcall(events.RegisterEvent, events, event)
  end
  list[#list + 1] = handler
end

events:SetScript("OnEvent", function(_, event, ...)
  local list = handlers[event]
  if not list then return end
  for i = 1, #list do list[i](...) end
end)

function ns.IsSecret(value)
  if type(issecretvalue) ~= "function" then return false end
  local ok, secret = pcall(issecretvalue, value)
  return ok and secret == true
end

function ns.Text(value)
  if ns.IsSecret(value) or type(value) ~= "string" or value == "" then return nil end
  return value
end

function ns.Number(value)
  if ns.IsSecret(value) or type(value) ~= "number" then return nil end
  return value
end

function ns.PlayCoins()
  pcall(PlaySoundFile, "Interface\\AddOns\\PortalShop\\media\\coin.ogg", "Master")
end

function ns.PlayAlert()
  local kit = (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081
  pcall(PlaySound, kit, "Master")
end

function ns.Print(message)
  DEFAULT_CHAT_FRAME:AddMessage("|cff73b8ffPortalShop|r " .. message)
end

local function surnameSeparator()
  local consts = Constants and Constants.CharacterNameSeparatorConsts
  local separator = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR
  if type(separator) == "string" and separator ~= "" then return separator end
  return " "
end

function ns.UnitFullName(unit)
  local first, second = UnitName(unit)
  first, second = ns.Text(first), ns.Text(second)
  if not first then return nil end
  if not second then return first end
  if ns.FOREVER then return first .. surnameSeparator() .. second end
  return first .. "-" .. second
end

function ns.Key(name)
  local realm = GetNormalizedRealmName and GetNormalizedRealmName()
  if not ns.FOREVER and type(realm) == "string" and realm ~= "" then
    local suffix = "-" .. realm
    if #name > #suffix and string.sub(name, -#suffix) == suffix then
      name = string.sub(name, 1, -#suffix - 1)
    end
  end
  return string.lower(name)
end

function ns.SpellKnown(spell)
  if C_SpellBook and C_SpellBook.IsSpellKnown then
    local ok, known = pcall(C_SpellBook.IsSpellKnown, spell)
    if ok and not ns.IsSecret(known) then return known == true end
  end
  if IsPlayerSpell then return IsPlayerSpell(spell) == true end
  if IsSpellKnown then return IsSpellKnown(spell) == true end
  return false
end

function ns.SpellName(spell)
  if C_Spell and C_Spell.GetSpellName then return ns.Text(C_Spell.GetSpellName(spell)) end
  if GetSpellInfo then return ns.Text((GetSpellInfo(spell))) end
  return nil
end

function ns.SpellIcon(spell)
  if C_Spell and C_Spell.GetSpellTexture then return (C_Spell.GetSpellTexture(spell)) end
  if GetSpellTexture then return (GetSpellTexture(spell)) end
  return nil
end

function ns.ClassOf(guid)
  if not GetPlayerInfoByGUID or ns.IsSecret(guid) or type(guid) ~= "string" or guid == "" then return nil end
  local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
  return ok and ns.Text(class) or nil
end

function ns.RuneCount()
  local count = (C_Item and C_Item.GetItemCount) or GetItemCount
  if not count then return 0 end
  local ok, amount = pcall(count, ns.RUNE_ITEM)
  return ok and ns.Number(amount) or 0
end

function ns.RunesFree()
  local usable = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
  local portal = ns.Shop and ns.Shop.offered[1]
  if not usable or not portal then return false end
  local ok, ready, noMana = pcall(usable, portal.spell)
  if not ok or ns.IsSecret(ready) or ns.IsSecret(noMana) then return false end
  return ready == true or noMana == true
end

function ns.CanPort()
  return ns.RuneCount() > 0 or ns.RunesFree()
end

local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
local outbox, pumping = {}, false

local function pump()
  if not ns.open then outbox = {} end
  local item = table.remove(outbox, 1)
  if not item then
    pumping = false
    return
  end
  pcall(send, item.text, "WHISPER", nil, item.to)
  C_Timer.After(1.2, pump)
end

function ns.Whisper(to, text)
  if not ns.open then return end
  outbox[#outbox + 1] = { to = to, text = text }
  if pumping then return end
  pumping = true
  pump()
end

function ns.SendChannel(text, channel)
  return pcall(send, text, "CHANNEL", nil, channel)
end

function ns.Yell(text)
  return pcall(send, text, "YELL")
end

function ns.GroupUnits()
  local units = {}
  if not IsInGroup() then return units end
  if IsInRaid() then
    for i = 1, 40 do
      local unit = "raid" .. i
      if UnitExists(unit) then
        local own = UnitIsUnit(unit, "player")
        if ns.IsSecret(own) or not own then units[#units + 1] = unit end
      end
    end
  else
    for i = 1, 4 do
      local unit = "party" .. i
      if UnitExists(unit) then units[#units + 1] = unit end
    end
  end
  return units
end

local dirty = false

function ns.Changed()
  if dirty then return end
  dirty = true
  C_Timer.After(0, function()
    dirty = false
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshEarnings then ns.RefreshEarnings() end
    if ns.ApplyMinimap then ns.ApplyMinimap() end
  end)
end

function ns.DayKey(stamp)
  return date("%Y-%m-%d", stamp)
end

function ns.Today()
  local stats = ns.db.stats
  local key = ns.DayKey()
  local day = stats.days[key]
  if not day then
    day = { gold = 0, count = 0, tips = 0, open = 0, sales = {} }
    stats.days[key] = day
  end
  return day
end

function ns.ResetStats()
  ns.db.stats = { total = 0, tips = 0, count = 0, days = {}, cities = {} }
end

local function pruneSales()
  local cutoff = ns.DayKey(time() - KEEP_SALES_DAYS * 86400)
  for key, day in pairs(ns.db.stats.days) do
    if key < cutoff then day.sales = nil end
  end
end

ns.On("ADDON_LOADED", function(name)
  if name ~= ADDON then return end
  PortalShopDB = PortalShopDB or {}
  ns.db = PortalShopDB
  for key, value in pairs(DEFAULTS) do
    if ns.db[key] == nil then ns.db[key] = value end
  end
  ns.db.adChannels = ns.db.adChannels or {}
  ns.db.blocked = ns.db.blocked or {}
  ns.db.log = ns.db.log or {}
  if not ns.db.stats then ns.ResetStats() end
  pruneSales()
end)

ns.On("PLAYER_LOGIN", function()
  local own = ns.UnitFullName("player")
  ns.playerKey = own and ns.Key(own) or ""
  ns.Shop.RefreshPortals()
  ns.BuildUI()
end)
