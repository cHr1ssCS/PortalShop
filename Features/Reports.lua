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
