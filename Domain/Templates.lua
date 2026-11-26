local _, ns = ...

local Templates = {}
ns.Templates = Templates

local CHAT_LIMIT = 255

function Templates.Fill(template, values)
  return (string.gsub(template, "{(%w+)}", function(name) return values[name] end))
end

function Templates.ChatLine(template, values)
  return string.sub(Templates.Fill(template, values), 1, CHAT_LIMIT)
end

function Templates.FirstName(name)
  return string.match(name or "", "^(%S+)") or name or ""
end

function Templates.ChannelBase(name)
  return string.match(name, "^(.-)%s+%-%s+") or name
end

function Templates.List(names, last)
  if #names < 2 then return names[1] or "" end
  local copy = {}
  for i = 1, #names - 1 do copy[i] = names[i] end
  return table.concat(copy, ", ") .. last .. names[#names]
end

function Templates.IsBlank(text)
  return string.gsub(text or "", "%s+", "") == ""
end
