local _, ns = ...

ns.PORTALS = {
  {
    key = "stormwind", spell = 10059, name = "Stormwind", short = "SW",
    around = "Elwynn Forest", words = { "stormwind", "stormwin", "sw" },
  },
  {
    key = "ironforge", spell = 11416, name = "Ironforge", short = "IF",
    around = "Dun Morogh", words = { "ironforge", "ironforg", "forge" }, weak = { "if" },
  },
  {
    key = "darnassus", spell = 11419, name = "Darnassus", short = "Darn",
    around = "Teldrassil", words = { "darnassus", "darnasus", "darna", "darn" },
  },
  {
    key = "exodar", spell = 32266, name = "Exodar", short = "Exo",
    around = "Azuremyst Isle", words = { "exodar", "exo" },
  },
  { key = "theramore", spell = 49360, name = "Theramore", short = "Thera", words = { "theramore", "thera" } },
  {
    key = "orgrimmar", spell = 11417, name = "Orgrimmar", short = "Org",
    around = "Durotar", words = { "orgrimmar", "orgrimar", "ogrimmar", "orgri", "ogri", "ogrim", "org", "ogg", "og" },
  },
  {
    key = "undercity", spell = 11418, name = "Undercity", short = "UC",
    around = "Tirisfal Glades", words = { "undercity", "uc" },
  },
  {
    key = "thunderbluff", spell = 11420, name = "Thunder Bluff", short = "TB",
    around = "Mulgore", words = { "thunderbluff", "thunder", "bluff", "tb" },
  },
  {
    key = "silvermoon", spell = 32267, name = "Silvermoon", short = "SMC",
    around = "Eversong Woods", words = { "silvermoon", "silvermon", "smc" },
  },
  { key = "stonard", spell = 49361, name = "Stonard", words = { "stonard" } },
  {
    key = "shattrath", spell = 33691, name = "Shattrath", short = "Shatt",
    around = "Terokkar Forest", words = { "shattrath", "shattra", "shatt", "shat" },
  },
  { key = "shattrath", spell = 35717, name = "Shattrath", short = "Shatt", words = {} },
  {
    key = "dalaran", spell = 53142, name = "Dalaran", short = "Dala",
    around = "Crystalsong Forest", words = { "dalaran", "dala", "dal" },
  },
}

local byKey = {}
for _, portal in ipairs(ns.PORTALS) do
  byKey[portal.key] = byKey[portal.key] or portal
end

function ns.PortalByKey(key)
  return key and byKey[key] or nil
end

function ns.PortalBySpell(spell)
  for _, portal in ipairs(ns.PORTALS) do
    if portal.spell == spell then return portal end
  end
  return nil
end
