local _, ns = ...

local Shop = { queue = {}, offered = {}, offeredByKey = {}, lastAdAt = -1000 }
ns.Shop = Shop

local LEAD_TTL = 180
local INVITE_TTL = 90
local BUSY_TTL = 120
local LEFT_TTL = 300
local PORTAL_TTL = 75
local PORTAL_OPEN = 60
local INVITE_GAP = 20
local PARTY_SIZE = 5
local RAID_SIZE = 40
local RATE_AFTER = 60

local queue = Shop.queue
local byKey = {}
local invitedAt = {}
local pendingKicks = {}
local castAt = {}
local session = { gold = 0, seconds = 0 }
local openTick

local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
local uninvite = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
local toRaid = (C_PartyInfo and C_PartyInfo.ConvertToRaid) or ConvertToRaid

local function reply(customer, template, window)
  ns.Messages.Reply(customer, template, window)
end

function Shop.SetNotice(text, tone, seconds)
  Shop.notice = text and { text = text, tone = tone or "info", expires = GetTime() + (seconds or 12) } or nil
  ns.Changed()
end

function Shop.Where()
  return ns.Text(GetRealZoneText and GetRealZoneText()) or "here"
end

local function standingIn(portal)
  local zone = ns.Text(GetRealZoneText and GetRealZoneText())
  if not zone then return false end
  return string.find(string.lower(zone), string.lower(portal.name), 1, true) ~= nil
end

