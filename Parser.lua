local _, ns = ...

ns.PORTALS = {
  { key = "stormwind", spell = 10059, name = "Stormwind", words = { "stormwind", "stormwin", "sw" } },
  { key = "ironforge", spell = 11416, name = "Ironforge", words = { "ironforge", "ironforg", "forge" }, weak = { "if" } },
  { key = "darnassus", spell = 11419, name = "Darnassus", words = { "darnassus", "darnasus", "darna", "darn" } },
  { key = "exodar", spell = 32266, name = "Exodar", words = { "exodar", "exo" } },
  { key = "theramore", spell = 49360, name = "Theramore", words = { "theramore", "thera" } },
  { key = "orgrimmar", spell = 11417, name = "Orgrimmar", words = { "orgrimmar", "orgrimar", "ogrimmar", "orgri", "ogri", "ogrim", "org", "ogg", "og" } },
  { key = "undercity", spell = 11418, name = "Undercity", words = { "undercity", "uc" } },
  { key = "thunderbluff", spell = 11420, name = "Thunder Bluff", words = { "thunderbluff", "thunder", "bluff", "tb" } },
  { key = "silvermoon", spell = 32267, name = "Silvermoon", words = { "silvermoon", "silvermon", "smc" } },
  { key = "stonard", spell = 49361, name = "Stonard", words = { "stonard" } },
  { key = "shattrath", spell = 33691, name = "Shattrath", words = { "shattrath", "shattra", "shatt", "shat" } },
  { key = "shattrath", spell = 35717, name = "Shattrath", words = {} },
  { key = "dalaran", spell = 53142, name = "Dalaran", words = { "dalaran", "dala", "dal" } },
}

local function set(list)
  local out = {}
  for i = 1, #list do out[list[i]] = true end
  return out
end

local PORTAL = set({ "port", "ports", "portal", "portals", "porting", "teleport", "tele", "tp" })
local BUY_STRONG = set({ "wtb", "lf", "need", "looking", "buying" })
local BUY_WEAK = set({ "any", "anyone", "anybody", "someone", "can", "could", "pls", "plz", "please", "pay", "paying",
  "tip", "tipping", "want", "get" })
local SELL_HARD = set({ "wts", "selling", "sell", "sells", "offering", "service", "services", "customers" })
local SELL_SOFT = set({ "available", "cheap", "free", "pst", "whisper", "w", "pm", "taxi", "open", "bank", "standing",
  "tips" })
local COIN = set({ "s", "g", "silver", "gold" })
local INVITE = set({ "inv", "invite", "invites" })
local AFFIRM = set({ "yes", "y", "ye", "yea", "yeah", "yep", "yup", "ok", "okay", "k", "sure", "pls", "plz", "please" })
local POLITE = set({ "pls", "plz", "please" })
local LEAD_IN = set({ "to", "2" })
local ORIGIN = set({ "from", "in", "at" })
local NEGATE = set({ "not", "dont", "except", "without" })
local BRIDGE = set({ "to", "2", "want", "need", "going", "the", "for" })
local CORRECT = set({ "instead", "actually", "sorry", "nvm", "rather", "change", "changed", "wait", "meant" })
local NO_GUESS = set({ "under", "storm", "silver", "thunder" })
local JOINED = {
  { " thunder bluff ", " thunderbluff " },
  { " thunder to bluff ", " thunderbluff " },
  { " under city ", " undercity " },
  { " storm wind ", " stormwind " },
  { " iron forge ", " ironforge " },
  { " silver moon ", " silvermoon " },
}

local ALIAS, WEAK = {}, {}
for _, portal in ipairs(ns.PORTALS) do
  for _, word in ipairs(portal.words) do ALIAS[word] = portal.key end
  for _, word in ipairs(portal.weak or {}) do WEAK[word] = portal.key end
end

