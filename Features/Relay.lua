local _, ns = ...

local Version = ns.Version

local Relay = ns.addon:NewModule("Relay", "AceTimer-3.0")
ns.Relay = Relay

local RELAY_VERSION = "4.5.0"
local PULL_CHECK = 60
local PULL_PEERS = 3
local PULL_EVERY = 3600
local PULL_WAIT = 120
local ANSWER_GAP = 600
local SWEEP_EVERY = 300

local relayPeers = {}
local pending = {}
local pulledFrom = {}
local wantAnswered = {}
local roundAt = -PULL_EVERY
local started = false

local function relays(version)
  if type(version) ~= "string" then return false end
  local parsed = Version.Parse(version)
  return parsed == nil or parsed >= Version.Parse(RELAY_VERSION)
end

local function size(set)
  local total = 0
  for _ in pairs(set) do total = total + 1 end
  return total
end

local function pullCandidates(now)
  local list = {}
  for key, peer in pairs(relayPeers) do
    local fresh = now - peer.at <= ns.Sync.PEER_TTL and not pending[key] and not pulledFrom[key]
    if fresh and not ns.Trust.Banned(key) and not ns.Trust.Away(key) then
      list[#list + 1] = { key = key, name = peer.name, trusted = ns.Trust.Trusted(key), days = ns.Trust.Days(key) }
    end
  end
  table.sort(list, function(a, b)
    if a.trusted ~= b.trusted then return a.trusted end
    if a.days ~= b.days then return a.days > b.days end
    return a.key < b.key
  end)
  return list
end

local function pullRound()
  local now = GetTime()
  for key, at in pairs(pending) do
    if now - at > PULL_WAIT then pending[key] = nil end
  end
  if now - roundAt >= PULL_EVERY then
    wipe(pulledFrom)
    roundAt = now
  end
  local asked = size(pulledFrom) + size(pending)
  if asked >= PULL_PEERS then return end
  local list = pullCandidates(now)
  for i = 1, math.min(#list, PULL_PEERS - asked) do
    pending[list[i].key] = now
    ns.Sync.Send("WHISPER", list[i].name, "NORMAL", "want", ns.db.global.pulled[list[i].key] or 0)
  end
end

local function sweep()
  local now = GetTime()
  for key, peer in pairs(relayPeers) do
    if now - peer.at > ns.Sync.PEER_TTL then relayPeers[key] = nil end
  end
  for key, at in pairs(wantAnswered) do
    if now - at > ANSWER_GAP then wantAnswered[key] = nil end
  end
end

function Relay:Start()
  if started then return end
  started = true
  self:ScheduleRepeatingTimer(sweep, SWEEP_EVERY)
  self:ScheduleRepeatingTimer(pullRound, PULL_CHECK)
end

function Relay:Heard(key, name, version)
  if relays(version) then relayPeers[key] = { name = name, at = GetTime() } end
end

function Relay:Gone(key)
  pending[key], relayPeers[key] = nil, nil
end

function Relay:OnWant(sender, key, since)
  local now = GetTime()
  if wantAnswered[key] and now - wantAnswered[key] < ANSWER_GAP then return end
  wantAnswered[key] = now
  local items, tombs, upto = ns.Reports.Relay(since)
  ns.Sync.Send("WHISPER", sender, "BULK", "relay", upto, items, tombs)
end

function Relay:OnRelay(sender, key, upto, items, tombs)
  if not pending[key] then return end
  pending[key], pulledFrom[key] = nil, true
  ns.Reports:ReceiveRelay(key, sender, items, tombs)
  if type(upto) == "number" then ns.db.global.pulled[key] = upto end
end
