local _, ns = ...

local Reports = ns.addon:NewModule("Reports", "AceTimer-3.0")
ns.Reports = Reports

Reports.MANUAL = "manual"
Reports.UNPAID = "unpaid"

local function mine()
  return ns.db.global.blockInfo
end

function Reports.Note(key, reason, city)
  mine()[key] = { reason = reason or Reports.MANUAL, city = city, at = time() }
end

function Reports.InfoOf(key)
  return mine()[key]
end

function Reports.Forget(key)
  mine()[key] = nil
end

function Reports.ForgetAll()
  wipe(mine())
end

local KEEP_SECONDS = 30 * 86400
local FUTURE_SLACK = 3600
local MAX_REPORTS = 1000
local PER_MAGE = 50
local KEY_MAX = 64
local WIRE = { unpaid = true, scam = true }

Reports.PER_MAGE = PER_MAGE
Reports.KEEP_SECONDS = KEEP_SECONDS

local function others()
  return ns.db.global.reports
end

local function valid(item, now)
  if type(item) ~= "table" or type(item.key) ~= "string" or type(item.name) ~= "string" then return false end
  if #item.key == 0 or #item.key > KEY_MAX or ns.Key(item.name) ~= item.key then return false end
  if not WIRE[item.reason] or (item.city ~= nil and not ns.PortalByKey(item.city)) then return false end
  return type(item.at) == "number" and item.at <= now + FUTURE_SLACK and now - item.at <= KEEP_SECONDS
end

local function latest(entry)
  local newest
  for _, report in pairs(entry.by) do
    if not newest or report.at > newest.at then newest = report end
  end
  return newest
end

local function trimMage(mageKey)
  local theirs = {}
  for key, entry in pairs(others()) do
    if entry.by[mageKey] then theirs[#theirs + 1] = { key = key, at = entry.by[mageKey].at } end
  end
  table.sort(theirs, function(a, b) return a.at > b.at end)
  for i = PER_MAGE + 1, #theirs do
    local entry = others()[theirs[i].key]
    entry.by[mageKey] = nil
    if not next(entry.by) then others()[theirs[i].key] = nil end
  end
end

local function trimAll()
  local list = {}
  for key, entry in pairs(others()) do list[#list + 1] = { key = key, at = latest(entry).at } end
  if #list <= MAX_REPORTS then return end
  table.sort(list, function(a, b) return a.at > b.at end)
  for i = MAX_REPORTS + 1, #list do others()[list[i].key] = nil end
end

function Reports:Prune()
  local now = time()
  for key, entry in pairs(others()) do
    for mage, report in pairs(entry.by) do
      if now - report.at > KEEP_SECONDS then entry.by[mage] = nil end
    end
    if not next(entry.by) then others()[key] = nil end
  end
end

local function store(mageKey, mageName, item)
  local entry = others()[item.key] or { name = item.name, by = {} }
  entry.by[mageKey] = { mage = mageName, at = item.at, reason = item.reason, city = item.city }
  others()[item.key] = entry
end

function Reports:Receive(mageKey, mageName, list)
  if type(list) ~= "table" then return 0 end
  local now, added = time(), 0
  for i = 1, math.min(#list, PER_MAGE) do
    local item = list[i]
    if valid(item, now) and item.key ~= mageKey and item.key ~= ns.playerKey then
      store(mageKey, mageName, item)
      added = added + 1
    end
  end
  trimMage(mageKey)
  trimAll()
  if added > 0 then ns.Changed() end
  return added
end

function Reports:Withdraw(mageKey, keys)
  if type(keys) ~= "table" then return end
  for i = 1, math.min(#keys, PER_MAGE) do
    local entry = type(keys[i]) == "string" and others()[keys[i]]
    if entry and entry.by[mageKey] then
      entry.by[mageKey] = nil
      if not next(entry.by) then others()[keys[i]] = nil end
    end
  end
  ns.Changed()
end

function Reports.Of(key)
  local entry = key and others()[key]
  if not entry then return {} end
  local list = {}
  for _, report in pairs(entry.by) do list[#list + 1] = report end
  table.sort(list, function(a, b) return a.at > b.at end)
  return list
end

function Reports.Count(key)
  return #Reports.Of(key)
end

function Reports.Listed()
  local list = {}
  for key, entry in pairs(others()) do
    if not ns.db.global.blocked[key] then
      list[#list + 1] = { key = key, name = entry.name, count = #Reports.Of(key), latest = latest(entry) }
    end
  end
  table.sort(list, function(a, b) return a.latest.at > b.latest.at end)
  return list
end

function Reports:OnEnable()
  self:Prune()
end
