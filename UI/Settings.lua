local _, ns = ...

local L = ns.L
local UI = ns.UI

local Settings = {}
UI.Settings = Settings

Settings.MARK_NAMES = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }
Settings.RUNE_WARN_MAX = 100
Settings.RUNE_WARN_SOFT_MAX = 20
Settings.AD_EVERY_MAX = 3600
Settings.AD_EVERY_SOFT_MAX = 600

local function profile()
  return ns.db.profile
end

function Settings.Changed()
  ns.addon:SendMessage(ns.SETTINGS_CHANGED)
  ns.Changed()
end

function Settings.IsOn(entry)
  if entry.get then return entry.get() end
  return profile()[entry.key] == true
end

function Settings.Turn(entry, on)
  if entry.set then entry.set(on) else profile()[entry.key] = on end
  Settings.Changed()
end

function Settings.SetPrice(text)
  local copper = ns.Money.Parse(text)
  if not copper or copper <= 0 then return false end
  profile().price = copper
  return true
end

function Settings.SetKey(text)
  text = string.upper(string.gsub(text or "", "%s+", ""))
  profile().castKey = text == "NONE" and "" or text
  ns.CastButton:ApplyKey()
end

function Settings.SetRuneWarn(value)
  local amount = tonumber(value)
  if not amount or amount < 0 then return end
  profile().runeWarn = math.min(Settings.RUNE_WARN_MAX, math.floor(amount))
end

function Settings.SetAdEvery(value)
  local seconds = tonumber(value)
  if not seconds then return end
  profile().adEvery = math.max(ns.Ads.GAP_MIN, math.min(Settings.AD_EVERY_MAX, math.floor(seconds)))
end

function Settings.SetAdText(text)
  profile().adText = ns.Templates.IsBlank(text) and "" or text
end

function Settings.SetMark(index)
  profile().markIcon = (index - 1) % #Settings.MARK_NAMES + 1
end

function Settings.MarkName(index)
  return L[Settings.MARK_NAMES[index or profile().markIcon]]
end

function Settings.ChannelSummary()
  local names = {}
  for _, channel in ipairs(ns.Ads:Channels()) do
    if channel.on then names[#names + 1] = ns.Templates.ChannelBase(channel.name) end
  end
  return #names > 0 and table.concat(names, ", ") or L["None"]
end

function Settings.AdPreview()
  return UI.Colored(L["[Trade]"], UI.C.tradeTag) .. " " .. ns.Ads:Text()
end

function Settings.ResetEarnings()
  ns.Database.ResetStats()
  ns.Print(L["Earnings cleared."])
  Settings.Changed()
end

function Settings.ClearBlocked()
  ns.Database.ClearBlocked()
  ns.Print(L["Block list cleared."])
  Settings.Changed()
end

Settings.CUSTOMERS = {
  { key = "autoInvite", text = L["Answer whispers and invite"] },
  {
    key = "holdWhileOpen", text = L["Pause while a portal is open"],
    hint = L["No invites, ads or offers until it closes."],
  },
  { key = "readChannels", text = L["Watch Trade, General, say and yell"] },
  { key = "inviteChat", text = L["Invite people asking in chat"], hint = L["In Trade they get a whisper first."] },
  {
    key = "autoOffer", text = L["Whisper an offer to people asking in chat"],
    hint = L["Unasked whispers can get you reported."],
  },
  { key = "declineInvites", text = L["Decline group invites and invite them instead"] },
  {
    key = "retryBusy", text = L["Keep inviting people who are in a group"],
    hint = L["Off: they get one invite and a whisper to message you once they are free."],
  },
  { key = "thank", text = L["Whisper thanks and when the portal opens"] },
}

Settings.GROUP = {
  { key = "autoRaid", text = L["Turn the group into a raid when it is full"] },
  { key = "markSelf", text = L["Mark yourself once you have a group"] },
  { key = "autoKick", text = L["Remove done customers on your next key press"] },
  { key = "paidSound", text = L["Coin sound when someone has paid in full"] },
}

Settings.WINDOW = {
  {
    key = "minimapButton", text = L["Show the minimap button"],
    get = function() return not profile().minimap.hide end,
    set = function(on) profile().minimap.hide = not on end,
  },
}

Settings.MAGES = {
  {
    key = "sync", text = L["Work together with other PortalShop mages"],
    hint = L["Mages in the same city skip a customer one of them already has. Needs a hidden channel while open."],
    set = function(on)
      profile().sync = on
      ns.Sync:Apply()
    end,
  },
}

Settings.ADS = {
  { key = "adYell", text = L["Yell it too"], hint = L["Everyone around you hears it. Yell spam gets reported fast."] },
  { key = "autoAd", text = L["Repeat the ad on your next key press"] },
}
