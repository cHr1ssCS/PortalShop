local _, ns = ...

local UI = ns.UI
local C = UI.C

local WIDTH = 380
local PAD = 14
local INNER = WIDTH - PAD * 2
local FIELD_HEIGHT = 30
local SWITCH_HEIGHT = 30
local PREVIEW_HEIGHT = 74

local panel
local refreshers = {}

local function heading(parent, text, y)
  local line = UI.Title(parent, 15, C.dim)
  line:SetPoint("TOPLEFT", PAD, -y)
  line:SetText(text)
  return line
end

local function caption(parent, text, x, y, color)
  local line = UI.Label(parent, 13, color or C.dim)
  line:SetPoint("TOPLEFT", x, -y)
  line:SetText(text)
  return line
end

local function input(parent, x, y, width, read, write, color)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetSize(width, FIELD_HEIGHT)
  box:SetPoint("TOPLEFT", x, -y)
  box:SetAutoFocus(false)
  box:SetFontObject("ChatFontNormal")
  box:SetFont(UI.BODY_FONT, 15, "")
  box:SetTextColor((color or C.text)[1], (color or C.text)[2], (color or C.text)[3])
  box:SetTextInsets(10, 10, 0, 0)
  box:SetMaxLetters(220)
  local ring = UI.Round(box, 8, "BACKGROUND", -2, -1)
  ring:SetColor(C.accent, 0)
  local background = UI.Round(box, 7, "BACKGROUND", -1)
  background:SetColor(C.surface)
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
  box:SetScript("OnEditFocusGained", function() ring:SetColor(C.accent, 0.8) end)
  box:SetScript("OnEditFocusLost", function()
    ring:SetColor(C.accent, 0)
    commit()
  end)
  box:SetScript("OnEscapePressed", function(self)
    show()
    self:ClearFocus()
  end)
  refreshers[#refreshers + 1] = show
  return box
end

local function switch(parent, y, text, key, hint, extra)
  local height = hint and 46 or SWITCH_HEIGHT
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(INNER + 12, height)
  button:SetPoint("TOPLEFT", PAD - 6, -y)
  button.bg = UI.Round(button, 8)
  UI.Hover(button, button.bg, C.surface, C.surface, 0, 1)
  local holder = CreateFrame("Frame", nil, button)
  holder:SetSize(36, 20)
  holder:SetPoint("TOPRIGHT", -8, -(SWITCH_HEIGHT - 20) / 2)
  local track = UI.Round(holder, 10, "ARTWORK")
  local knob = UI.Dot(holder, 14, "OVERLAY")
  local line = UI.Label(button, 14, C.text)
  line:SetPoint("TOPLEFT", 6, -8)
  line:SetText(text)
  if hint then
    local note = UI.Label(button, 13, C.dim)
    note:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -4)
    note:SetText(hint)
  end
  local function show()
    local on = ns.db[key] == true
    knob:ClearAllPoints()
    if on then
      track:SetColor({ 0.2, 0.45, 0.8 })
      knob:SetVertexColor(1, 1, 1)
      knob:SetPoint("RIGHT", holder, "RIGHT", -3, 0)
      UI.Color(line, C.text)
    else
      track:SetColor(C.raised)
      knob:SetVertexColor(C.dim[1], C.dim[2], C.dim[3])
      knob:SetPoint("LEFT", holder, "LEFT", 3, 0)
      UI.Color(line, C.soft)
    end
  end
  button:SetScript("OnClick", function()
    ns.db[key] = not ns.db[key]
    show()
    ns.Changed()
  end)
  refreshers[#refreshers + 1] = show
  if extra then extra(button, holder) end
  return height
end

local function section(parent, y, title, entries)
  heading(parent, title, y)
  y = y + 24
  for _, entry in ipairs(entries) do
    y = y + switch(parent, y, entry[2], entry[1], entry[3], entry[4])
  end
  return y + 12
end

local MARK_ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local MARKS = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }

