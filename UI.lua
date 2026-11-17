local _, ns = ...

local Shop = ns.Shop

local WIDTH = 300
local PAD = 10
local INNER = WIDTH - PAD * 2
local ROWS = 8
local ROW_HEIGHT = 24
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local ACCENT = { 0.45, 0.72, 1 }
local TONES = {
  info = { 0.75, 0.78, 0.84 },
  good = { 0.45, 0.9, 0.55 },
  bad = { 1, 0.45, 0.4 },
  warn = { 1, 0.8, 0.35 },
  dim = { 0.5, 0.53, 0.58 },
  accent = ACCENT,
}

local frame, castButton, noticeText, statsText, emptyText, adButton, stateButton
local rows, portalButtons = {}, {}
local appliedSpell
local secureDirty = false

local function fill(texture, r, g, b, a)
  texture:SetColorTexture(r, g, b, a)
end

local function label(parent, font, justify)
  local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  text:SetJustifyH(justify or "LEFT")
  text:SetWordWrap(false)
  return text
end

local function tooltip(widget, title, body)
  widget:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    if body then GameTooltip:AddLine(body, 0.75, 0.78, 0.84, true) end
    GameTooltip:Show()
  end)
  widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

function ns.FlatButton(parent, text, width, height)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints()
  fill(button.bg, 1, 1, 1, 0.07)
  button.label = label(button, "GameFontHighlightSmall", "CENTER")
  button.label:SetPoint("CENTER")
  button.label:SetText(text)
  button:SetScript("OnEnter", function(self) fill(self.bg, 1, 1, 1, 0.14) end)
  button:SetScript("OnLeave", function(self) fill(self.bg, 1, 1, 1, 0.07) end)
  return button
end

local function setTone(text, tone)
  local color = TONES[tone] or TONES.info
  text:SetTextColor(color[1], color[2], color[3])
end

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

