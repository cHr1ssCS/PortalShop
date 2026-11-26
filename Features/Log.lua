local _, ns = ...

local Log = {}
ns.Log = Log

local LOG_MAX = 100
local LOG_TEXT = 140

function Log.Add(where, sender, message, result)
  local list = ns.db.global.log
  list[#list + 1] = {
    at = date("%H:%M:%S"),
    where = where,
    from = sender,
    text = string.sub(message, 1, LOG_TEXT),
    result = result,
  }
  while #list > LOG_MAX do table.remove(list, 1) end
end

function Log.Entries()
  return ns.db.global.log
end

function Log.Text(header)
  local lines = { header }
  for _, e in ipairs(Log.Entries()) do
    lines[#lines + 1] = string.format("%s %s %s: \"%s\" %s", e.at, e.where, e.from, e.text, e.result)
  end
  return table.concat(lines, "\n")
end
