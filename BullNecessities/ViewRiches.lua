-- Who has the most cowpies: the first three stand on a podium, all others are in the list next to it. Two more lists are for the biggest win, and for those who owe Moophisto the most. Who's on them and why
-- nothing borrowed counts, see Riches.lua.

local _, BN = ...

local UI, Casino, Doll, Floor, Riches, Tokens, Wardrobe = BN.UI, BN.Casino, BN.Doll, BN.Floor, BN.Riches, BN.Tokens, BN.Wardrobe

local TOP = 30                          -- below the three tabs
local LEFT, RIGHT, HIGH = 398, 322, 446
local SCENE, UNIT, BASE = 336, 104, 292 -- the picture with the podium: how high, how big one unit is, and how far down the podium stands
local STEPS = { { 0, 0.62 }, { -0.88, 0.42 }, { 0.88, 0.28 } }      -- the first in the middle, the second at the left: where, and how high
local NAMES = { { 0.5, 1, 0.83, 0.45 }, { 0.17, 0.85, 0.88, 0.93 }, { 0.83, 0.93, 0.68, 0.48 } }
local GLAD = { "win", "good", "good" }

Riches.STEPS = STEPS

local part = { seats = {} }
local by = "own"

-- Moophisto's side: with his key he can take somebody off all three lists, and let them back in
local function Throw(one)
  UI.Ask("Take somebody off the leaderboard", BN.Speak("%s isn't on any of the three lists any more, on nobody's screen. The cowpies stay. You can let them back in at any time.", one.name), "Take off", function()
    Riches.Throw(one.mark, one.name)
  end, "Cancel", true)
end

local function Back(mark)
  for _, one in ipairs(Riches.Thrown()) do
    if one[1] == mark then
      UI.Ask("Back on the leaderboard", BN.Speak("%s is on the lists again, as soon as the others have heard of it.", one[2]), "Let back in", function() Riches.Throw(mark, nil) end, "Cancel")
    end
  end
end

local function Scene(box)
  local back = box:CreateTexture(nil, "BACKGROUND")
  local wide, high = LEFT / UNIT, SCENE / UNIT

  -- a piece of the floor with its wall, where the three sevens hang
  back:SetTexture(BN.ART .. "Floor\\ground2")
  back:SetPoint("TOPLEFT", 1, -1)
  back:SetWidth(LEFT - 2)
  back:SetHeight(SCENE - 1)
  back:SetTexCoord((17.2 - 11 - wide / 2) / 11, (17.2 - 11 + wide / 2) / 11, 0, high / Floor.HIGH)

  local at = Floor.THINGS.podium
  local steps = CreateFrame("Frame", nil, box)
  local art = steps:CreateTexture(nil, "ARTWORK")

  steps:SetPoint("TOPLEFT", LEFT / 2 + at[7] * UNIT, -(BASE - at[8] * UNIT))
  steps:SetWidth(at[5] * UNIT)
  steps:SetHeight(at[6] * UNIT)
  art:SetAllPoints()
  art:SetTexture(BN.ART .. "Floor\\things")
  art:SetTexCoord(at[1], at[2], at[3], at[4])

  for index, step in ipairs(STEPS) do
    local seat = {}

    seat.x, seat.y = LEFT / 2 + step[1] * UNIT, -(BASE - step[2] * Doll.CE * UNIT)
    seat.doll = UI.Doll(box, seat.x, seat.y, UNIT * 0.86)
    -- the one in the middle stands in front of the other two
    seat.doll:Level(box:GetFrameLevel() + (index == 1 and 60 or 4 + index * 14))
    seat.name = UI.Line(box, "GameFontNormal", NAMES[index][1] * LEFT - 64, -SCENE - 10, 128, "CENTER")
    seat.name:SetTextColor(NAMES[index][2], NAMES[index][3], NAMES[index][4])
    seat.value = UI.Line(box, "GameFontHighlight", NAMES[index][1] * LEFT - 64, -SCENE - 28, 128, "CENTER")
    part.seats[index] = seat
  end
end