function ns.RebuildPortalButtons()
  if not frame then return end
  if InCombatLockdown() then
    secureDirty = true
    return
  end
  for i, portal in ipairs(Shop.offered) do
    local button = portalButtons[i]
    if not button then
      button = CreateFrame("Button", "PortalShopPortal" .. i, frame, "SecureActionButtonTemplate")
      button:SetSize(26, 26)
      button:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (i - 1) * 30, -104)
      button:RegisterForClicks("AnyUp", "AnyDown")
      button.icon = button:CreateTexture(nil, "ARTWORK")
      button.icon:SetAllPoints()
      button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      button.glow = button:CreateTexture(nil, "HIGHLIGHT")
      button.glow:SetAllPoints()
      fill(button.glow, 1, 1, 1, 0.18)
      button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.title or "", 1, 1, 1)
        GameTooltip:AddLine("Opens this portal now, paid or not.", 0.75, 0.78, 0.84, true)
        GameTooltip:Show()
      end)
      button:SetScript("OnLeave", function() GameTooltip:Hide() end)
      portalButtons[i] = button
    end
    button.title = portal.spellName
    button.icon:SetTexture(ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", portal.spellName)
    button:Show()
  end
  for i = #Shop.offered + 1, #portalButtons do portalButtons[i]:Hide() end
end

local STATUS = {
  lead = function(customer) return customer.offered and "offered" or "asked in chat", "dim" end,
  queued = function() return "waiting for a slot", "warn" end,
  invited = function() return "invited", "warn" end,
  busy = function() return "in another group", "dim" end,
  left = function() return "paid, left group", "warn" end,
  ported = function() return "portal open", "accent" end,
  paid = function(customer)
    if not customer.dest then return "paid, needs city", "warn" end
    return "paid", "good"
  end,
  joined = function(customer)
    local owed = ns.db.price - customer.paid
    if customer.paid > 0 then return ns.Coins(owed) .. " short", "bad" end
    return "owes " .. ns.Coins(owed), "info"
  end,
}

local function buildRow(index)
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(INNER, ROW_HEIGHT - 2)
  row:RegisterForClicks("LeftButtonUp")
  row.bg = row:CreateTexture(nil, "BACKGROUND")
  row.bg:SetAllPoints()
  fill(row.bg, 1, 1, 1, 0.045)
  row.name = label(row, "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", 8, 0)
  row.name:SetWidth(92)
  row.dest = CreateFrame("Button", nil, row)
  row.dest:SetSize(76, ROW_HEIGHT - 2)
  row.dest:SetPoint("LEFT", 102, 0)
  row.dest.text = label(row.dest, "GameFontNormalSmall")
  row.dest.text:SetAllPoints()
  row.dest:SetScript("OnClick", function() if row.customer then Shop.CycleDest(row.customer) end end)
  tooltip(row.dest, "City", "Click to change the city for this customer.")
  row.status = label(row, "GameFontHighlightSmall", "RIGHT")
  row.status:SetPoint("RIGHT", -26, 0)
  row.status:SetWidth(84)
  row.remove = CreateFrame("Button", nil, row)
  row.remove:SetSize(20, ROW_HEIGHT - 2)
  row.remove:SetPoint("RIGHT", -2, 0)
  row.remove.text = label(row.remove, "GameFontHighlightSmall", "CENTER")
  row.remove.text:SetAllPoints()
  row.remove.text:SetText("x")
  setTone(row.remove.text, "dim")
  row.remove:SetScript("OnClick", function()
    local customer = row.customer
    if not customer then return end
    if IsShiftKeyDown() then Shop.Block(customer.name) else Shop.Remove(customer) end
  end)
  tooltip(row.remove, "Remove", "Click removes this customer from the list. Shift-click blocks them for good.")
  row:SetScript("OnClick", function() if row.customer then Shop.Engage(row.customer) end end)
  row:SetScript("OnEnter", function(self) fill(self.bg, 1, 1, 1, 0.09) end)
  row:SetScript("OnLeave", function(self) fill(self.bg, 1, 1, 1, 0.045) end)
  tooltip(row, "Customer", "Click whispers the price and invites, if they are not in your group yet.")
  rows[index] = row
  return row
end

local function refreshCast()
  local portal, count = Shop.Next()
  if portal then
    castButton.icon:SetTexture(ns.SpellIcon(portal.spell) or UNKNOWN_ICON)
    castButton.icon:SetDesaturated(false)
    castButton.title:SetText("Open " .. portal.name)
    castButton.sub:SetText(count == 1 and "1 customer paid" or (count .. " customers paid"))
    fill(castButton.bg, ACCENT[1], ACCENT[2], ACCENT[3], 0.28)
    setTone(castButton.title, "accent")
  else
    local first = Shop.offered[1]
    castButton.icon:SetTexture(first and ns.SpellIcon(first.spell) or UNKNOWN_ICON)
    castButton.icon:SetDesaturated(true)
    castButton.title:SetText("No portal due")
    castButton.sub:SetText(ns.db.castKey ~= "" and ("Key: " .. ns.db.castKey) or "Lights up when someone has paid")
    fill(castButton.bg, 1, 1, 1, 0.05)
    setTone(castButton.title, "dim")
  end
  applyCast()
end

local function refreshStats()
  local day = Shop.demo or ns.Today()
  local runes = ns.RuneCount()
  local runeColor = runes < ns.db.runeWarn and "|cffff7366" or "|cffffffff"
  local rate = Shop.demo and Shop.demo.rate or Shop.PerHour()
  local hourly = rate and ("   |cffffd100" .. ns.Coins(math.floor(rate / 100) * 100) .. "/h|r") or ""
  statsText:SetText("Today |cffffffff" .. ns.Coins(day.gold) .. "|r" .. hourly .. "   Portals |cffffffff" .. day.count ..
    "|r   Runes " .. runeColor .. runes .. "|r")
end

local function refreshAd()
  local wait = Shop.AdReadyIn()
  if wait > 0 then
    adButton.label:SetText("Next ad in " .. wait .. "s")
    setTone(adButton.label, "dim")
  elseif Shop.AutoAdArmed() then
    adButton.label:SetText("Ad goes out on your next key press")
    setTone(adButton.label, "accent")
  else
    adButton.label:SetText("Advertise in chat")
    setTone(adButton.label, "info")
  end
end

local function refreshNotice()
  local text, tone = Shop.TradeLine()
  if not text and Shop.notice then text, tone = Shop.notice.text, Shop.notice.tone end
  noticeText:SetText(text or "")
  setTone(noticeText, tone)
  return text and (noticeText:GetStringHeight() + 8) or 0
end

function ns.Refresh()
  if not frame or not frame:IsShown() then return end
  local open = ns.open or Shop.demo ~= nil
  stateButton.label:SetText(open and "Open" or "Closed")
  setTone(stateButton.label, open and "good" or "dim")
  refreshStats()
  refreshCast()
  refreshAd()
  local y = 136
  local noticeHeight = refreshNotice()
  noticeText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
  y = y + noticeHeight
  local queue = Shop.Visible()
  local shown = math.min(#queue, ROWS)
  for i = 1, ROWS do
    local row = rows[i] or buildRow(i)
    local customer = queue[i]
    row.customer = customer
    if customer then
      local portal = customer.dest and Shop.offeredByKey[customer.dest]
      local text, tone = STATUS[customer.status](customer)
      if customer.unclear and not customer.dest then text, tone = "city unclear", "warn" end
      row.name:SetText(customer.name)
      row.dest.text:SetText(portal and portal.name or "choose city")
      setTone(row.dest.text, portal and "accent" or "dim")
      row.status:SetText(text)
      setTone(row.status, tone)
      row:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(y + (i - 1) * ROW_HEIGHT))
      row:Show()
    else
      row:Hide()
    end
  end
  if shown == 0 then
    emptyText:SetText(ns.open and "Nobody is waiting." or "Shop is closed. Click Closed above to start.")
    emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(y + 4))
    emptyText:Show()
    y = y + 24
  else
    emptyText:Hide()
    y = y + shown * ROW_HEIGHT
    if #queue > ROWS then
      emptyText:SetText("+" .. (#queue - ROWS) .. " more waiting")
      emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(y + 2))
      emptyText:Show()
      y = y + 18
    end
  end
  adButton:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(y + 6))
  y = y + 6 + 26 + PAD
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

