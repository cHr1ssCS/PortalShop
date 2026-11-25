local _, ns = ...

local UI = ns.UI
local C = UI.C

local WIDTH = 740
local PAD = 14
local GAP = 16
local COLUMN = (WIDTH - PAD * 2 - GAP) / 2
local LEFT = PAD
local RIGHT = PAD + COLUMN + GAP
local SIDE_GAP = 8
local FIELD_HEIGHT = 30
local SWITCH_HEIGHT = 30
local PREVIEW_HEIGHT = 74

local panel
local refreshers = {}

local function heading(parent, text, x, y)
  local line = UI.Title(parent, 15, C.dim)
  line:SetPoint("TOPLEFT", x, -y)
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

local function toggle(parent, width, text, hint, name)
  local button = CreateFrame("Button", name, parent)
  button:SetSize(width, SWITCH_HEIGHT)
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
    local info = UI.Dot(button, 15, "ARTWORK")
    info:SetPoint("LEFT", line, "RIGHT", 6, 0)
    info:SetVertexColor(C.raised[1], C.raised[2], C.raised[3])
    local mark = UI.Title(button, 11, C.dim)
    mark:SetPoint("CENTER", info, "CENTER", 0, 0)
    mark:SetText("i")
    UI.Tooltip(button, text, hint)
  end
  local function set(on, faded)
    knob:ClearAllPoints()
    if on then
      track:SetColor({ 0.2, 0.45, 0.8 })
      knob:SetVertexColor(1, 1, 1)
      knob:SetPoint("RIGHT", holder, "RIGHT", -3, 0)
    else
      track:SetColor(C.raised)
      knob:SetVertexColor(C.dim[1], C.dim[2], C.dim[3])
      knob:SetPoint("LEFT", holder, "LEFT", 3, 0)
    end
    UI.Color(line, faded and C.faint or on and C.text or C.soft)
  end
  button.holder, button.line = holder, line
  return button, set
end

