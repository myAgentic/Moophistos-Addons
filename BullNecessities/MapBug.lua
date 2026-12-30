-- Reports about the map over the screen (Moophisto's order, December 30, 2026). It's still a beta, so whoever sees a wrong way, or a game that stutters with it, says so with one click in the small window next to
-- the map (ViewOver.lua). A wrong way can only be put right when it's clear where it was, so a report has the dungeon, the place, the boss that it led to, the next points of the way and your last steps, and one
-- about stutters how fast the game ran. There's nothing out of the chat in it, and no other name than that of the character it comes from. It goes to Moophisto over the hidden channel that all of his addons are in, and waits until he's there.
-- /bull reports shows them ready to copy: him all that he got, and everybody else his own.
--
--   mapbug;<number>;<report>;?      from whoever reports, again from time to time until he has it
--   mapgot;<number>;?               he has it
--   maphere;?                       he's here, so whoever waits says it again

local _, BN = ...
local CreateFrame = MooSize.Frame

local floor, format, gsub, match, max, random, sub = math.floor, string.format, string.gsub, string.match, math.max, math.random, string.sub

local AGAIN, SOON, HERE = 600, 45, 900  -- seconds until a report goes out once more, the shortest time between two of them, and between two "I'm here"
local PAUSE = 20                        -- seconds between two reports about the same thing
local OWN, MOST = 6, 120                -- so many of your own are kept, and so many does Moophisto keep
local LONG = 200                        -- letters of a report. A line of the game's chat takes 255.
local STEP, STEPS, AHEAD = 6, 12, 5     -- yards between two of your steps, how many of them, and how many points of the way
local LAPSE = 10                        -- seconds over which it's measured how fast the game runs
local SLOW = 2.5                        -- a picture that takes so many times as long as the others is a stutter

local Bug = {}

BN.MapBug = Bug

local walked = {}                       -- your last steps: { x, y, z }, the newest one last
local watch                             -- the frame that measures the pictures
local count, sum, worst, slow = 0, 0, 0, 0
local pace                              -- the last measurement: { pictures a second, the longest one in ms, how many were slow }
local lastAt = {}                       -- kind -> when you've reported it
local saidAt, hereAt, news = -999, -999, 0

local function Mine()
  return BN.Bell.CanRing()
end

local function Own()
  return BN.Under(BN.db, "mapbugs")
end

local function Got()
  return BN.Under(BN.db, "mapgot")
end

-- Making one

-- places as steps from the one before, that takes fewer letters
local function Chain(list, x, y, z)
  local parts = {}

  for _, one in ipairs(list) do
    local a, b, c = floor(one[1] - x + 0.5), floor(one[2] - y + 0.5), floor((one[3] or z) - z + 0.5)

    parts[#parts + 1] = format("%d,%d,%d", a, b, c)
    x, y, z = x + a, y + b, z + c
  end

  return parts
end

-- the report as it's sent: kind/version/map/floor/place/boss/pace/settings/the way/your steps
local function Make(kind)
  local x, y, z = BN.Over.World()
  local goal, _, file, level = BN.Over.Goal()
  local ahead, behind = {}, {}

  if x then
    z = z or 0

    local at = { floor(x + 0.5), floor(y + 0.5), floor(z + 0.5) }

    for index, one in ipairs(BN.Halls.Way(x, y, z, level) or {}) do
      if index > 1 and #ahead < AHEAD then
        ahead[#ahead + 1] = one
      end
    end

    for index = #walked, 1, -1 do
      -- the last one is often the place itself
      if index < #walked or (walked[index][1] - x) ^ 2 + (walked[index][2] - y) ^ 2 > 4 then
        behind[#behind + 1] = walked[index]
      end
    end

    ahead, behind = Chain(ahead, at[1], at[2], at[3]), Chain(behind, at[1], at[2], at[3])
  end

  -- without the server's own position it's the place on the map
  local px, py = GetPlayerMapPosition("player")
  local place = x and format("%d,%d,%d", floor(x + 0.5), floor(y + 0.5), floor(z + 0.5)) or px and px > 0 and format("%.3f,%.3f", px, py) or ""
  local head = table.concat({ kind, BN.VERSION or "?", file or GetMapInfo() or "?", level or 0, place,
    goal and sub(gsub(goal.name or "", "[/;?|%c]", " "), 1, 28) or "", pace and format("%d,%d,%d", pace[1], pace[2], pace[3]) or "",
    format("%d,%d,%d", BN.opt.oversize or 0, BN.opt.overzoom or 0, BN.opt.overalpha or 0) }, "/")
  local room = LONG - #head - 2
  local lists = { "", "" }

  -- as many of them as there's room for, in turn, the nearest ones first
  for index = 1, max(#ahead, #behind) do
    for which, list in ipairs({ ahead, behind }) do
      local one = list[index]

      if one and room - #one - 1 >= 0 then
        lists[which], room = lists[which] .. (index > 1 and " " or "") .. one, room - #one - 1
      elseif one then
        list[index + 1] = nil
      end
    end
  end

  return head .. "/" .. lists[1] .. "/" .. lists[2]
end

-- places again, as words
local function Places(text, x, y, z)
  local list = {}

  for a, b, c in string.gmatch(text or "", "(%-?%d+),(%-?%d+),(%-?%d+)") do
    x, y, z = x + a, y + b, z + c
    list[#list + 1] = format("%d,%d,%d", x, y, z)
  end

  return table.concat(list, " ")
end

-- one report in words that can be read, also by whoever puts the way right
function Bug.Words(report, name, at)
  local kind, version, file, level, place, boss, speed, look, ahead, behind = match(report, "^(%a)/([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)$")

  if not kind then
    return nil
  end

  local x, y, z = match(place, "^(%-?%d+),(%-?%d+),(%-?%d+)$")
  local fps, long, slow_ = match(speed, "^(%d+),(%d+),(%d+)$")
  local size, zoom, solid = match(look, "^(%d+),(%d+),(%d+)$")
  local lines = { format("%s: %s, floor %s, BN %s%s%s", kind == "s" and "It stutters" or "Wrong way", file, level, version, name and ", from " .. name or "", at and date(", %Y-%m-%d %H:%M", at) or "") }

  if place ~= "" then
    lines[#lines + 1] = format("at %s%s%s", place, x and "" or " of the map", boss ~= "" and ", next is " .. boss or "")
  end

  if x and ahead ~= "" then
    lines[#lines + 1] = "the way goes on: " .. Places(ahead, x, y, z)
  end

  if x and behind ~= "" then
    lines[#lines + 1] = "came from: " .. Places(behind, x, y, z)
  end

  if fps then
    lines[#lines + 1] = format("%s pictures a second, the longest one %s ms, %s slow ones in %d s", fps, long, slow_, LAPSE)
  end

  if size then
    lines[#lines + 1] = format("map: size %s, close %s, solid %s", size, zoom, solid)
  end

  return table.concat(lines, "\n")
end

-- Sending

-- the next one of yours that he doesn't have yet
local function Next()
  for _, one in ipairs(Own()) do
    if not one.got then
      return one
    end
  end
end

local function Say()
  local one = Next()

  if one then
    saidAt = GetTime()
    MooHerd:Tell(function() return not one.got and format("mapbug;%s;%s;?", one.id, BN.Channel.Sober(one.report)) or nil end)
  end
end

local function Keep(list, one, most)
  list[#list + 1] = one

  while #list > most do
    table.remove(list, 1)
  end
end

-- One click. kind: "w" for a wrong way, "s" for stutters. Gives back whether there's a new report.
function Bug.Send(kind)
  if lastAt[kind] and GetTime() - lastAt[kind] < PAUSE then
    BN.Say("That one is on its way already.")
    return false
  end

  lastAt[kind] = GetTime()

  local one = { id = format("%x%04x", time(), random(65536) - 1), report = Make(kind), at = time() }

  if Mine() then
    -- his own go right into his list
    one.got = true
    Keep(Got(), { id = one.id, report = one.report, name = UnitName("player"), at = one.at }, MOST)
    BN.Say("It's in your list: /bull reports.")
  else
    Keep(Own(), one, OWN)
    Say()
    BN.Say("Thank you! It goes to Moophisto with the dungeon, your place and the way, as soon as he's online. If you'd like to tell more about it: /bull reports has it ready to paste into Discord.")
  end

  BN.Changed()

  return true
end

-- all of them as one text, the newest first
function Bug.Text()
  local list, parts = Mine() and Got() or Own(), {}

  for index = #list, 1, -1 do
    parts[#parts + 1] = Bug.Words(list[index].report, Mine() and list[index].name or nil, list[index].at)
  end

  return table.concat(parts, "\n\n"), #parts
end

-- /bull reports
function Bug.Show()
  local text, many = Bug.Text()

  if many == 0 then
    BN.Say("There are no reports about the map over the screen. The small window next to it has two buttons for them.")
    return
  end

  news = 0
  BN.UI.CodeBox(BN.Speak("Reports about the map: %d", many), "Ctrl+C copies all of it. In Discord it goes into the thread of the addon, or in a message to ibryguy.", text)
end

-- how fast the game ran in the last seconds: pictures a second, the longest one in ms, and how many were slow
function Bug.Pace()
  return pace
end

BN.Start(function()
  watch = CreateFrame("Frame")
  watch:Hide()
  watch:SetScript("OnUpdate", function(_, elapsed)
    local usual = count > 20 and sum / count or nil

    count, sum = count + 1, sum + elapsed
    worst = max(worst, elapsed)
    slow = slow + (usual and elapsed > usual * SLOW and 1 or 0)

    if sum >= LAPSE then
      pace = { floor(count / sum + 0.5), floor(worst * 1000 + 0.5), slow }
      count, sum, worst, slow = 0, 0, 0, 0
    end
  end)

  MooHerd:Listen("mapbug", function(rest, sender)
    local id, report = match(rest, "^(%x+);([^;]*);")

    if not Mine() or not id then
      return
    end

    MooHerd:Tell(format("mapgot;%s;?", id))
    report = BN.Channel.Unsober(report)

    for _, one in ipairs(Got()) do
      if one.id == id then
        return
      end
    end

    if Bug.Words(report) then
      Keep(Got(), { id = id, report = report, name = sender, at = time() }, MOST)
      news = news + 1
    end
  end)

  MooHerd:Listen("mapgot", function(rest)
    local id = match(rest, "^(%x+);")

    for _, one in ipairs(Own()) do
      if one.id == id then
        one.got = true
      end
    end
  end)

  MooHerd:Listen("maphere", function()
    if Next() then
      BN.After(2 + random() * 20, function()
        if GetTime() - saidAt > SOON then
          Say()
        end
      end)
    end
  end)

  BN.Every(1, function()
    local on = BN.Over.Shown() and BN.Over.Inside() and true or false

    if on ~= (watch:IsShown() and true or false) then
      count, sum, worst, slow = 0, 0, 0, 0
      BN.UI.Show(watch, on)
    end

    if on then
      local x, y, z = BN.Over.World()
      local last = walked[#walked]

      if x and (not last or (x - last[1]) ^ 2 + (y - last[2]) ^ 2 + ((z or 0) - last[3]) ^ 2 >= STEP ^ 2) then
        Keep(walked, { x, y, z or 0 }, STEPS)
      end
    end
  end)

  BN.Every(15, function()
    if not MooHerd:Inside() then
      return
    end

    if Mine() and GetTime() - hereAt > HERE then
      hereAt = GetTime()
      MooHerd:Tell("maphere;?")
    elseif not Mine() and Next() and GetTime() - saidAt > (saidAt < 0 and 0 or AGAIN) and not UnitIsAFK("player") then
      Say()
    end

    if news > 0 and not UnitAffectingCombat("player") then
      BN.Say("New reports about the map over the screen: %d. /bull reports shows them.", news)
      news = 0
    end
  end)
end)

BN.On("PLAYER_ENTERING_WORLD", function() walked, pace = {}, nil end)