function ns.BuildUI()
  frame = CreateFrame("Frame", "PortalShopFrame", UIParent)
  frame:SetSize(WIDTH, 220)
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

  local background = frame:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints()
  fill(background, 0.055, 0.062, 0.078, 0.95)
  local stripe = frame:CreateTexture(nil, "BORDER")
  stripe:SetPoint("TOPLEFT")
  stripe:SetPoint("TOPRIGHT")
  stripe:SetHeight(2)
  fill(stripe, ACCENT[1], ACCENT[2], ACCENT[3], 0.9)

  local title = label(frame, "GameFontNormal")
  title:SetPoint("TOPLEFT", PAD, -11)
  title:SetText("PortalShop")
  setTone(title, "accent")

  local close = ns.FlatButton(frame, "x", 20, 18)
  close:SetPoint("TOPRIGHT", -PAD, -9)
  close:SetScript("OnClick", function() ns.Toggle() end)

  local options = ns.FlatButton(frame, "Options", 58, 18)
  options:SetPoint("RIGHT", close, "LEFT", -4, 0)
  options:SetScript("OnClick", function() ns.ToggleOptions() end)

  stateButton = ns.FlatButton(frame, "Closed", 58, 18)
  stateButton:SetPoint("RIGHT", options, "LEFT", -4, 0)
  stateButton:SetScript("OnClick", function() Shop.SetOpen(not ns.open) end)
  tooltip(stateButton, "Shop", "Open: whispers and chat requests are answered and invited. Closed: nothing is sent.")

  statsText = label(frame, "GameFontHighlightSmall")
  statsText:SetPoint("TOPLEFT", PAD, -35)
  setTone(statsText, "dim")

  castButton = CreateFrame("Button", "PortalShopCastButton", frame, "SecureActionButtonTemplate")
  castButton:SetSize(INNER, 44)
  castButton:SetPoint("TOPLEFT", PAD, -54)
  castButton:RegisterForClicks("AnyUp", "AnyDown")
  castButton.bg = castButton:CreateTexture(nil, "BACKGROUND")
  castButton.bg:SetAllPoints()
  castButton.icon = castButton:CreateTexture(nil, "ARTWORK")
  castButton.icon:SetSize(36, 36)
  castButton.icon:SetPoint("LEFT", 4, 0)
  castButton.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  castButton.title = label(castButton, "GameFontNormalLarge")
  castButton.title:SetPoint("TOPLEFT", castButton.icon, "TOPRIGHT", 10, -2)
  castButton.sub = label(castButton, "GameFontHighlightSmall")
  castButton.sub:SetPoint("BOTTOMLEFT", castButton.icon, "BOTTOMRIGHT", 10, 2)
  setTone(castButton.sub, "dim")
  castButton.glow = castButton:CreateTexture(nil, "HIGHLIGHT")
  castButton.glow:SetAllPoints()
  fill(castButton.glow, 1, 1, 1, 0.06)

  noticeText = label(frame, "GameFontHighlightSmall")
  noticeText:SetWidth(INNER)
  noticeText:SetWordWrap(true)

  emptyText = label(frame, "GameFontHighlightSmall")
  emptyText:SetWidth(INNER)
  setTone(emptyText, "dim")

  adButton = ns.FlatButton(frame, "Advertise in chat", INNER, 26)
  adButton:SetScript("OnClick", function() Shop.Advertise() end)
  tooltip(adButton, "Advertise", "Posts your ad line once. The game only allows this from a click.")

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
