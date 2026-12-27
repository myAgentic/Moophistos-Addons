-- Passing on what was heard. EbonAPI's players say their talents once a day, and only those who are online right then hear them. So everybody with this addon tells the others what he has
-- heard, a little at a time: two players in one line, and the more of us there are, the longer until his next line. What somebody has said a short while ago isn't said again. Everybody's
-- own talents go along, so that they show up even without EbonAPI.
--   t;<letters of class and role><day>,<name>,<talents>,<glyphs>;<another one>;?
-- And whoever plays a class whose trees look different in the game than on the website says how they look, because the codes can't be read without that:
--   y;<letter of the class><tree>;<row, column and points of every talent>;?

local _, BN = ...

local floor, max, random = math.floor, math.max, math.random
local format, gmatch, match = string.format, string.gmatch, string.match

local AFTER = 75                        -- seconds after login
local PAUSE, EACH = 40, 9               -- seconds between two lines of yours, and more of them for every other player who's there
local QUIET = 2700                      -- so long nobody says the same again
local OWN = 3600                        -- how often you look at your own talents
local LONG = 48                         -- a name in other letters takes more than one sign for each

local Relay = {}

BN.Relay = Relay

local saidAt = {}                       -- who, class, role and day -> when it was in the channel last, whoever said it
local shapeAt = {}                      -- class and tree -> the same
local lineAt, ownAt = 0, -OWN
local waiting = false                   -- a line that hasn't had its turn yet

local function Key(name, letter, role, day)
  return name .. ":" .. letter .. role .. day
end

-- two that nobody has said for a while, yours first
local function Pick()
  local list, now = {}, GetTime()

  BN.Heard.Each(function(name, letter, role, day, tree, glyphs)
    local key = Key(name, letter, role, day)

    if tree ~= "" and #name <= LONG and now - (saidAt[key] or -QUIET) >= QUIET then
      list[#list + 1] = { key, format("%s%s%d,%s,%s,%s", letter, role, day, name, tree, glyphs) }

      if name == BN.name then
        list[1], list[#list] = list[#list], list[1]
        list.own = true
      end
    end
  end)

  if not list[1] then
    return nil
  end

  local first = list.own and 1 or random(#list)
  local second = #list > 1 and random(#list - 1) or nil

  second = second and (second >= first and second + 1 or second)

  return list[first], second and list[second]
end

local function Line()
  waiting = false

  local one, two = Pick()

  if not one then
    return nil
  end

  for _, entry in ipairs({ one, two }) do
    saidAt[entry[1]] = GetTime()
  end

  return "t;" .. BN.Channel.Sober(one[2]) .. ";" .. (two and BN.Channel.Sober(two[2]) .. ";" or "") .. "?"
end

BN.Channel.On("t", function(rest)
  if not BN.opt.setup then
    return
  end

  for entry in gmatch(rest, "([^;]+);") do
    local letter, role, day, name, tree, glyphs = match(BN.Channel.Unsober(entry), "^(%l)(%l)(%d%d%d%d%d),([^,%c|:]+),(%w*),(%w*)$")

    if letter and #name <= LONG and name ~= BN.name then
      saidAt[Key(name, letter, role, tonumber(day))] = GetTime()
      BN.Heard.Take(name, letter, role, tonumber(day), tree, glyphs)
    end
  end
end)

BN.Channel.On("y", function(rest, sender)
  local letter, tab, text = match(BN.Channel.Unsober(rest), "^(%l)([1-3]);(%w+);")

  if letter and BN.Heard.TakeShape(sender, letter, tonumber(tab), text) then
    shapeAt[letter .. tab] = GetTime()
  end
end)

-- how the trees of your class look, as long as nobody else has said it a while ago
local function Shape()
  waiting = false

  for _, one in ipairs(BN.Heard.Shapes()) do
    local key = one[1] .. one[2]

    if GetTime() - (shapeAt[key] or -QUIET) >= QUIET then
      shapeAt[key] = GetTime()

      return "y;" .. BN.Channel.Sober(key) .. ";" .. one[3] .. ";?"
    end
  end
end

local function Work()
  if not BN.opt.setup or UnitIsAFK("player") then
    return
  end

  BN.Channel.Want()

  local now, state = GetTime(), BN.Channel.State()

  if now - ownAt >= OWN then
    local letter, role, tree, glyphs = BN.Heard.Own()

    ownAt = now

    if letter then
      BN.Heard.Take(BN.name, letter, role, floor(time() / 86400), tree, glyphs)
    end
  end

  if (state == "in" or state == "asked") and not waiting and now >= lineAt then
    lineAt = now + max(PAUSE, BN.Channel.Others() * EACH) * (0.8 + 0.4 * random())
    waiting = true

    -- that comes first, because the others need it to read the rest
    BN.Channel.Say(function() return Shape() or Line() end)
  end
end

BN.Start(function()
  BN.After(AFTER, function() BN.Every(5, Work) end)
end)
