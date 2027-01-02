-- Two small helpers for the build that you follow. The first: at level 1, before a new life has begun, Ebonhold lets you switch learned tomes on and off. An Echo whose tome is off never comes up. So
-- this switches off what the build doesn't want, and the right ones come more often. The second: a small list with the Echoes of the build, to have on the screen while you level.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local Echoes = BN.Echoes
local format = string.format

-- Tomes

local STEP = 0.35                       -- seconds between two of them. The server gets one request for each.
local SETTLE = 6                        -- seconds after the login or a new life, so that the server's list has come

local Little = {}

BN.Little = Little

local declined                          -- the build and the life that you've said no for
local line                              -- the tomes that are still to be switched
local since = 0

-- What to switch for a build: { { id, name, on = shall it be on }, ... }, and how many of those go off. Only at level 1, and only tomes that this character has learned.
function Little.Tomes(build)
  local service, list, off = BN.Part("PerkService"), {}, 0
  local found = type(service) == "table" and BN.Call(service.GetDiscoveredEchoes)

  if UnitLevel("player") ~= 1 or type(found) ~= "table" or not service.ToggleTomeEcho or not service.IsTomeEchoDisabled or not build or not build.echoes[1] then
    return list, 0
  end

  for _, echo in ipairs(Echoes.All().list) do
    for _, id in pairs(echo.tome and echo.ids or {}) do
      if found[id] and Echoes.TomeOf(echo) == id then
        local wanted, is = BN.HasEcho(build, echo.group) ~= nil, not BN.Call(service.IsTomeEchoDisabled, id)

        if wanted ~= is then
          list[#list + 1] = { id = id, name = echo.name, on = wanted }
          off = off + (wanted and 0 or 1)
        end
      end
    end
  end

  table.sort(list, function(a, b) return a.name < b.name end)

  return list, off
end

local function Work()
  local one = line and table.remove(line, 1)

  if not one or UnitLevel("player") ~= 1 then
    line = nil
    BN.Changed()
  else
    BN.Call(BN.Part("PerkService", "ToggleTomeEcho"), one.id)
    BN.After(STEP, Work)
  end
end

function Little.Switch(build)
  local list, off = Little.Tomes(build)

  if line or not list[1] then
    return
  end

  line = list
  Work()
  BN.Say(off == #list + 1 and BN.Speak("%s off for this life, because your build doesn't want them. Until you're level 2 Ebonhold's Echo journal can switch them on again.", BN.Tongue(BN.Plural(off, "tome is", "tomes are"))) or BN.Speak(
    "%d tomes off and %d on for this life, the way your build wants it. Until you're level 2 Ebonhold's Echo journal can change that.", off, #list + 1 - off))
end

local function Names(list)
  local names = {}

  for index, one in ipairs(list) do
    names[index] = one.name
  end

  return table.concat(names, ", ", 1, math.min(#names, 4)) .. (#names > 4 and " ..." or "")
end

local function Look()
  local build = BN.Build()

  if UnitLevel("player") ~= 1 or BN.Traveling() then
    since = GetTime()
    return
  elseif not BN.opt.tomes or not build or BN.MyOwn.On() or line or GetTime() - since < SETTLE or declined == build.id or BN.HasSoon("tomes") or UnitAffectingCombat("player") then
    return
  end

  local list, off = Little.Tomes(build)

  if list[1] then
    BN.Soon({ key = "tomes", text = format("Switching %s", BN.Plural(#list, "tome")), why = off > 0 and format("off, because %s doesn't want: %s", build.name, Names(list)) or format("on, because %s wants: %s", build.name,
      Names(list)), seconds = 8, run = function() Little.Switch(BN.Build()) end, stop = function() declined = build.id end })
  end
end

-- The small list

local WIDE, ROWS, HIGH = 206, 12, 15
local small

local function Paint(row, item)
  row.name:SetText(Echoes.Color(item.name, item.quality))
  row.name:SetAlpha(item.full and 0.45 or 1)
  row.count:SetText((item.full and UI.GREEN or item.have > 0 and UI.WHITE or UI.EMBER) .. item.words .. "|r")
  UI.Show(row.lock, item.kept)
end

local function Items(build)
  local mine, missing, there = Echoes.Mine(), {}, {}
  local _, _, locked = BN.Locks.State()

  for _, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo then
      local have, asked = Echoes.Have(mine, wish), wish.n or 0
      -- "as many as you can get" is fine with the first one, and it still says how many there can be
      local most = Echoes.Asked(wish, build.class)
      local item = { name = echo.name, quality = echo.best, spell = echo.ids[echo.best], have = have, yours = have, full = have >= (asked > 0 and most or 1), words = most > 1 and have .. "/" .. most or have > 0 and "1" or "0",
        kept = locked[wish.g] ~= nil }

      table.insert(item.full and there or missing, item)
    end
  end

  local count = #missing

  for _, item in ipairs(there) do
    missing[#missing + 1] = item
  end

  return missing, count
end

local function Build()
  small = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesLittle", UIParent))
  small:SetWidth(WIDE)
  small:SetHeight(ROWS * HIGH + 29)
  UI.Sizable(small, "tally")
  UI.Place(small, "tally", -330, 60)
  UI.Drag(small, "tally")
  small:SetFrameStrata("MEDIUM")
  UI.Fill(small, 0.075, 0.057, 0.1, 0.8)
  UI.Edge(small, 0.5)
  small.title = UI.Line(small, "GameFontNormalSmall", 8, -7, WIDE - 74)
  small.count = UI.Line(small, "GameFontHighlightSmall", WIDE - 84, -7, 60, "RIGHT")

  local cross = UI.Button(small, "", WIDE - 19, -4, 15, function() Little.Show(false) end, "quiet", 15)

  UI.Art(cross, "Cross", 2, -2, 11, 11, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  UI.Tip(cross, "Close", "/bull list brings it back, and so does the button \"On my screen\" of By the Tomes.")
  small.list = UI.List(small, 4, -24, WIDE - 8, ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 4, -2, WIDE - 76)
    row.count = UI.Line(row, "GameFontHighlightSmall", WIDE - 60, -2, 38, "RIGHT")
    row.lock = UI.Art(row, "Lock", WIDE - 71, -2, 10, 10, "OVERLAY")
    row.lock:SetVertexColor(1, 0.8, 0.32)
  end, Paint, function() BN.OpenPage("tomes") end)
end

function Little.Show(on)
  if on and not BN.Build() then
    BN.Say("Follow a build first, on the page By the Tomes. Then this list shows its Echoes.")
    BN.OpenPage("tomes")
    return
  end

  BN.opt.tally = on and true or false
  BN.Changed()
end

local function Draw()
  local build = BN.Build()

  if BN.opt.tally and build and not small then
    Build()
  end

  if small then
    UI.Show(small, BN.opt.tally and build)

    if small:IsShown() then
      local list, missing = Items(build)

      small.title:SetText(build.name)
      small.count:SetText(missing > 0 and BN.Speak("%d missing", missing) or UI.GREEN .. BN.Tongue("complete") .. "|r")
      small.list:Set(list, "No Echoes in it.")
    end
  end
end

BN.Start(function()
  since = GetTime()
  BN.View(Draw)
  BN.Every(2, Look)
end)