local FULL = {}
for _, portal in ipairs(ns.PORTALS) do
  if portal.words[1] then FULL[#FULL + 1] = { word = portal.words[1], key = portal.key } end
end

local function distance(a, b)
  local previous = {}
  for j = 0, #b do previous[j] = j end
  for i = 1, #a do
    local current = { [0] = i }
    local letter = string.byte(a, i)
    for j = 1, #b do
      local cost = letter == string.byte(b, j) and 0 or 1
      current[j] = math.min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
    end
    previous = current
  end
  return previous[#b]
end

local function guess(word)
  local length = #word
  if length < 5 or NO_GUESS[word] then return nil end
  local found
  for _, full in ipairs(FULL) do
    local target = full.word
    local allowed = #target >= 10 and 2 or 1
    local hit = (length < #target and string.sub(target, 1, length) == word)
      or (math.abs(length - #target) <= allowed and distance(word, target) <= allowed)
    if hit then
      if found and found ~= full.key then return nil end
      found = full.key
    end
  end
  return found
end

local function tokens(message)
  local text = string.lower(message)
  text = string.gsub(text, "'", "")
  text = string.gsub(text, "[%-=]*>+", " to ")
  text = string.gsub(text, "\226\128[\147\148]", " to ")
  text = string.gsub(text, "%s*%-+%s*", " to ")
  text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
  text = string.gsub(text, "|r", "")
  text = string.gsub(text, "|h.-|h%[(.-)%]|h", " %1 ")
  text = " " .. string.gsub(text, "[^%w]+", " ") .. " "
  for _, pair in ipairs(JOINED) do text = string.gsub(text, pair[1], pair[2]) end
  local words = {}
  for word in string.gmatch(text, "%S+") do words[#words + 1] = word end
  return words, text
end

function ns.Parse(message)
  local words, text = tokens(message)
  local result = { words = #words, dests = 0, list = {} }
  local seen, cities = {}, {}
  for i, word in ipairs(words) do
    if PORTAL[word] then result.portal = true end
    if BUY_STRONG[word] then result.buyStrong = true end
    if BUY_WEAK[word] then result.buyWeak = true end
    if SELL_HARD[word] then result.sellHard = true end
    if SELL_SOFT[word] then result.sellSoft = true end
    if INVITE[word] then result.invite = true end
    if AFFIRM[word] then result.affirm = true end
    if word == "mage" then result.mage = true end
    if string.find(word, "^%d+[sg]$") or (tonumber(word) and COIN[words[i + 1]]) then result.price = true end
    local key = ALIAS[word]
    if not key and WEAK[word] then
      local before, after = words[i - 1], words[i + 1]
      if #words == 1 or LEAD_IN[before] or PORTAL[before] or POLITE[after] then key = WEAK[word] end
    end
    cities[i] = key or guess(word)
    if CORRECT[word] then result.correction = true end
  end
  for i = 1, #words do
    if cities[i] then
      local before, earlier = words[i - 1], words[i - 2]
      if NEGATE[before] or (BRIDGE[before] and NEGATE[earlier]) or (before == "of" and earlier == "instead") then
        seen[cities[i]] = true
        cities[i] = nil
      end
    end
  end
  for i = 1, #words do
    local key = cities[i]
    if key then
      local onward = cities[i + 2]
      if ORIGIN[words[i - 1]] or (LEAD_IN[words[i + 1]] and onward and onward ~= key) then
        result.origin = key
        if onward and onward ~= key then result.portal = true end
      end
    end
  end
  for i = 1, #words do
    local key = cities[i]
    if key and key ~= result.origin and not seen[key] then
      seen[key] = true
      result.dests = result.dests + 1
      result.dest = result.dest or key
      result.list[#result.list + 1] = key
    end
  end
  if string.find(text, " i can ", 1, true) or string.find(text, " can port you ", 1, true) then
    result.sellSoft = true
    result.buyWeak = nil
  end
  return result
end

function ns.IsChannelRequest(parsed)
  if not parsed.portal or parsed.sellHard then return false end
  if not (parsed.dest or parsed.mage or parsed.words <= 3) then return false end
  if parsed.dests > 1 and (parsed.price or parsed.sellSoft) then return false end
  if parsed.buyStrong then return true end
  if parsed.sellSoft or parsed.dests > 1 then return false end
  if parsed.buyWeak then return true end
  return parsed.dest ~= nil and parsed.words <= 4
end

function ns.IsWhisperRequest(parsed, known, advertised, offered)
  if not known and parsed.sellHard then return false end
  if parsed.portal or (offered or 0) > 0 then return true end
  local short = parsed.words <= 3
  if parsed.dest and short then return true end
  if known and (parsed.invite or parsed.dest or (parsed.affirm and short)) then return true end
  if advertised and (parsed.dest or (parsed.invite and short)) then return true end
  return false
end

function ns.Coins(copper)
  copper = math.max(0, math.floor(copper or 0))
  local gold = math.floor(copper / 10000)
  local silver = math.floor(copper % 10000 / 100)
  local rest = copper % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. "g" end
  if silver > 0 then parts[#parts + 1] = silver .. "s" end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. "c" end
  return table.concat(parts, " ")
end

function ns.ParseCoins(text)
  if type(text) ~= "string" then return nil end
  local lowered = string.lower(text)
  local total, found = 0, false
  for amount, unit in string.gmatch(lowered, "(%d+)%s*([gsc]?)") do
    local value = tonumber(amount)
    if unit == "g" then value = value * 10000 elseif unit == "c" then value = value else value = value * 100 end
    total = total + value
    found = true
  end
  if not found then return nil end
  return total
end

function ns.Fill(template, values)
  return (string.gsub(template, "{(%w+)}", function(name) return values[name] end))
end
