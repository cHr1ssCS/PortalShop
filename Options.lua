local _, ns = ...

local WIDTH = 340
local PAD = 12
local INNER = WIDTH - PAD * 2

local panel
local refreshers = {}

local function caption(parent, text, y)
  local line = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  line:SetPoint("TOPLEFT", PAD, -y)
  line:SetTextColor(0.75, 0.78, 0.84)
  line:SetText(text)
  return line
end

local function input(parent, y, width, read, write)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetSize(width, 22)
  box:SetPoint("TOPRIGHT", -PAD, -y + 5)
  box:SetAutoFocus(false)
  box:SetFontObject("ChatFontNormal")
  box:SetTextInsets(6, 6, 0, 0)
  box:SetMaxLetters(220)
  local background = box:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints()
  background:SetColorTexture(1, 1, 1, 0.08)
  local function show()
    box:SetText(read())
    box:SetCursorPosition(0)
  end
  local function commit()
    write(box:GetText())
    show()
    ns.Changed()
  end
  box:SetScript("OnEnterPressed", function(self)
    commit()
    self:ClearFocus()
  end)
  box:SetScript("OnEditFocusLost", commit)
  box:SetScript("OnEscapePressed", function(self)
    show()
    self:ClearFocus()
  end)
  refreshers[#refreshers + 1] = show
  return box
end

local function toggle(parent, y, text, key)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(INNER, 20)
  button:SetPoint("TOPLEFT", PAD, -y)
  local box = button:CreateTexture(nil, "BACKGROUND")
  box:SetSize(14, 14)
  box:SetPoint("LEFT", 0, 0)
  local mark = button:CreateTexture(nil, "ARTWORK")
  mark:SetSize(6, 6)
  mark:SetPoint("CENTER", box, "CENTER")
  mark:SetColorTexture(1, 1, 1, 1)
  local line = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  line:SetPoint("LEFT", box, "RIGHT", 8, 0)
  line:SetText(text)
  local function show()
    local on = ns.db[key] == true
    if on then box:SetColorTexture(0.45, 0.72, 1, 1) else box:SetColorTexture(1, 1, 1, 0.08) end
    mark:SetShown(on)
    line:SetTextColor(on and 1 or 0.55, on and 1 or 0.58, on and 1 or 0.63)
  end
  button:SetScript("OnClick", function()
    ns.db[key] = not ns.db[key]
    show()
    ns.Changed()
  end)
  refreshers[#refreshers + 1] = show
  return button
end

local function build()
  panel = CreateFrame("Frame", "PortalShopOptions", PortalShopFrame)
  panel:SetFrameStrata("MEDIUM")
  panel:SetPoint("TOPLEFT", PortalShopFrame, "TOPRIGHT", 6, 0)
  panel:EnableMouse(true)
  local background = panel:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints()
  background:SetColorTexture(0.055, 0.062, 0.078, 0.95)

  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", PAD, -11)
  title:SetText("Options")
  title:SetTextColor(0.45, 0.72, 1)

  local y = 40
  caption(panel, "Price per portal", y)
  input(panel, y, 90, function() return ns.Coins(ns.db.price) end, function(text)
    local copper = ns.ParseCoins(text)
    if copper and copper > 0 then ns.db.price = copper end
  end)
  y = y + 28
  caption(panel, "Warn below this many runes", y)
  input(panel, y, 90, function() return tostring(ns.db.runeWarn) end, function(text)
    local amount = tonumber(text)
    if amount and amount >= 0 then ns.db.runeWarn = math.floor(amount) end
  end)
  y = y + 28
  caption(panel, "Key for the portal button", y)
  input(panel, y, 90, function() return ns.db.castKey end, function(text)
    text = string.upper(string.gsub(text, "%s+", ""))
    ns.db.castKey = text == "NONE" and "" or text
    ns.ApplyKey()
  end)
  y = y + 28
  caption(panel, "Seconds between ads (30 or more)", y)
  input(panel, y, 90, function() return tostring(ns.db.adEvery) end, function(text)
    local seconds = tonumber(text)
    if seconds then ns.db.adEvery = math.max(30, math.floor(seconds)) end
  end)
  y = y + 34

  local toggles = {
    { "autoInvite", "Answer whispers and invite by itself" },
    { "declineInvites", "Decline group invites and invite them instead" },
    { "readChannels", "Watch Trade, General, say and yell for requests" },
    { "autoOffer", "Whisper one offer to people asking in chat" },
    { "autoRaid", "Turn the group into a raid when it is full" },
    { "paidSound", "Play a coin sound when someone has paid in full" },
    { "thank", "Whisper a thank-you when the portal opens" },
    { "autoKick", "Remove done customers on your next key press" },
    { "adTrade", "Advertise in Trade" },
    { "adGeneral", "Advertise in General" },
    { "autoAd", "Repeat the ad on your next key press when due" },
  }
  for _, entry in ipairs(toggles) do
    toggle(panel, y, entry[2], entry[1])
    y = y + 22
  end
  y = y + 10

  caption(panel, "Own ad line - leave empty for the built-in ones", y)
  y = y + 16
  caption(panel, "Fills in {cities}, {price} and {where}", y):SetTextColor(0.5, 0.53, 0.58)
  y = y + 18
  local preview
  local ad = input(panel, y, INNER, function() return ns.db.adText end, function(text)
    ns.db.adText = string.gsub(text, "%s+", "") == "" and "" or text
    if preview then preview:SetText(ns.Shop.AdText()) end
  end)
  ad:ClearAllPoints()
  ad:SetPoint("TOPLEFT", PAD, -y)
  y = y + 28
  preview = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  preview:SetPoint("TOPLEFT", PAD, -y)
  preview:SetWidth(INNER)
  preview:SetJustifyH("LEFT")
  preview:SetTextColor(0.5, 0.53, 0.58)
  refreshers[#refreshers + 1] = function() preview:SetText(ns.Shop.AdText()) end
  y = y + 46

  local reset = ns.FlatButton(panel, "Reset earnings", (INNER - 6) / 2, 24)
  reset:SetPoint("TOPLEFT", PAD, -y)
  reset:SetScript("OnClick", function()
    if not IsShiftKeyDown() then
      ns.Print("Shift-click Reset earnings to clear all earnings.")
      return
    end
    ns.ResetStats()
    ns.Print("Earnings cleared.")
    ns.Changed()
  end)
  local unblock = ns.FlatButton(panel, "Clear block list", (INNER - 6) / 2, 24)
  unblock:SetPoint("TOPRIGHT", -PAD, -y)
  unblock:SetScript("OnClick", function()
    if not IsShiftKeyDown() then
      ns.Print("Shift-click Clear block list to unblock everyone.")
      return
    end
    ns.db.blocked = {}
    ns.Print("Block list cleared.")
  end)
  y = y + 24 + PAD

  panel:SetSize(WIDTH, y)
  panel:Hide()
end

function ns.ToggleOptions()
  if not panel then build() end
  if panel:IsShown() then
    panel:Hide()
    return
  end
  for _, show in ipairs(refreshers) do show() end
  panel:Show()
end