function Shop.RefreshPortals()
  local list, map = {}, {}
  Shop.here = nil
  for _, portal in ipairs(ns.PORTALS) do
    if standingIn(portal) then
      Shop.here = portal.key
    elseif not map[portal.key] and ns.SpellKnown(portal.spell) then
      portal.spellName = ns.SpellName(portal.spell) or ("Portal: " .. portal.name)
      list[#list + 1] = portal
      map[portal.key] = portal
    end
  end
  Shop.offered, Shop.offeredByKey = list, map
end

local function names()
  local list = {}
  for _, portal in ipairs(Shop.offered) do list[#list + 1] = portal.name end
  return list
end

function Shop.Cities()
  return table.concat(names(), ", ")
end

function Shop.Options()
  local list = names()
  if #list < 2 then return list[1] or "" end
  local last = table.remove(list)
  return table.concat(list, ", ") .. " or " .. last
end

function Shop.Find(key)
  return byKey[key]
end

function Shop.Add(name, source)
  local key = ns.Key(name)
  local customer = byKey[key]
  if customer then return customer end
  customer = { name = name, key = key, status = "lead", paid = 0, source = source, since = GetTime() }
  if #Shop.offered == 1 then customer.dest = Shop.offered[1].key end
  byKey[key] = customer
  queue[#queue + 1] = customer
  return customer
end

function Shop.Drop(customer)
  byKey[customer.key] = nil
  for i = #queue, 1, -1 do
    if queue[i] == customer then table.remove(queue, i) end
  end
end

function Shop.SetStatus(customer, status)
  customer.status = status
  customer.since = GetTime()
end

function Shop.HasPaid(customer)
  return customer.paid >= ns.db.price
end

local function groupState()
  if not IsInGroup() then return "open" end
  if not UnitIsGroupLeader("player") then return "follower" end
  local size = GetNumGroupMembers()
  if IsInRaid() then return size < RAID_SIZE and "open" or "full" end
  return size < PARTY_SIZE and "open" or "partyFull"
end

function Shop.Paused()
  return ns.db.holdWhileOpen == true and Shop.AnyPortalOpen()
end

function Shop.Held(customer)
  return Shop.Paused() and not Shop.HasPaid(customer)
end

function Shop.Invite(customer, manual)
  if not ns.open then return false end
  if not manual and Shop.Held(customer) then
    if customer.status ~= "busy" and customer.status ~= "queued" then
      ns.Log("invite", customer.name, "", "held: a portal is open")
      Shop.SetStatus(customer, "queued")
    end
    return false
  end
  local state = groupState()
  if state ~= "open" then
    Shop.SetStatus(customer, "queued")
    if state == "follower" then
      Shop.SetNotice("You are not the group leader, so nobody can be invited.", "bad")
    elseif state == "partyFull" and ns.db.autoRaid and toRaid then
      pcall(toRaid)
    elseif state == "partyFull" then
      Shop.SetNotice("Group is full. Make room or turn on raids in Options.", "warn")
    else
      Shop.SetNotice("Raid is full. Make room to invite more.", "warn")
    end
    return false
  end
  local now = GetTime()
  if invitedAt[customer.key] and now - invitedAt[customer.key] < INVITE_GAP then return false end
  invitedAt[customer.key] = now
  Shop.SetStatus(customer, "invited")
  pcall(invite, customer.name)
  return true
end

function Shop.PortalOpen(dest)
  return dest ~= nil and castAt[dest] ~= nil and GetTime() - castAt[dest] < PORTAL_OPEN
end

function Shop.AnyPortalOpen()
  for dest in pairs(castAt) do
    if Shop.PortalOpen(dest) then return true end
  end
  return false
end

function Shop.MarkSelf()
  if not ns.open or not ns.db.markSelf or not SetRaidTarget or not IsInGroup() then return end
  if IsInRaid() and not (UnitIsGroupLeader("player") or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))) then return end
  local current = GetRaidTargetIndex and GetRaidTargetIndex("player")
  if ns.IsSecret(current) then
    ns.Log("mark", "you", "", "skipped: the game hides your current mark")
    return
  end
  if current == ns.db.markIcon then return end
  local ok, err = pcall(SetRaidTarget, "player", ns.db.markIcon)
  ns.Log("mark", "you", "", ok and ("set icon " .. ns.db.markIcon) or ("failed: " .. tostring(err)))
end

function Shop.Thank(customer)
  if customer.status == "paid" and Shop.PortalOpen(customer.dest) then
    Shop.SetStatus(customer, "ported")
    reply(customer, "thanksOpen", 60)
  elseif ns.db.thank then
    reply(customer, "thanks", 60)
  end
  ns.Changed()
end

function Shop.Engage(customer)
  if customer.unit then return end
  if not ns.open then
    Shop.SetNotice("Shop is closed. Open it to whisper and invite.", "warn")
    return
  end
  if not ns.CanPort() then
    Shop.SetNotice("No Rune of Portals left.", "bad")
    return
  end
  reply(customer, customer.dest and "quote" or "ask", 30)
  Shop.Invite(customer, true)
  ns.Changed()
end

function Shop.Remove(customer)
  Shop.Drop(customer)
  ns.Changed()
end

function Shop.Block(name)
  local key = ns.Key(name)
  ns.db.blocked[key] = name
  local customer = byKey[key]
  if customer then
    if customer.unit then pendingKicks[#pendingKicks + 1] = customer.name end
    Shop.Drop(customer)
    Shop.FlushKicks(true)
  end
  ns.Changed()
end

function Shop.CycleDest(customer)
  local list = Shop.offered
  if #list == 0 then return end
  local index = 0
  for i, portal in ipairs(list) do
    if portal.key == customer.dest then index = i end
  end
  customer.dest = list[index % #list + 1].key
  customer.asked, customer.unclear = nil, nil
  ns.Changed()
end

local function trackOpen()
  if not ns.open or Shop.demo then
    openTick = nil
    return
  end
  local now, stamp = GetTime(), time()
  local day = ns.Today()
  if openTick then day.open = (day.open or 0) + math.max(0, now - openTick) end
  day.first = day.first or stamp
  day.last = stamp
  openTick = now
end

function Shop.SetOpen(open)
  if open and #Shop.offered == 0 then
    Shop.SetNotice("You know no portal spell on this character.", "bad")
    return
  end
  trackOpen()
  local now = GetTime()
  if open and not session.openedAt then
    session.openedAt = now
  elseif not open and session.openedAt then
    session.seconds = session.seconds + (now - session.openedAt)
    session.openedAt = nil
  end
  if not open then pendingKicks = {} end
  ns.open = open and true or false
  trackOpen()
  Shop.MarkSelf()
  Shop.SetNotice(ns.open and "Shop is open. Requests are answered now." or "Shop is closed.", "info", 6)
end

function Shop.Earn(amount)
  local day = ns.Today()
  ns.db.stats.total = ns.db.stats.total + amount
  day.gold = day.gold + amount
  session.gold = session.gold + amount
end

function Shop.PerHour()
  local seconds = session.seconds + (session.openedAt and (GetTime() - session.openedAt) or 0)
  if seconds < RATE_AFTER then return nil end
  return session.gold / seconds * 3600
end

local function complete(customer, kick)
  local stats, day = ns.db.stats, ns.Today()
  local tip = math.max(0, customer.paid - ns.db.price)
  stats.count = stats.count + 1
  stats.tips = stats.tips + tip
  day.count = day.count + 1
  day.tips = (day.tips or 0) + tip
  day.sales = day.sales or {}
  day.sales[#day.sales + 1] = { at = time(), city = customer.dest, gold = customer.paid, tip = tip }
  if customer.dest then stats.cities[customer.dest] = (stats.cities[customer.dest] or 0) + 1 end
  if kick and customer.unit and ns.db.autoKick then pendingKicks[#pendingKicks + 1] = customer.name end
  Shop.Drop(customer)
end

local function roster()
  local present = {}
  for _, unit in ipairs(ns.GroupUnits()) do
    local name = ns.UnitFullName(unit)
    if name then present[ns.Key(name)] = unit end
  end
  return present
end

function Shop.InGroup(key)
  return roster()[key] ~= nil
end

function Shop.FlushKicks(forced)
  if #pendingKicks == 0 or not (ns.open or forced) then return end
  local waiting = pendingKicks
  pendingKicks = {}
  if not uninvite or not UnitIsGroupLeader("player") then return end
  local present = roster()
  for _, name in ipairs(waiting) do
    if present[ns.Key(name)] then pcall(uninvite, name) end
  end
end

function Shop.PendingKicks()
  return #pendingKicks
end

local CITY_MAP = 3

local function zoneOf(unit)
  if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetMapInfo then return nil end
  local ok, id = pcall(C_Map.GetBestMapForUnit, unit)
  id = ok and ns.Number(id) or nil
  local info = id and C_Map.GetMapInfo(id)
  while info and ns.Number(info.mapType) and info.mapType > CITY_MAP and ns.Number(info.parentMapID) and info.parentMapID > 0 do
    id = info.parentMapID
    info = C_Map.GetMapInfo(id)
  end
  if not info then return nil end
  return id, ns.Text(info.name)
end

local function wrongCity(customer)
  if customer.zoneChecked or not customer.unit or customer.paid > 0 then return false end
  local mine = zoneOf("player")
  local theirs, name = zoneOf(customer.unit)
  if not mine or not theirs then return false end
  customer.zoneChecked = true
  if mine == theirs then return false end
  customer.zone = name or "another zone"
  reply(customer, "wrongCity", 60)
  if ns.db.autoKick then pendingKicks[#pendingKicks + 1] = customer.name end
  Shop.SetNotice(customer.name .. " is in " .. customer.zone .. ", not in your city.", "warn", 12)
  Shop.Drop(customer)
  return true
end

function Shop.SyncRoster()
  if Shop.demo then return end
  local present = roster()
  for i = #queue, 1, -1 do
    local customer = queue[i]
    local status = customer.status
    customer.unit = present[customer.key]
    if customer.unit then
      customer.busySince = nil
      local waiting = status ~= "joined" and status ~= "paid" and status ~= "ported"
      if not wrongCity(customer) and (waiting or (status == "joined" and Shop.HasPaid(customer))) then
        Shop.SetStatus(customer, Shop.HasPaid(customer) and "paid" or "joined")
      end
    elseif status == "ported" then
      complete(customer, false)
    elseif status == "joined" or status == "paid" then
      if customer.paid > 0 then Shop.SetStatus(customer, "left") else Shop.Drop(customer) end
    end
  end
  ns.Changed()
end

local function pumpQueue()
  if not ns.open then return end
  for _, customer in ipairs(queue) do
    if customer.status == "queued" and not Shop.Invite(customer) then return end
  end
end

local function unitGone(unit)
  local visible = UnitIsVisible(unit)
  return not ns.IsSecret(visible) and visible == false
end

local EXPIRY = { lead = LEAD_TTL, invited = INVITE_TTL, left = LEFT_TTL }

local function tick()
  trackOpen()
  if Shop.notice and GetTime() > Shop.notice.expires then
    Shop.notice = nil
    ns.Changed()
  end
  if #queue == 0 or Shop.demo then return end
  local now = GetTime()
  for i = #queue, 1, -1 do
    local customer = queue[i]
    local status, age = customer.status, now - customer.since
    if status == "busy" then
      if now - (customer.busySince or customer.since) > BUSY_TTL then
        Shop.Drop(customer)
        ns.Changed()
      else
        Shop.Invite(customer)
      end
    elseif EXPIRY[status] and age > EXPIRY[status] then
      Shop.Drop(customer)
      ns.Changed()
    elseif status == "ported" and (age > PORTAL_TTL or (customer.unit and unitGone(customer.unit))) then
      complete(customer, true)
      ns.Changed()
    elseif status == "joined" and wrongCity(customer) then
      ns.Changed()
    end
  end
  pumpQueue()
end

function Shop.Visible()
  if not Shop.demo then return queue end
  local list = {}
  for _, customer in ipairs(queue) do
    if customer.demo then list[#list + 1] = customer end
  end
  return list
end

function Shop.Next()
  local first
  local list = Shop.Visible()
  for _, customer in ipairs(list) do
    if customer.status == "paid" and customer.dest and Shop.offeredByKey[customer.dest] then
      if not first or customer.since < first.since then first = customer end
    end
  end
  if not first then return nil, 0 end
  local count = 0
  for _, customer in ipairs(list) do
    if customer.status == "paid" and customer.dest == first.dest then count = count + 1 end
  end
  return Shop.offeredByKey[first.dest], count
end

local function onCast(unit, _, spell)
  if ns.IsSecret(unit) or unit ~= "player" or ns.IsSecret(spell) then return end
  local opened
  for _, portal in ipairs(ns.PORTALS) do
    if portal.spell == spell then opened = portal end
  end
  if not opened then return end
  castAt[opened.key] = GetTime()
  if ns.db.holdWhileOpen then ns.Log("portal", "you", opened.name, "open, new invites wait 60 s") end
  for _, customer in ipairs(queue) do
    if customer.status == "paid" and customer.dest == opened.key then
      Shop.SetStatus(customer, "ported")
      if ns.db.thank then reply(customer, "open", 60) end
    end
  end
  C_Timer.After(1, function()
    local runes = ns.RuneCount()
    if runes < ns.db.runeWarn and not (runes == 0 and ns.RunesFree()) then
      Shop.SetNotice("Only " .. runes .. " Rune of Portals left.", "bad", 20)
    end
    ns.Changed()
  end)
  ns.Changed()
end

local function portalsChanged()
  Shop.RefreshPortals()
  if ns.RebuildPortalButtons then ns.RebuildPortalButtons() end
  ns.Changed()
end

ns.On("GROUP_ROSTER_UPDATE", function()
  Shop.SyncRoster()
  Shop.MarkSelf()
  pumpQueue()
end)
ns.On("UNIT_SPELLCAST_SUCCEEDED", onCast)
ns.On("BAG_UPDATE_DELAYED", function() ns.Changed() end)
ns.On("SPELLS_CHANGED", portalsChanged)
ns.On("ZONE_CHANGED_NEW_AREA", portalsChanged)
ns.On("PLAYER_ENTERING_WORLD", portalsChanged)
ns.On("PLAYER_LOGIN", function() C_Timer.NewTicker(2, tick) end)