local function Build(frame)
  part.lists = UI.Choice(frame, 0, 0, { { "own", "Most cowpies", 150 }, { "best", "Biggest win", 150 }, { "debt", "Biggest Moogenerates", 180 } }, function() return by end, function(value) by = value end, 24, true)

  local box = UI.Box(frame, 0, -TOP, LEFT, HIGH, 1, 0.4)

  Scene(box)
  part.mine = UI.Label(box, "GameFontHighlight", 14, -SCENE - 58, LEFT - 28, "CENTER")
  part.what = UI.Label(box, "GameFontHighlightSmall", 14, -SCENE - 80, LEFT - 28, "CENTER")
  part.what:SetTextColor(0.72, 0.67, 0.74)

  local list = UI.Box(frame, LEFT + 12, -TOP, RIGHT, HIGH, 1, 0.4)

  part.list = UI.List(list, 6, -8, RIGHT - 12, 11, 36, function(row)
    row.place = UI.Line(row, "GameFontNormal", 2, -11, 24, "RIGHT")
    row.bust = UI.Bust(row, 48, -34, 30, 0.7, 40, 32)
    row.bust.slow, row.bust.calm = true, true
    row.name = UI.Line(row, "GameFontNormal", 74, -5, 128)
    row.title = UI.Line(row, "GameFontHighlightSmall", 74, -20, 128)
    row.title:SetTextColor(0.98, 0.72, 0.86)
    row.value = UI.Line(row, "GameFontHighlight", 200, -11, 74, "RIGHT")
    row.pie = UI.Art(row, "Cowpie", 277, -10, 16, 16)
  end, function(row, item)
    local title = Tokens.Title(Tokens.Level(item.debt))

    row.place:SetText(tostring(item.place))
    row.bust:Letters(item.looks)
    BN.Verbatim(row.name, item.name)
    row.name:SetTextColor(1, item.me and 0.83 or 1, item.me and 0.45 or 1)
    row.title:SetText(title or "")
    row.value:SetText(BN.Number(item.value))
  end, function(item, which, row)
    if which ~= "RightButton" or item.me then
      return
    elseif not BN.Bell.CanRing() then
      return Casino.Whisper(item.name)
    end

    row.set = function(what)
      if what == "off" then
        Throw(item)
      else
        Casino.Whisper(item.name)
      end
    end
    UI.Menu(row, { { "whisper", "Whisper" }, { "off", "Take off the leaderboard" } }, nil, 180)
  end)
  part.empty = UI.Label(list, "GameFontHighlight", 30, -150, RIGHT - 60, "CENTER")
  part.empty:SetTextColor(0.72, 0.67, 0.74)
  part.foot = UI.Label(list, "GameFontHighlightSmall", 12, -HIGH + 34, RIGHT - 24, "CENTER")
  part.foot:SetTextColor(0.72, 0.67, 0.74)
  part.back = UI.Button(list, "", RIGHT - 142, -HIGH + 30, 130, function(self)
    local names = {}

    for index, one in ipairs(Riches.Thrown()) do
      names[index] = { one[1], one[2] }
    end

    self.set = Back
    UI.Menu(self, names, nil, 160)
  end, "quiet", 20)
  UI.Tip(part.back, "Taken off the leaderboard", "Only you see this button. A click shows who it is, and a click on a name lets them back in.")
end

local function Refresh()
  local list, mine = Riches.List(by)

  part.lists:Refresh()

  for index, seat in ipairs(part.seats) do
    local one = list[index]

    UI.Show(seat.doll, one)
    seat.name:SetText("")
    seat.value:SetText("")

    if one then
      seat.doll:Letters(one.looks)
      BN.Verbatim(seat.name, one.name)
      seat.value:SetText(BN.Number(one.value))
      seat.pet = Doll.Pet(seat.pet, one.looks, part.seats[1].doll.parent, seat.x + (index == 1 and 34 or 32), seat.y - 4, UNIT * 0.8)

      if seat.pet then
        seat.pet:Level(seat.doll.level + 12)
      end

      if seat.who ~= one.mark .. by then
        seat.who = one.mark .. by
        seat.doll:Always(by == "debt" and ({ "allin", "loss", "bad" })[index] or GLAD[index])
        seat.doll:Do(by == "debt" and "idle" or index == 1 and "cheer" or index == 2 and "wave" or "clap")
      end
    elseif seat.pet then
      seat.pet:Hide()
    end
  end

  if BN.Bell.Boss() then
    part.mine:SetText("You're the bank, so none of your characters is on these lists")
  elseif Riches.IsOut() then
    part.mine:SetText("Moophisto has taken you off this list")
  elseif not mine then
    part.mine:SetText(by == "own" and "Nothing of what you have is really yours" or by == "best" and "You haven't won anything yet" or "You owe him nothing")
  elseif mine.place == 1 then
    part.mine:SetText(by == "debt" and "Nobody owes him more than you" or "You're at the top!")
  else
    part.mine:SetText(BN.Speak("You're number %d. %s more, and you pass the next one.", mine.place, BN.Number(mine.more)))
  end

  part.what:SetText(by == "own" and "What's borrowed from Moophisto doesn't count, and neither does what you've spent." or by == "best" and "The most that one single round has brought." or "What one owes to Moophisto. Only a number, no gold.")
  part.list:Set(list)

  -- Moophisto's own line below the list
  local boss = BN.Bell.CanRing()
  local thrown = boss and #Riches.Thrown() or 0

  part.foot:SetWidth(RIGHT - (thrown > 0 and 160 or 24))
  part.foot:SetText(boss and "A right-click takes somebody off all of these lists." or "Everybody that you've heard of in the last three weeks.")
  UI.Show(part.back, thrown > 0)
  part.back:Words(BN.Speak("Taken off: %d", thrown))
  UI.Show(part.empty, not list[1])
  part.empty:SetText(by == "debt" and "Nobody owes him anything. That can't stay like this." or "Nobody yet")
end

Casino.Views = Casino.Views or {}
Casino.Views.riches = { build = Build, refresh = Refresh, busy = function() return false end,
  parts = function() return { lists = part.lists and part.lists.buttons, podium = part.seats[1] and part.seats[1].doll, list = part.list } end, all = part }
