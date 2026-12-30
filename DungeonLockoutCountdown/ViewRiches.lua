-- Who has the most net winnings: the first three stand on a podium, all others are in the list next to it. Three more lists are for a contest, for the biggest win, and for those who owe Moophisto the
-- most. What counts for them is in Riches.lua. Moophisto begins a contest here, and he sees more about each player, so that he knows who has really won.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Doll, Floor, Riches, Scores, Tokens, Wardrobe = BN.UI, BN.Casino, BN.Doll, BN.Floor, BN.Riches, BN.Scores, BN.Tokens, BN.Wardrobe

local TOP = 30                          -- below the three tabs
local LEFT, RIGHT, HIGH = 398, 322, 446
local SCENE, UNIT, BASE = 336, 104, 292 -- the picture with the podium: how high, how big one unit is, and how far down the podium stands
local STEPS = { { 0, 0.62 }, { -0.88, 0.42 }, { 0.88, 0.28 } }      -- the first in the middle, the second at the left: where, and how high
local NAMES = { { 0.5, 1, 0.83, 0.45 }, { 0.17, 0.85, 0.88, 0.93 }, { 0.83, 0.93, 0.68, 0.48 } }
local GLAD = { "win", "good", "good" }

Riches.STEPS = STEPS

local part = { seats = {} }
local by                                -- one of the lists. The contest comes first, as long as there is one.
local HOUR = 7                          -- a contest ends at this hour, when he doesn't say another one
local PRIZES = { 100, 50, 25, 25 }     -- for the first three, and for whoever owes him the most
local form                              -- the small window in which he begins one
local owes                              -- { name, how much }: the biggest Moogenerate, as it stands in a contest