local function switch(parent, x, y, text, key, hint, extra)
  local button, set = toggle(parent, COLUMN + 12, text, hint)
  button:SetPoint("TOPLEFT", x - 6, -y)
  local function show() set(ns.db[key] == true) end
  button:SetScript("OnClick", function()
    ns.db[key] = not ns.db[key]
    show()
    ns.Changed()
  end)
  refreshers[#refreshers + 1] = show
  if extra then extra(button, button.holder) end
  return SWITCH_HEIGHT
end

local PICKER_WIDTH = COLUMN + 28
local picker, pickerRows, pickerEmpty
local summaryShown = {}

local function shortName(name)
  return string.match(name, "^(.-)%s+%-%s+") or name
end

local function channelSummary()
  local names = {}
  for _, channel in ipairs(ns.Shop.Channels()) do
    if channel.on then names[#names + 1] = shortName(channel.name) end
  end
  return #names > 0 and table.concat(names, ", ") or "None"
end

local function refreshSummary()
  for _, show in ipairs(summaryShown) do show() end
end

local function refreshPicker()
  if not picker then return end
  local inner = PICKER_WIDTH - PAD * 2
  local y = picker.listTop
  local channels = ns.Shop.Channels()
  for i, channel in ipairs(channels) do
    local row = pickerRows[i]
    if not row then
      local button, set = toggle(picker, inner + 12, "", nil, "PortalShopChannelRow" .. i)
      row = { button = button, set = set }
      button:SetScript("OnClick", function()
        ns.Shop.SetAdChannel(row.channel.name, not row.channel.on)
        refreshPicker()
        refreshSummary()
        ns.Changed()
      end)
      button:HookScript("OnEnter", function(self)
        if row.channel.here then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(row.channel.name, 1, 1, 1)
        GameTooltip:AddLine("Not available where you are. Your pick still counts once it is.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
      end)
      button:HookScript("OnLeave", function() GameTooltip:Hide() end)
      pickerRows[i] = row
    end
    row.channel = channel
    row.button:ClearAllPoints()
    row.button:SetPoint("TOPLEFT", PAD - 6, -y)
    row.button.line:SetText(channel.id .. ". " .. channel.name)
    row.set(channel.on, not channel.here)
    row.button:Show()
    y = y + SWITCH_HEIGHT
  end
  for i = #channels + 1, #pickerRows do pickerRows[i].button:Hide() end
  pickerEmpty:SetShown(#channels == 0)
  if #channels == 0 then y = y + 24 end
  picker:SetSize(PICKER_WIDTH, y + PAD)
end

local function buildPicker(anchor)
  picker = CreateFrame("Frame", "PortalShopChannels", panel)
  picker:SetFrameStrata("DIALOG")
  picker:EnableMouse(true)
  UI.Window(picker)
  picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -8, -4)
  local title = UI.Title(picker, 16, C.text)
  title:SetPoint("TOPLEFT", PAD + 2, -15)
  title:SetText("Ad channels")
  local close = UI.Close(picker, function() picker:Hide() end)
  close:SetPoint("TOPRIGHT", -8, -9)
  local note = caption(picker, "Your channels right now. Your pick is kept by name, so it holds in every city.", PAD, 44)
  note:SetWidth(PICKER_WIDTH - PAD * 2)
  note:SetWordWrap(true)
  picker.listTop = 44 + 40
  pickerRows = {}
  pickerEmpty = caption(picker, "You are in no channel right now.", PAD, picker.listTop + 4, C.soft)
  panel:HookScript("OnHide", function() picker:Hide() end)
  picker:Hide()
end

local function channelRow(parent, x, y)
  local button = CreateFrame("Button", "PortalShopChannelsButton", parent)
  button:SetSize(COLUMN + 12, SWITCH_HEIGHT)
  button:SetPoint("TOPLEFT", x - 6, -y)
  button.bg = UI.Round(button, 8)
  UI.Hover(button, button.bg, C.surface, C.surface, 0, 1)
  local line = UI.Label(button, 14, C.text)
  line:SetPoint("TOPLEFT", 6, -8)
  line:SetText("Post in")
  local summary = UI.Label(button, 14, C.accent, nil, "RIGHT")
  summary:SetPoint("TOPRIGHT", -10, -8)
  summary:SetWidth(COLUMN - 70)
  local function show() summary:SetText(channelSummary() .. "  >") end
  button:SetScript("OnClick", function()
    if not picker then buildPicker(button) end
    if picker:IsShown() then
      picker:Hide()
    else
      refreshPicker()
      picker:Show()
    end
  end)
  UI.Tooltip(button, "Ad channels", "Click to pick each channel the ad goes to.")
  refreshers[#refreshers + 1] = show
  summaryShown[#summaryShown + 1] = show
  return SWITCH_HEIGHT
end

local function channelsChanged()
  if not panel or not panel:IsShown() then return end
  refreshSummary()
  if picker and picker:IsShown() then refreshPicker() end
end
ns.On("CHANNEL_UI_UPDATE", channelsChanged)
ns.On("CHAT_MSG_CHANNEL_NOTICE", channelsChanged)

local function section(parent, x, y, title, entries)
  heading(parent, title, x, y)
  y = y + 24
  for _, entry in ipairs(entries) do
    if entry.build then
      y = y + entry.build(parent, x, y)
    else
      y = y + switch(parent, x, y, entry[2], entry[1], entry[3], entry[4])
    end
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

local WEBSITE = UI.WEBSITE

local function credit(parent, x, y)
  local link = CreateFrame("EditBox", nil, parent)
  link:SetSize(130, UI.CREDIT_HEIGHT)
  link:SetPoint("TOPLEFT", x + COLUMN - 130, -y)
  link:SetAutoFocus(false)
  link:SetFontObject("ChatFontNormal")
  link:SetFont(UI.BODY_FONT, 13, "")
  link:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  link:SetJustifyH("RIGHT")
  link:SetText(WEBSITE)
  link:SetScript("OnTextChanged", function(self, typed)
    if typed then
      self:SetText(WEBSITE)
      self:HighlightText()
    end
  end)
  link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  link:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
  link:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  UI.Tooltip(link, WEBSITE, "Click, then Ctrl+C to copy the link.")

  local logo = UI.Credit(parent, function() link:SetFocus() end, "Click to copy " .. WEBSITE .. ".")
  logo:SetPoint("TOPLEFT", x, -y)
  return y + UI.CREDIT_HEIGHT
end

local function place()
  panel:ClearAllPoints()
  local right, screen = PortalShopFrame:GetRight(), UIParent:GetRight()
  if right and screen and right + SIDE_GAP + WIDTH > screen then
    panel:SetPoint("TOPRIGHT", PortalShopFrame, "TOPLEFT", -SIDE_GAP, 0)
  else
    panel:SetPoint("TOPLEFT", PortalShopFrame, "TOPRIGHT", SIDE_GAP, 0)
  end
end

local function build()
  panel = CreateFrame("Frame", "PortalShopOptions", PortalShopFrame)
  panel:SetFrameStrata("MEDIUM")
  panel:EnableMouse(true)
  UI.Window(panel)
  PortalShopFrame:HookScript("OnDragStop", function()
    if panel:IsShown() then place() end
  end)

  local title = UI.Title(panel, 18, C.text)
  title:SetPoint("TOPLEFT", PAD + 2, -15)
  title:SetText("Options")
  local close = UI.Close(panel, function() panel:Hide() end)
  close:SetPoint("TOPRIGHT", -8, -9)

  local top = 44
  local y = top
  local third = math.floor((COLUMN - 16) / 3)
  caption(panel, "Price", LEFT, y)
  caption(panel, "Portal key", LEFT + third + 8, y)
  caption(panel, "Warn at runes", LEFT + (third + 8) * 2, y)
  y = y + 18
  input(panel, LEFT, y, third, function() return ns.Coins(ns.db.price) end, function(text)
    local copper = ns.ParseCoins(text)
    if copper and copper > 0 then ns.db.price = copper end
  end, C.gold)
  input(panel, LEFT + third + 8, y, third, function() return ns.db.castKey end, function(text)
    text = string.upper(string.gsub(text, "%s+", ""))
    ns.db.castKey = text == "NONE" and "" or text
    ns.ApplyKey()
  end)
  input(panel, LEFT + (third + 8) * 2, y, third, function() return tostring(ns.db.runeWarn) end, function(text)
    local amount = tonumber(text)
    if amount and amount >= 0 then ns.db.runeWarn = math.floor(amount) end
  end)
  y = y + FIELD_HEIGHT + 20

  y = section(panel, LEFT, y, "Customers", {
    { "autoInvite", "Answer whispers and invite" },
    { "holdWhileOpen", "Pause while a portal is open", "No invites, ads or offers until it closes." },
    { "readChannels", "Watch Trade, General, say and yell" },
    { "inviteChat", "Invite people asking in chat", "In Trade they get a whisper first." },
    { "autoOffer", "Whisper an offer to people asking in chat", "Unasked whispers can get you reported." },
    { "declineInvites", "Decline group invites and invite them instead" },
    { "thank", "Whisper thanks and when the portal opens" },
  })
  y = section(panel, LEFT, y, "Group", {
    { "autoRaid", "Turn the group into a raid when it is full" },
    { "markSelf", "Mark yourself once you have a group", nil, markPicker },
    { "autoKick", "Remove done customers on your next key press" },
    { "paidSound", "Coin sound when someone has paid in full" },
  })
  local leftEnd = credit(panel, LEFT, y) + PAD

  y = section(panel, RIGHT, top, "Window", {
    { "minimapIcon", "Show the minimap button" },
  })
  y = section(panel, RIGHT, y, "Ads", {
    { build = channelRow },
    { "adYell", "Yell it too", "Everyone around you hears it. Yell spam gets reported fast." },
    { "autoAd", "Repeat the ad on your next key press" },
  })
  y = y - 12

  local gapLabel = UI.Label(panel, 14, C.text)
  gapLabel:SetPoint("TOPLEFT", RIGHT, -(y + 8))
  gapLabel:SetText("Seconds between ads")
  input(panel, RIGHT + COLUMN - 64, y + 1, 64, function() return tostring(ns.db.adEvery) end, function(text)
    local seconds = tonumber(text)
    if seconds then ns.db.adEvery = math.max(30, math.floor(seconds)) end
  end)
  y = y + FIELD_HEIGHT + 16

  caption(panel, "Your own ad line", RIGHT, y, C.text)
  y = y + 20
  local preview
  input(panel, RIGHT, y, COLUMN, function() return ns.db.adText end, function(text)
    ns.db.adText = string.gsub(text, "%s+", "") == "" and "" or text
    if preview then preview:SetText(UI.Hex({ 1, 0.75, 0.63 }) .. "[Trade]|r " .. ns.Shop.AdText()) end
  end)
  y = y + FIELD_HEIGHT + 6
  local hint = caption(panel, "Leave empty for the built-in lines. {cities}, {price} and {where} are filled in.", RIGHT, y)
  hint:SetWidth(COLUMN)
  hint:SetWordWrap(true)
  y = y + 40

  local box = CreateFrame("Frame", nil, panel)
  box:SetSize(COLUMN, PREVIEW_HEIGHT)
  box:SetPoint("TOPLEFT", RIGHT, -y)
  UI.Round(box, 8):SetColor(C.surface)
  local boxTitle = UI.Label(box, 13, C.dim)
  boxTitle:SetPoint("TOPLEFT", 12, -10)
  boxTitle:SetText("Next ad")
  preview = UI.Label(box, 14, C.text)
  preview:SetPoint("TOPLEFT", boxTitle, "BOTTOMLEFT", 0, -6)
  preview:SetWidth(COLUMN - 24)
  preview:SetWordWrap(true)
  refreshers[#refreshers + 1] = function()
    preview:SetText(UI.Hex({ 1, 0.75, 0.63 }) .. "[Trade]|r " .. ns.Shop.AdText())
  end
  y = y + PREVIEW_HEIGHT + 16

  local half = (COLUMN - 8) / 2
  local reset = UI.Button(panel, "Reset earnings", half, 30, C.surface, C.bad)
  reset:SetPoint("TOPLEFT", RIGHT, -y)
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

  panel:SetSize(WIDTH, math.max(leftEnd, y))
  panel:Hide()
end

function ns.ToggleOptions()
  if not panel then build() end
  if panel:IsShown() then
    panel:Hide()
    return
  end
  for _, show in ipairs(refreshers) do show() end
  place()
  panel:Show()
end
