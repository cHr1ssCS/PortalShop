local _, ns = ...

local CITY_MAP_TYPE = 3
local CHAT_PREFIX = "|cff73b8ffPortalShop|r "
local COIN_SOUND = ns.MEDIA .. "media\\coin.ogg"
local ALERT_SOUND = 3081

local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage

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

function ns.Print(message)
  DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. message)
end

function ns.PlayCoins()
  pcall(PlaySoundFile, COIN_SOUND, "Master")
end

function ns.PlayAlert()
  local kit = (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or ALERT_SOUND
  pcall(PlaySound, kit, "Master")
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
  local realm = GetNormalizedRealmName()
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

function ns.SpellReady(spell)
  local usable = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
  if not usable or not spell then return false end
  local ok, ready, noMana = pcall(usable, spell)
  if not ok or ns.IsSecret(ready) or ns.IsSecret(noMana) then return false end
  return ready == true or noMana == true
end

function ns.ClassOf(guid)
  if not GetPlayerInfoByGUID or ns.IsSecret(guid) or type(guid) ~= "string" or guid == "" then return nil end
  local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
  return ok and ns.Text(class) or nil
end

function ns.IsNearby(guid)
  if not UnitTokenFromGUID or ns.IsSecret(guid) or type(guid) ~= "string" or guid == "" then return false end
  local ok, unit = pcall(UnitTokenFromGUID, guid)
  return ok and ns.Text(unit) ~= nil
end

function ns.RuneCount()
  local count = (C_Item and C_Item.GetItemCount) or GetItemCount
  if not count then return 0 end
  local ok, amount = pcall(count, ns.RUNE_ITEM)
  return ok and ns.Number(amount) or 0
end

function ns.Zone()
  return ns.Text(GetRealZoneText())
end

function ns.CityOf(unit)
  if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetMapInfo then return nil end
  local ok, id = pcall(C_Map.GetBestMapForUnit, unit)
  id = ok and ns.Number(id) or nil
  local info = id and C_Map.GetMapInfo(id)
  while info and ns.Number(info.mapType) and info.mapType > CITY_MAP_TYPE
    and ns.Number(info.parentMapID) and info.parentMapID > 0 do
    id = info.parentMapID
    info = C_Map.GetMapInfo(id)
  end
  if not info then return nil end
  return id, ns.Text(info.name)
end

local function mapPoint(map, unit)
  local position = C_Map.GetPlayerMapPosition(map, unit)
  if not position then return nil end
  return position:GetXY()
end

function ns.OnMap(map, unit)
  if not map or not C_Map or not C_Map.GetPlayerMapPosition then return false end
  local ok, x, y = pcall(mapPoint, map, unit)
  if not ok then return false end
  x, y = ns.Number(x), ns.Number(y)
  return x ~= nil and y ~= nil and x >= 0 and x <= 1 and y >= 0 and y <= 1
end

function ns.CanSee(unit)
  local ok, visible = pcall(UnitIsVisible, unit)
  return ok and not ns.IsSecret(visible) and visible == true
end

function ns.GroupUnits()
  local units = {}
  if not IsInGroup() then return units end
  if IsInRaid() then
    for i = 1, MAX_RAID_MEMBERS or 40 do
      local unit = "raid" .. i
      if UnitExists(unit) then
        local own = UnitIsUnit(unit, "player")
        if ns.IsSecret(own) or not own then units[#units + 1] = unit end
      end
    end
  else
    for i = 1, MAX_PARTY_MEMBERS or 4 do
      local unit = "party" .. i
      if UnitExists(unit) then units[#units + 1] = unit end
    end
  end
  return units
end

function ns.IsLeader()
  return UnitIsGroupLeader("player") == true
end

function ns.CanMark()
  if not IsInRaid() then return true end
  return ns.IsLeader() or UnitIsGroupAssistant("player") == true
end

function ns.SendWhisper(text, to)
  return pcall(send, text, "WHISPER", nil, to)
end

function ns.SendChannel(text, channel)
  return pcall(send, text, "CHANNEL", nil, channel)
end

function ns.Yell(text)
  return pcall(send, text, "YELL")
end

function ns.AddonVersion()
  local read = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if not read then return "?" end
  local ok, value = pcall(read, ns.NAME, "Version")
  return ok and ns.Text(value) or "?"
end

function ns.IsDevBuild()
  return string.find(ns.AddonVersion(), "@", 1, true) ~= nil
end

local inviteUnit = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
local uninviteUnit = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
local convertToRaid = (C_PartyInfo and C_PartyInfo.ConvertToRaid) or ConvertToRaid

function ns.Invite(name)
  pcall(inviteUnit, name)
end

function ns.Uninvite(name)
  pcall(uninviteUnit, name)
end

function ns.MakeRaid()
  pcall(convertToRaid)
end

function ns.DeclineInvite()
  pcall(DeclineGroup)
  pcall(StaticPopup_Hide, "PARTY_INVITE")
end

function ns.RaidMark(unit)
  local mark = GetRaidTargetIndex(unit)
  if ns.IsSecret(mark) then return nil, false end
  return mark, true
end

function ns.InChannel(id)
  local ok, number = pcall(GetChannelName, id)
  return not ok or ns.IsSecret(number) or (tonumber(number) or 0) > 0
end

function ns.TradeMoney()
  local okTarget, offered = pcall(GetTargetTradeMoney)
  local okPlayer, given = pcall(GetPlayerTradeMoney)
  return okTarget and ns.Number(offered) or nil, okPlayer and ns.Number(given) or nil
end

function ns.ChannelId(name)
  local ok, id = pcall(GetChannelName, name)
  id = ok and ns.Number(id) or nil
  return id and id > 0 and id or nil
end

function ns.HideChannel(name)
  for i = 1, NUM_CHAT_WINDOWS or 10 do
    local frame = _G["ChatFrame" .. i]
    if frame then pcall(ChatFrame_RemoveChannel, frame, name) end
  end
end

function ns.JoinHiddenChannel(name)
  local ok = pcall(JoinTemporaryChannel, name)
  if ok then ns.HideChannel(name) end
  return ok
end

function ns.LeaveChannel(name)
  pcall(LeaveChannelByName, name)
end

function ns.InGuild()
  return IsInGuild() == true
end

function ns.AddChatFilter(event, filter)
  pcall(ChatFrame_AddMessageEventFilter, event, filter)
end