local function markPicker(button, holder)
  local picker = CreateFrame("Button", "PortalShopMarkPicker", button)
  picker:SetSize(22, 22)
  picker:SetPoint("RIGHT", holder, "LEFT", -10, 0)
  picker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local icon = picker:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  local function show()
    icon:SetTexture(MARK_ICON .. ns.db.markIcon)
    icon:SetAlpha(ns.db.markSelf and 1 or 0.4)
  end
  picker:SetScript("OnClick", function(_, mouse)
    local step = mouse == "RightButton" and -2 or 0
    ns.db.markIcon = (ns.db.markIcon + step) % #MARKS + 1
    show()
    ns.Changed()
  end)
  picker:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(MARKS[ns.db.markIcon], 1, 1, 1)
    GameTooltip:AddLine("Click for the next icon, right-click for the one before.", 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end)
  picker:SetScript("OnLeave", function() GameTooltip:Hide() end)
  button:HookScript("OnClick", show)
  refreshers[#refreshers + 1] = show
end

local function build()
  panel = CreateFrame("Frame", "PortalShopOptions", PortalShopFrame)
  panel:SetFrameStrata("MEDIUM")
  panel:SetPoint("TOPLEFT", PortalShopFrame, "TOPRIGHT", 8, 0)
  panel:EnableMouse(true)
  UI.Window(panel)

  local title = UI.Title(panel, 18, C.text)
  title:SetPoint("TOPLEFT", PAD + 2, -15)
  title:SetText("Options")
  local close = UI.Close(panel, function() panel:Hide() end)
  close:SetPoint("TOPRIGHT", -8, -9)

  local y = 44
  local third = math.floor((INNER - 16) / 3)
  caption(panel, "Price", PAD, y)
  caption(panel, "Portal key", PAD + third + 8, y)
  caption(panel, "Warn at runes", PAD + (third + 8) * 2, y)
  y = y + 18
  input(panel, PAD, y, third, function() return ns.Coins(ns.db.price) end, function(text)
    local copper = ns.ParseCoins(text)
    if copper and copper > 0 then ns.db.price = copper end
  end, C.gold)
  input(panel, PAD + third + 8, y, third, function() return ns.db.castKey end, function(text)
    text = string.upper(string.gsub(text, "%s+", ""))
    ns.db.castKey = text == "NONE" and "" or text
    ns.ApplyKey()
  end)
  input(panel, PAD + (third + 8) * 2, y, third, function() return tostring(ns.db.runeWarn) end, function(text)
    local amount = tonumber(text)
    if amount and amount >= 0 then ns.db.runeWarn = math.floor(amount) end
  end)
  y = y + FIELD_HEIGHT + 20

  y = section(panel, y, "Customers", {
    { "autoInvite", "Answer whispers and invite" },
    { "holdWhileOpen", "Pause while a portal is open", "No invites, ads or offers until it closes." },
    { "readChannels", "Watch Trade, General, say and yell" },
    { "inviteChat", "Invite people asking in chat", "In Trade they get a whisper first." },
    { "autoOffer", "Whisper an offer to people asking in chat", "Unasked whispers can get you reported." },
    { "declineInvites", "Decline group invites and invite them instead" },
    { "thank", "Whisper thanks and when the portal opens" },
  })
  y = section(panel, y, "Group", {
    { "autoRaid", "Turn the group into a raid when it is full" },
    { "markSelf", "Mark yourself once you have a group", nil, markPicker },
    { "autoKick", "Remove done customers on your next key press" },
    { "paidSound", "Coin sound when someone has paid in full" },
  })
  y = section(panel, y, "Window", {
    { "minimapIcon", "Show the minimap button" },
  })
  y = section(panel, y, "Ads", {
    { "adTrade", "Post in Trade" },
    { "adServices", "Post in Trade (Services)" },
    { "adGeneral", "Post in General" },
    { "adYell", "Yell it too", "Everyone around you hears it. Yell spam gets reported fast." },
    { "autoAd", "Repeat the ad on your next key press" },
  })
  y = y - 12

  local gapLabel = UI.Label(panel, 14, C.text)
  gapLabel:SetPoint("TOPLEFT", PAD, -(y + 8))
  gapLabel:SetText("Seconds between ads")
  input(panel, PAD + INNER - 64, y + 1, 64, function() return tostring(ns.db.adEvery) end, function(text)
    local seconds = tonumber(text)
    if seconds then ns.db.adEvery = math.max(30, math.floor(seconds)) end
  end)
  y = y + FIELD_HEIGHT + 16

  caption(panel, "Your own ad line", PAD, y, C.text)
  y = y + 20
  local preview
  input(panel, PAD, y, INNER, function() return ns.db.adText end, function(text)
    ns.db.adText = string.gsub(text, "%s+", "") == "" and "" or text
    if preview then preview:SetText(UI.Hex({ 1, 0.75, 0.63 }) .. "[Trade]|r " .. ns.Shop.AdText()) end
  end)
  y = y + FIELD_HEIGHT + 6
  local hint = caption(panel, "Leave empty for the built-in lines. {cities}, {price} and {where} are filled in.", PAD, y)
  hint:SetWidth(INNER)
  hint:SetWordWrap(true)
  y = y + 40

  local box = CreateFrame("Frame", nil, panel)
  box:SetSize(INNER, PREVIEW_HEIGHT)
  box:SetPoint("TOPLEFT", PAD, -y)
  UI.Round(box, 8):SetColor(C.surface)
  local boxTitle = UI.Label(box, 13, C.dim)
  boxTitle:SetPoint("TOPLEFT", 12, -10)
  boxTitle:SetText("Next ad")
  preview = UI.Label(box, 14, C.text)
  preview:SetPoint("TOPLEFT", boxTitle, "BOTTOMLEFT", 0, -6)
  preview:SetWidth(INNER - 24)
  preview:SetWordWrap(true)
  refreshers[#refreshers + 1] = function()
    preview:SetText(UI.Hex({ 1, 0.75, 0.63 }) .. "[Trade]|r " .. ns.Shop.AdText())
  end
  y = y + PREVIEW_HEIGHT + 16

  local half = (INNER - 8) / 2
  local reset = UI.Button(panel, "Reset earnings", half, 30, C.surface, C.bad)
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
  UI.Tooltip(reset, "Reset earnings", "Shift-click to clear all earnings.")
  local unblock = UI.Button(panel, "Clear block list", half, 30, C.surface, C.soft)
  unblock:SetPoint("TOPRIGHT", -PAD, -y)
  unblock:SetScript("OnClick", function()
    if not IsShiftKeyDown() then
      ns.Print("Shift-click Clear block list to unblock everyone.")
      return
    end
    ns.db.blocked = {}
    ns.Print("Block list cleared.")
  end)
  UI.Tooltip(unblock, "Clear block list", "Shift-click to unblock everyone.")
  y = y + 30 + PAD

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
