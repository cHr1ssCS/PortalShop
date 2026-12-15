local _, ns = ...

local UI = ns.UI
local C = UI.C
local Settings = UI.Settings

local Kit = {}
UI.OptionsKit = Kit

Kit.WIDTH = ns.Hub.BODY_WIDTH
Kit.PAD = 24
Kit.GAP = 32
Kit.EDGE = 14
Kit.COLUMN = (Kit.WIDTH - Kit.PAD * 2 - Kit.GAP) / 2
Kit.LEFT = Kit.PAD
Kit.RIGHT = Kit.PAD + Kit.COLUMN + Kit.GAP
Kit.TOP = 8
Kit.FIELD_HEIGHT = 30
Kit.SWITCH_HEIGHT = 30
Kit.SECTION_GAP = 12
Kit.EXTRAS = {}

local HEADING_HEIGHT = 24
local CARD_INSET = Kit.PAD - Kit.EDGE
local CARD_TOP = 8
local CARD_BOTTOM = 6

local refreshers = {}

function Kit.Profile()
  return ns.db.profile
end

function Kit.OnRefresh(show)
  refreshers[#refreshers + 1] = show
  return show
end

function Kit.RefreshAll()
  for _, show in ipairs(refreshers) do show() end
end

function Kit.Field(parent, x, y, width, read, write, color)
  local box = UI.Field(parent, width, Kit.FIELD_HEIGHT, color)
  box:SetPoint("TOPLEFT", x, -y)
  local function show()
    box:SetText(read())
    box:SetCursorPosition(0)
  end
  local function commit()
    write(box:GetText())
    show()
    Settings.Changed()
  end
  box:SetScript("OnEnterPressed", function(self)
    commit()
    self:ClearFocus()
  end)
  box:HookScript("OnEditFocusLost", commit)
  box:SetScript("OnEscapePressed", function(self)
    show()
    self:ClearFocus()
  end)
  Kit.OnRefresh(function() if not box:HasFocus() then show() end end)
  return box
end

local Column = {}
Column.__index = Column

function Kit.Column(parent, x, y)
  return setmetatable({ parent = parent, x = x, y = y }, Column)
end

function Column:Take(height)
  local y = self.y
  self.y = self.y + height
  return y
end

function Column:Caption(text, color, width)
  local line = UI.Label(self.parent, 13, color or C.dim)
  line:SetPoint("TOPLEFT", self.x, -self.y)
  line:SetText(text)
  if width then UI.Wrapped(line, width) end
  return line
end

function Column:Heading(text)
  local line = UI.Title(self.parent, 12, C.accent)
  line:SetPoint("TOPLEFT", self.x, -(self:Take(HEADING_HEIGHT) + 2))
  line:SetText(string.upper(text))
end

function Column:Switch(entry)
  local button = UI.Switch(self.parent, Kit.COLUMN + 12, Kit.SWITCH_HEIGHT, entry.text, entry.hint)
  button:SetPoint("TOPLEFT", self.x - 6, -self:Take(Kit.SWITCH_HEIGHT))
  Kit.OnRefresh(function() button.Set(Settings.IsOn(entry)) end)
  button:SetScript("OnClick", function() Settings.Turn(entry, not Settings.IsOn(entry)) end)
  local extra = entry.key and Kit.EXTRAS[entry.key]
  if extra then extra(button) end
end

function Column:Card(title, fill)
  local card = CreateFrame("Frame", nil, self.parent)
  card:SetPoint("TOPLEFT", self.x - CARD_INSET, -self.y)
  card:SetWidth(Kit.COLUMN + CARD_INSET * 2)
  UI.Card(card, 8)
  local inner = Kit.Column(card, CARD_INSET, CARD_TOP)
  inner:Heading(title)
  fill(inner)
  local height = inner.y + CARD_BOTTOM
  card:SetHeight(height)
  self:Take(height + Kit.SECTION_GAP)
  return card
end

function Column:Section(title, entries)
  return self:Card(title, function(inner)
    for _, entry in ipairs(entries) do
      if entry.build then entry.build(inner) else inner:Switch(entry) end
    end
  end)
end