-- Moophisto's side: with his key he can take somebody off all lists, and let them back in
local function Throw(one)
  UI.Ask("Take somebody off the leaderboard", BN.Speak("%s isn't on any of these lists any more, on nobody's screen. The cowpies stay. You can let them back in at any time.", one.name), "Take off", function()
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

-- also below zero
local function Signed(number)
  return number < 0 and "-" .. BN.Number(-number) or BN.Number(number)
end

-- what one sees about a player: how many rounds that were, and for how many cowpies
local function Rounds(item)
  if by == "cup" then
    if item.me then
      return select(2, Riches.CupNet()), select(3, Riches.CupNet())
    end

    return item.his and item.his.rounds, item.his and item.his.staked
  elseif item.me then
    return select(2, Riches.Net()), select(3, Riches.Net())
  end

  return item.all and item.all.rounds, item.all and item.all.staked
end

-- And what only Moophisto sees: whether that can be true. Everybody's own addon counts, so whoever changes it can say what he likes.
local ODD = 3                           -- hardly anybody wins so many times what he has put in

local function Details(item)
  local rounds, staked = Rounds(item)

  if not rounds or by ~= "cup" and by ~= "net" then
    return nil
  end

  local text = BN.Speak("%s, %s put in, biggest win %s", BN.Tongue(BN.Plural(rounds, "round")), BN.Number(staked), BN.Number(item.best))
  local all = item.all

  if not all or not BN.Bell.CanRing() then
    return text
  end

  if item.value > staked * ODD then
    text = text .. "\n" .. UI.EMBER .. BN.Tongue("A lot for so little put in. One lucky number can do that, or a changed addon.") .. "|r"
  end

  -- what the others have told about the end
  if by == "cup" and item.his then
    local cup, same, told, other, later = Riches.Cup(true), Scores.About(item.mark, item.his)

    -- whose word it is
    if cup and time() > cup.til then
      local before = item.his.before

      text = text .. "\n" .. BN.Tongue(item.his.final and "From the player's own addon, after the end." or item.his.told and "Not from the player, but from what others heard." or
        "Heard before the end, so it may not be the last number.")

      if before then
        text = text .. "\n" .. BN.Speak("You had only heard %s after %s yourself.", Signed(before.net), BN.Tongue(BN.Plural(before.rounds, "round")))
      end
    end

    if told > 0 then
      text = text .. "\n" .. BN.Speak("%d of %d others heard the same number at the end.", same, told)
    end

    if other and other[3] > same then
      text = text .. "\n" .. UI.EMBER .. BN.Speak("%d others heard something else: %s after %s.", other[3], Signed(other[1]), BN.Tongue(BN.Plural(other[2], "round"))) .. "|r"
    end

    if later then
      text = text .. "\n" .. UI.EMBER .. BN.Speak("Only one says something later: %s after %s.", Signed(later[1]), BN.Tongue(BN.Plural(later[2], "round"))) .. "|r"
    end
  end

  -- and what they've noticed
  local backs, times, undone = Scores.Backs(item.mark)

  if backs > 0 then
    text = text .. "\n" .. UI.EMBER .. BN.Speak("%s heard this:", BN.Tongue(BN.Plural(backs, "other player"))) .. " " .. Riches.Backwards(times, undone) .. "|r"
  end

  for _, line in ipairs(Riches.Doubts(item.mark)) do
    text = text .. "\n" .. UI.EMBER .. line .. "|r"
  end

  for index = math.max(1, #(all.steps or {}) - 11), #(all.steps or {}) do
    local one, before = all.steps[index], all.steps[index - 1]

    text = text .. "\n" .. date("%d %b %H:%M", one[1]) .. "  " .. BN.Speak("%s after %s", Signed(one[3]), BN.Tongue(BN.Plural(one[2], "round"))) .. (before and ("  (%+d)"):format(one[3] - before[3]) or "")
  end

  return text
end

-- what the list is about. In a contest that's how long it still goes on.
local function What()
  local cup, left = Riches.Cup(true)

  if by ~= "cup" then
    part.what:SetText(by == "net" and "What you've won at the tables, less what you've lost there. Cowpies from Moophisto, dungeons and raids don't count." or by == "best" and "The most that one single round has brought."
      or "What one owes to Moophisto. Only a number, no gold.")
  elseif not cup then
    part.what:SetText("")
  else
    local text = (left > 0 and BN.Speak("Most net winnings until %s realm time, that's in %s.", Riches.CupTime(cup), BN.Clock(left)) or BN.Tongue("It's over, and this is how it ended.")) .. "\n"
      .. BN.Speak("1st: %d DP, 2nd: %d DP, 3rd: %d DP of shop items, whatever they want", cup.prizes[1], cup.prizes[2], cup.prizes[3])

    if cup.fourth and owes then
      text = text .. "\n" .. BN.Speak("Biggest Moogenerate: %d DP, that's %s with %s", cup.fourth, owes[1], BN.Number(owes[2]))
    elseif owes then
      text = text .. "\n" .. BN.Speak("Biggest Moogenerate: %s with %s", owes[1], BN.Number(owes[2]))
    elseif cup.fourth then
      text = text .. "\n" .. BN.Speak("Biggest Moogenerate: %d DP, and nobody owes him anything yet", cup.fourth)
    end

    part.what:SetText(text)
  end
end

-- He begins a contest
local function Contest()
  if not form then
    local draft = {}

    form = UI.Popup("DungeonLockoutCountdownCup", 380, 274)
    UI.Line(form, "GameFontNormal", 20, -16, 320):SetText("A contest in the Cowsino")

    local cross = UI.Button(form, "", 0, 0, 22, function() form:Hide() end, "quiet", 22)

    UI.Art(cross, "Cross", 4, -4, 14, 14, "OVERLAY")
    UI.Corner(cross, -10, -10)
    UI.Label(form, "GameFontHighlightSmall", 20, -42, 340):SetText("From now on everybody's net winnings count from zero for it, without poker against other players, and at the end they stay where they are. The list can be read for a week after that. Versions before 1.5.5 can't take part.")

    for index = 1, 3 do
      local x = 20 + (index - 1) * 116

      UI.Line(form, "GameFontNormalSmall", x, -94, 100):SetText(({ "DP for the 1st", "DP for the 2nd", "DP for the 3rd" })[index])
      form[index] = UI.Input(form, x, -110, 100, 6, "0", function(text) draft[index] = tonumber(text) or 0 end)
      form[index]:Write(tostring(PRIZES[index]))
      draft[index] = PRIZES[index]
    end

    UI.Line(form, "GameFontNormalSmall", 20, -146, 226):SetText("DP for the biggest Moogenerate")
    form[4] = UI.Input(form, 252, -142, 100, 6, "0", function(text) draft[4] = tonumber(text) or 0 end)
    form[4]:Write(tostring(PRIZES[4]))
    draft[4] = PRIZES[4]

    local hours, days = {}, { { 0, "The next time" }, { 1, "A day later" } }

    for day = 2, 6 do
      days[day + 1] = { day, BN.Speak("%d days later", day) }
    end

    for hour = 0, 23 do
      hours[hour + 1] = { hour, ("%d:00 %s"):format((hour + 11) % 12 + 1, hour < 12 and "AM" or "PM") }
    end

    draft.hour, draft.days = HOUR, 0
    UI.Line(form, "GameFontNormalSmall", 20, -180, 124):SetText("Ends at, realm time")
    form.hour = UI.Drop(form, 146, -176, 90, hours, function() return draft.hour end, function(value)
      draft.hour = value
      form.hour:Refresh()
    end)
    form.days = UI.Drop(form, 242, -176, 110, days, function() return draft.days end, function(value)
      draft.days = value
      form.days:Refresh()
    end)
    form.word = UI.Line(form, "GameFontHighlightSmall", 20, -208, 340)
    form.go = UI.Button(form, "Start it for everybody", 20, -232, 220, function()
      form.word:SetText("One moment, it gets its seal...")
      Riches.StartCup(draft.hour, draft, function(fine)
        form.word:SetText(fine and "" or "That didn't work. Try again.")

        if fine then
          form:Hide()
          by = "cup"
          BN.Changed()
        end
      end, draft.days)
    end, "main", 26)
  end

  form.word:SetText(select(2, Riches.Cup()) and "The one that's running ends, and everybody begins at zero again." or Riches.Cup(true) and "The results of the last one go away with it." or "")
  form.hour:Refresh()
  form.days:Refresh()
  form:Show()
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

-- Moophisto's side, after the end: ask everybody once more, or take all of it along to Discord
local function Results(self)
  self.set = function(what)
    if what == "copy" then
      UI.CodeBox("How the contest ended", "Copy this for Discord with Ctrl-C. The small words between colons become pictures there.", Scores.Text())
    else
      Scores.Ask()
    end
  end
  UI.Menu(self, { { "copy", "Copy for Discord" }, { "ask", "Ask everybody again" } }, nil, 180)
end

local function Build(frame)
  -- he has two more buttons next to them
  local boss = BN.Bell.CanRing()

  part.lists = UI.Choice(frame, 0, 0, { { "cup", "Contest", boss and 84 or 110 }, { "net", "Net winnings", boss and 104 or 130 }, { "best", "Biggest win", boss and 94 or 130 },
    { "debt", "Biggest Moogenerates", boss and 156 or 180 } }, function() return by end, function(value) by = value end, 24, true)

  local box = UI.Box(frame, 0, -TOP, LEFT, HIGH, 1, 0.4)

  Scene(box)
  part.mine = UI.Label(box, "GameFontHighlight", 14, -SCENE - 48, LEFT - 28, "CENTER")
  part.what = UI.Label(box, "GameFontHighlightSmall", 14, -SCENE - 66, LEFT - 28, "CENTER")
  part.what:SetTextColor(0.72, 0.67, 0.74)
  BN.Every(1, function()
    if by == "cup" and part.what:IsVisible() then
      What()
    end
  end)
  -- to the right of the four tabs, so that nothing is below it
  part.begin = UI.Button(frame, "Start a contest", LEFT + 12 + RIGHT - 140, 0, 140, Contest, "main", 24)
  part.results = UI.Button(frame, "Results", LEFT + 12 + RIGHT - 234, 0, 88, Results, "plain", 24)
  UI.Tip(part.results, "Results", "Only you see this button. Everybody's addon has written down how it ended, and yours asks them by itself when you're back. Here you can ask again, or copy the result for Discord.")
  UI.Tip(part.begin, "Start a contest", "Only you see this button. Everybody's net winnings count from zero, until the hour that you pick, and the list stays for a week.")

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
    local rounds = (by == "cup" or by == "net") and Rounds(item)

    row.place:SetText(tostring(item.place))
    row.bust:Letters(item.looks)
    -- only Moophisto sees that something may not be right about somebody. Why is in the tooltip.
    local odd = rounds and not item.me and BN.Bell.CanRing() and (#Riches.Doubts(item.mark) > 0 or Scores.Backs(item.mark) > 0)

    BN.Verbatim(row.name, item.name)
    row.name:SetTextColor(1, odd and 0.42 or item.me and 0.83 or 1, odd and 0.36 or item.me and 0.45 or 1)
    row.title:SetText(rounds and BN.Plural(rounds, "round") or title or "")
    -- somebody with an older version only says that it's not above zero
    row.value:SetText(item.low and "0 or less" or Signed(item.value))
    row.value:SetTextColor(item.value > 0 and 1 or 0.6, item.value > 0 and 1 or 0.55, item.value > 0 and 1 or 0.62)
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
  by = by or Riches.CupFresh() and "cup" or "net"

  local list, mine = Riches.List(by)
  local cup, left = Riches.Cup(true)

  owes = by == "cup" and cup and Riches.Owes(cup) or nil
  part.lists:Refresh()

  for index, seat in ipairs(part.seats) do
    -- nobody gets up there who has won less than he has lost
    local one = list[index] and list[index].value > 0 and list[index] or nil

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

  if BN.Bell.Boss() and by == "cup" and cup and left <= 0 then
    part.mine:SetText(Scores.Listens() and "Asking everybody how it ended..." or BN.Speak("%d have played, and %d players have told how it ended", select(2, Riches.CupCount()), Scores.Witnesses()))
  elseif BN.Bell.Boss() and by == "cup" and cup then
    part.mine:SetText(BN.Speak("%d take part, and %d of them have played", Riches.CupCount()))
  elseif BN.Bell.Boss() then
    part.mine:SetText("You're the bank, so none of your characters is on these lists")
  elseif Riches.IsOut() then
    part.mine:SetText("Moophisto has taken you off this list")
  elseif not mine then
    local net = by == "cup" and (Riches.CupNet()) or by == "net" and (Riches.Net()) or 0

    part.mine:SetText(by == "cup" and not cup and "" or net < 0 and BN.Speak("You're at -%s. Above zero you're on the list.", BN.Number(-net)) or by ~= "debt" and "You haven't won anything yet" or "You owe him nothing")
  elseif mine.place == 1 then
    part.mine:SetText(by == "debt" and "Nobody owes him more than you" or "You're at the top!")
  else
    part.mine:SetText(BN.Speak("You're number %d. %s more, and you pass the next one.", mine.place, BN.Number(mine.more)))
  end

  What()

  for _, one in ipairs(list) do
    local text = Details(one)

    one.hover = text and function(tip)
      tip:SetText(one.name, 1, 0.82, 0.4)
      tip:AddLine(text, 1, 1, 1, 1)
    end or nil
  end

  part.list:Set(list)

  -- Moophisto's own line below the list
  local boss = BN.Bell.CanRing()
  local thrown = boss and #Riches.Thrown() or 0

  part.foot:SetWidth(RIGHT - (thrown > 0 and 160 or 24))
  part.foot:SetText(boss and "A right-click takes somebody off all of these lists." or by == "cup" and "Poker against other players doesn't count for a contest." or "Everybody that you've heard of in the last three weeks.")
  UI.Show(part.back, thrown > 0)
  part.back:Words(BN.Speak("Taken off: %d", thrown))
  UI.Show(part.empty, not list[1])
  part.empty:SetText(by == "debt" and "Nobody owes him anything. That can't stay like this." or by == "cup" and not cup and "No contest right now. Moophisto starts one now and then: whoever wins the most until it ends gets a prize."
    or "Nobody yet")
  UI.Show(part.begin, boss and by == "cup")
  UI.Show(part.results, boss and by == "cup" and cup and left <= 0)
  part.begin:Words(cup and left > 0 and "Start over" or "Start a contest")
  part.begin:Look(cup and left > 0 and "plain" or "main")
end

Casino.Views = Casino.Views or {}
Casino.Views.riches = { build = Build, refresh = Refresh, busy = function() return false end,
  parts = function() return { lists = part.lists and part.lists.buttons, podium = part.seats[1] and part.seats[1].doll, list = part.list } end, all = part }
