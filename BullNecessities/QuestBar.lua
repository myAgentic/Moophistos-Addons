-- MooQuest on the screen: what's to do, as a list at the right, in the place of Ebonhold's own or the game's. Each part of the game has a section and a color of its own. What gets counted has a bar with one bead for
-- each, and below it stands how far the nearest place is, with a small arrow that points to it, how often the thing can still be done, and what it pays. A click and Moophisto leads there, a right-click has the rest.
-- What there is comes from QuestList.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Quests = BN.UI, BN.MooQuest
local atan2, ceil, floor, max, min = math.atan2, math.ceil, math.floor, math.max, math.min
local format, match = string.format, string.match

local WIDE, THIN, BROAD = 250, 190, 400  -- how wide it is, and the least and the most
local TALL, LOW, MOST = 460, 130, 900    -- the same for how high it gets
local HEAD, TOP, LINE, SMALL, PART, GAP, FOOT = 20, 20, 15, 13, 13, 6, 15
local IN, EDGE = 21, 6                   -- where the words begin, and what stays free at the right
local BEADS = 16                         -- with up to so many to do each one is a bead of its own
local LOOK, STEP = 1, 0.1                -- seconds between two looks at everything, and between two turns of the arrows
local CALM = 3                           -- without a clock in it every third look is enough. Whatever changes shows at once anyway.
local FLASH = 1.4                        -- so long a row lights up when something of it was counted
local HERE = 28                          -- yards: then you're there
local THING, THINGS = 24, 6              -- the buttons for what a quest wants you to use
local POUCH = 15                         -- how much room the sign for a boss's loot takes at the right
local DIM = 0.6                          -- how bright the cog is while the mouse is elsewhere
local BELOW = 70                         -- so much of the screen stays free below it

local Bar = {}

BN.QuestBar = Bar

local window
local heads, rows, feet = {}, {}, {}     -- the frames for sections, for rows and for the line at the end of a section
local data, order = {}, {}               -- the sections, and the number of each row in it
local first = 0                          -- so many lines are above its upper edge
local bag = { list = {}, count = 0 }     -- the buttons for things
local shown = false
local ticking, looks = false, 0          -- is there a clock in it, and how many looks there have been

local function Folds()
  return BN.Under(BN.db, "questfolds")
end

local function Wide()
  local at = BN.Place("questshape")

  return max(THIN, min(BROAD, type(at) == "table" and tonumber(at[1]) or WIDE))
end

local function Tall()
  local at = BN.Place("questshape")

  return max(LOW, min(MOST, type(at) == "table" and tonumber(at[2]) or TALL))
end

-- nothing may jump away from under the mouse, or during a fight
local function Still()
  return InCombatLockdown() or window ~= nil and window:IsShown() and MouseIsOver(window) and true or false
end

function Bar.Frame()
  return window
end

-- its colors

local function Shade(color, dark)
  return format("|cff%02x%02x%02x", floor(color[1] * 255 * dark), floor(color[2] * 255 * dark), floor(color[3] * 255 * dark))
end

local ASH, SHARD = Shade(BN.Tree.MONEY.ash, 0.92), Shade(BN.Tree.MONEY.shard, 0.92)
local PALE, FAINT, DONE = { 0.95, 0.92, 0.88 }, { 0.66, 0.62, 0.68 }, { 0.55, 0.86, 0.5 }

-- puts words that are ready into a label, as wide as they are, and returns how wide that is
local function Fit(label, text, most)
  label:SetWidth(most)
  BN.Verbatim(label, text)

  local wide = text ~= "" and min(most, ceil(label:GetStringWidth()) + 1) or 0

  label:SetWidth(max(1, wide))

  return wide
end

-- one bead for each that has to be done, or one long bar when there are too many
local function Beads(parent)
  local beads = { list = {} }

  local function Bead(index)
    local one = beads.list[index]

    if not one then
      one = parent:CreateTexture(nil, "ARTWORK")
      one:SetHeight(3)
      beads.list[index] = one
    end

    one:ClearAllPoints()
    one:Show()

    return one
  end

  function beads:Set(x, y, wide, have, need, color)
    local many = need > BEADS
    local used = many and 2 or need

    for index = 1, used do
      local one = Bead(index)
      local from, til, full = floor((index - 1) * (wide + 1) / used), floor(index * (wide + 1) / used) - 1, index <= have

      if many then
        from, til, full = 0, index == 1 and wide or floor(wide * min(1, have / need) + 0.5), index == 2
      end

      one:SetPoint("TOPLEFT", x + from, y)
      one:SetWidth(max(1, til - from))
      one:SetTexture(full and color[1] or 1, full and color[2] or 1, full and color[3] or 1, full and 0.95 or 0.17)
      one:SetDrawLayer(many and index == 2 and "OVERLAY" or "ARTWORK")
      UI.Show(one, til > from)
    end

    for index = used + 1, #self.list do
      self.list[index]:Hide()
    end
  end

  function beads:Hide()
    for _, one in ipairs(self.list) do
      one:Hide()
    end
  end

  return beads
end

-- What stands below a row, next to how far it is: how often it can still be done, what it pays, and how long it takes

-- a boss of a raid: has he still loot for you this week?
local function Loot(row)
  return row.looted and UI.GREY .. BN.Speak("looted %s", Quests.Until(row.again)) .. "|r" or row.raid and UI.GREEN .. BN.Tongue("not looted") .. "|r" or nil
end

local SPAN = { [0] = "%d/%d today", [1] = "%d/%d this week" }

-- also for the page. brief: in fewer letters, for when it doesn't fit
function Bar.Below(row, brief)
  local words, one = {}, row.one

  if row.failed then
    return UI.EMBER .. BN.Tongue("Failed") .. "|r"
  elseif row.boss and row.done then
    return Loot(row)
  elseif row.over then
    return BN.Speak(row.one.cadence == 1 and "Had this week, new in %s" or "Had today, new in %s", Quests.Until(row.again))
  elseif row.done and row.one then
    return UI.GREEN .. BN.Tongue(BN.CanBoard() and "Done, a click turns it in" or "Done, back to a call board") .. "|r"
  elseif row.done then
    return row.quest and UI.GREEN .. BN.Tongue("Done, turn it in") .. "|r" or nil
  elseif row.away then
    return BN.Tongue(BN.Plural(row.all, "contract")) .. (row.ready > 0 and ", " .. UI.GREEN .. BN.Speak("%d done", row.ready) .. "|r" or "")
  elseif row.none then
    words[1] = BN.Tongue(row.bonus > 0 and "the next one adds to it" or "each one adds to your bonus")
  elseif row.contract then
    words[1] = (row.adds or 0) > 0 and BN.Speak("+%d%% when it's done", min(BN.TOP_BONUS - row.bonus, row.adds)) or nil
  end

  if row.boss then
    words[1] = Loot(row)
  end

  if row.til and row.need then
    words[#words + 1] = UI.EMBER .. BN.Clock(max(0, row.til - GetTime())) .. "|r"
  end

  if one then
    words[#words + 1] = row.tally and BN.Speak(not brief and SPAN[one.cadence] or "%d/%d", one.done or 0, row.tally) .. (row.again and " (" .. Quests.Until(row.again, brief) .. ")" or "") or nil

    if row.ashes > 0 then
      words[#words + 1] = ASH .. "+" .. BN.Short(row.ashes) .. "|r"
    end

    if (one.shards or 0) > 0 then
      words[#words + 1] = SHARD .. "+" .. BN.Short(one.shards) .. "|r"
    end
  end

  if row.bosses then
    words[#words + 1] = BN.Speak("%d/%d looted", row.looted, row.bosses)
  end

  local time = row.id and row.part and Quests.Time(row.id, row.part)

  if time then
    words[#words + 1] = time < 90 and BN.Tongue("about a minute") or BN.Speak("about %d min", floor(time / 60 + 0.5))
  end

  return words[1] and table.concat(words, "   ") or nil
end

local function Far(row)
  local yards = row.next or row.far

  return yards and (yards <= HERE and not row.boss and UI.GREEN .. BN.Tongue("here") .. "|r" or BN.Speak("%s yd", BN.Number(yards >= 1000 and floor(yards / 100 + 0.5) * 100 or floor(yards + 0.5)))) or nil
end

Bar.Far = Far

-- bosses take one line each, so that all of them fit
local function Tight(row)
  return row.boss or not BN.opt.questinfo and not row.done
end

local function High(row)
  return LINE + (row.need and not row.done and 5 or 0) + (not Tight(row) and (row.below or row.far) and SMALL or 0) + #(row.lines or {}) * PART + (row.boss and 1 or GAP)
end

-- The tooltips

local function Side(frame)
  local x = frame:GetCenter()

  return x and x * frame:GetEffectiveScale() < UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 and "ANCHOR_RIGHT" or "ANCHOR_LEFT"
end

-- the words of one of the game's own quests. The log only has them for the one that's chosen in it.
local function Story(quest)
  if _G.QuestLogFrame and _G.QuestLogFrame:IsShown() then
    return nil
  end

  local before = GetQuestLogSelection()

  SelectQuestLogEntry(quest.index)

  local _, text = GetQuestLogQuestText()

  SelectQuestLogEntry(before)

  return text ~= "" and text or nil
end

local function Hint(row)
  if row.over then
    return "Right-click: more."
  elseif row.away then
    return "Click: Moo's Routes there."
  elseif row.done and row.one then
    return BN.CanBoard() and "Click: turn in everything that's done. Right-click: more." or "Click: Moophisto leads you to a call board. Right-click: more."
  elseif row.contract then
    return not row.here and "Click: Moovelong leads you there." or nil
  elseif row.medal then
    return "Click: the game's page for it. Right-click: more."
  elseif row.kind == "craft" then
    return "Click: your professions. Right-click: more."
  elseif row.boss then
    return nil
  elseif row.one and row.one.category == 3 or row.healer or row.none or row.spot then
    return "Click: Moophisto leads you there. Right-click: more."
  elseif row.quest and BN.Part("SuperTracker", "SetQuest") then
    return "Click: a mark in the world where it goes on. Right-click: more."
  end

  return "Right-click: more."
end

-- the words for a row, also for the page
function Bar.Tip(tip, row, color)
  local one = row.one

  tip:AddLine(row.quest and not row.boss and row.quest.title or row.title, color[1], color[2], color[3], 1)

  if row.boss then
    tip:AddLine(BN.Tongue(row.done and "Dead" or "Still alive"), 1, 1, 1)

    if row.wanted then
      tip:AddLine(BN.Speak("The call board wants him: %s", row.quest.title), 1, 0.83, 0.45, 1)
    end

    if row.looted or row.raid then
      tip:AddLine(BN.Tongue(row.looted and "You've had his loot this week." or "You haven't had his loot this week."), 0.85, 0.8, 0.88, 1)
      tip:AddDoubleLine(BN.Tongue("New in"), Quests.Until(row.again or Quests.Weekly()), 0.85, 0.8, 0.88, 1, 1, 1)
    end
  elseif row.none then
    tip:AddLine(BN.Tongue("A Spirit Healer has contracts for you. Each one that you finish makes the bonus of this life bigger, up to 400%, and an offering pays it out."), 1, 1, 1, 1)
  elseif row.contract then
    tip:AddLine(BN.Speak("Your bonus is %d%% now. It goes up to %d%%, and an offering at a healer pays it out.", row.bonus, BN.TOP_BONUS), 1, 1, 1, 1)
    tip:AddLine(BN.Healer.Warning(row.contract), 1, 0.55, 0.34, 1)
  elseif row.medal then
    tip:AddLine((select(8, GetAchievementInfo(row.medal))), 1, 1, 1, 1)
  elseif one or row.quest then
    local text = one and one.objectives or Story(row.quest)

    if text and text ~= "" then
      tip:AddLine(text, 1, 1, 1, 1)
    end
  end

  if row.quest and not row.done and not row.boss then
    for _, part in ipairs(#row.parts > 1 and row.parts or {}) do
      tip:AddLine("- " .. part.text, part.done and DONE[1] or 0.9, part.done and DONE[2] or 0.88, part.done and DONE[3] or 0.84)
    end
  end

  if one then
    local pays = {}

    for _, item in ipairs({ { one.ashes, "Soul Ashes", BN.Tree.MONEY.ash }, { one.shards, "Soul Shards", BN.Tree.MONEY.shard }, { one.orbs, "Orbs of Lost Memories", { 0.72, 0.72, 1 } },
      { one.artisan, "Artisan Souls", BN.Tree.MONEY.artisan }, { one.xp, "Experience", PALE } }) do
      if (tonumber(item[1]) or 0) > 0 then
        pays[#pays + 1] = item
      end
    end

    if pays[1] or (one.copper or 0) > 0 then
      tip:AddLine(" ")

      for _, item in ipairs(pays) do
        tip:AddDoubleLine(BN.Tongue(item[2]), BN.Number(tonumber(item[1])), 0.85, 0.8, 0.88, unpack(item[3]))
      end

      if (one.copper or 0) > 0 then
        tip:AddDoubleLine(BN.Tongue("Gold"), BN.Money(one.copper), 0.85, 0.8, 0.88, 1, 1, 1)
      end
    end

    if row.tally then
      tip:AddDoubleLine(BN.Tongue("How often it can still be done"), BN.Speak(SPAN[one.cadence] and row.left == 1 and "once more" or "%d more times", row.left), 0.85, 0.8, 0.88, 1, 1, 1)
    end

    if Quests.Again(one) then
      tip:AddDoubleLine(BN.Tongue("It starts again in"), Quests.Until(Quests.Again(one)), 0.85, 0.8, 0.88, 1, 1, 1)
    end

    if (one.payPct or 100) < 100 then
      tip:AddLine(BN.Speak("You're above its level, so it only pays %d%%.", one.payPct), 1, 0.55, 0.34, 1)
    end
  end

  local hint = Hint(row)

  if hint then
    tip:AddLine(" ")
    tip:AddLine(BN.Tongue(hint), 0.62, 0.57, 0.66, 1)
  end
end

local function Explain(self)
  GameTooltip:SetOwner(self, Side(self))
  Bar.Tip(GameTooltip, self.row, self.color)
  GameTooltip:Show()
end

-- What a right-click offers

local function RowMenu(self)
  local row, list = self.row, {}

  local function Add(name, words, tip)
    list[#list + 1] = { name, words, tip }
  end

  if row.quest then
    if Hint(row) ~= "Right-click: more." then
      Add("lead", row.done and row.one and BN.CanBoard() and "Turn it in" or "Lead me there")
    end

    Add("log", "Show it in the quest log")

    if GetNumPartyMembers() > 0 and not row.one then
      Add("group", "Share it with your group")
    end

    if not row.one and not row.first then
      Add("watch", "Take it off this list", "It stays in your quest log. A tick there brings it back.")
    end

    Add("giveup", "Give it up", "It asks before.")
  elseif row.medal then
    Add("lead", "Show it")
    Add("unmedal", "Take it off this list")
  end

  Add("more", "More about this list", "What it shows, how big it is, and in which order.")

  function self.set(name)
    if name == "lead" then
      Quests.Lead(row)
    elseif name == "log" then
      Quests.InLog(row)
    elseif name == "group" then
      Quests.ToGroup(row)
    elseif name == "watch" then
      Quests.Watch(row.id, false)
    elseif name == "giveup" then
      Quests.GiveUp(row)
    elseif name == "unmedal" then
      RemoveTrackedAchievement(row.medal)
      BN.Changed()
    else
      BN.OpenPage("mooquest")
    end
  end

  UI.Menu(self, list, nil, 170)
end

Bar.Menu = RowMenu

local BACKS = { 0, 20, 40, 60, 80 }

local function Menu(owner)
  function owner.set(name)
    if name == "folds" then
      for _, one in ipairs(Quests.SECTIONS) do
        Folds()[one[1]] = nil
      end
    elseif name == "bigger" or name == "smaller" then
      BN.opt.questsize = max(70, min(150, BN.opt.questsize + (name == "bigger" and 10 or -10)))
    elseif name == "darker" or name == "lighter" then
      BN.opt.questback = max(BACKS[1], min(BACKS[#BACKS], BN.opt.questback + (name == "darker" and 20 or -20)))
    elseif name == "back" then
      BN.SetPlace("quests", nil)
      BN.SetPlace("questshape", nil)
      Bar.Seat()
    elseif name == "theirs" then
      Bar.Off()
    elseif name == "page" then
      BN.OpenPage("mooquest")
    elseif name == "questsort" then
      BN.opt.questsort, order = BN.opt.questsort == "near" and "pays" or "near", {}
    else
      BN.opt[name] = not BN.opt[name]
    end

    BN.Changed()
  end

  local list = {
    { "theirs", "Ebonhold's list instead", "The small cog at that one brings this one back." },
    { "questinfo", "Way, tally and pay below each line", "The small words: how far it is, how often it can still be done, and what it pays.", BN.opt.questinfo },
    { "questall", "All quests of your log", "Also those that you aren't watching.", BN.opt.questall },
    { "questsort", BN.opt.questsort == "near" and "Put first what pays most" or "Put first what's nearest" },
    { "bigger", "Bigger" }, { "smaller", "Smaller" }, { "darker", "Darker behind it" }, { "lighter", "Lighter behind it" },
    { "questlock", "Keep it where it is", "Then nobody moves it by mistake.", BN.opt.questlock },
    { "back", "Back to its first place", "Where Ebonhold's list is, and as big as it came." },
    { "page", "All choices" },
  }

  UI.Menu(owner, list, nil, 210)
end

-- its pieces

local function Lit(self, on)
  UI.Show(self.glow, on)
end

local function NewRow(index)
  local row = CreateFrame("Button", nil, window.body)

  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row.glow = UI.Fill(row, 1, 1, 1, 0.07, "BORDER")
  row.glow:Hide()
  row.flash = UI.Fill(row, 1, 1, 1, 0.3, "BORDER")
  row.flash:Hide()
  row.sign = UI.Flat(row, 49, 3, -1, 14, "ARTWORK")
  row.title = UI.Line(row, "GameFontHighlight", IN, -1, 100)
  row.count = UI.Line(row, "GameFontHighlight", 0, -1, 60, "RIGHT")
  row.count:ClearAllPoints()
  row.count:SetPoint("TOPRIGHT", -EDGE, -1)
  row.loot = UI.Flat(row, 51, 0, -1, 12, "ARTWORK")
  row.loot:ClearAllPoints()
  row.loot:SetPoint("TOPRIGHT", -EDGE, -2)
  row.arrow = UI.Art(row, "You", IN - 2, -LINE, 13, 13, "ARTWORK")
  row.far = UI.Line(row, "GameFontHighlightSmall", IN + 13, -LINE, 60)
  row.words = UI.Line(row, "GameFontHighlightSmall", IN, -LINE, 100)
  row.beads = Beads(row)
  row.lines = {}
  row:SetScript("OnEnter", function(self)
    Lit(self, true)
    Explain(self)
  end)
  row:SetScript("OnLeave", function(self)
    Lit(self, false)
    GameTooltip:Hide()
  end)
  row:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which == "RightButton" then
      RowMenu(self)
    elseif IsShiftKeyDown() and self.row.quest and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then
      ChatEdit_InsertLink(GetQuestLink(self.row.quest.index))
    elseif Quests.Lead(self.row) then
      PlaySound("igMiniMapOpen")
      BN.Changed()
    end
  end)
  rows[index] = row

  return row
end

local function Sub(row, index)
  local line = row.lines[index]

  if not line then
    line = { words = UI.Line(row, "GameFontHighlightSmall", 0, 0, 100), count = UI.Line(row, "GameFontHighlightSmall", 0, 0, 60, "RIGHT") }
    row.lines[index] = line
  end

  return line
end

local function Paint(row, one, section, wide)
  local color, led = section.color, Quests.Led() == one.key
  local y, right = -1, wide - EDGE

  row.row, row.color = one, color
  row:SetWidth(wide)
  row:SetHeight(High(one) - 1)
  UI.FlatAt(row.sign, one.done and Quests.SIGNS.done or one.wanted and Quests.SIGNS.bounty or Quests.SIGNS[one.kind] or Quests.SIGNS.quest)

  local shade = one.failed and { 1, 0.4, 0.3 } or one.done and DONE or color

  row.sign:SetVertexColor(shade[1], shade[2], shade[3], one.boss and one.done and 0.6 or 1)

  -- at the right: how many, how far a boss is and what a contract pays for him, or how long there's time
  local count = one.done and "" or one.need and format("%d/%d", one.have, one.need) or one.til and UI.EMBER .. BN.Clock(max(0, one.til - GetTime())) .. "|r" or ""

  if one.boss and not one.done then
    local far = Far(one)

    count = one.wanted and one.ashes > 0 and ASH .. "+" .. BN.Short(one.ashes) .. "|r" .. (far and "   " or "") or ""
    count = count .. (far or "")
  end

  -- the pouch of a raid's boss: green as long as he has loot for you this week, and gray with the time until he has some again. Without a way to him there's room for the words.
  if one.boss and (one.looted or one.raid) then
    count = (one.looted or count == "") and (one.wanted and not one.done and one.ashes > 0 and ASH .. "+" .. BN.Short(one.ashes) .. "|r   " or "") .. Loot(one) or count
  end

  local pouch = one.boss and (one.looted or one.raid) and POUCH or 0

  UI.Show(row.loot, pouch > 0)
  row.loot:SetVertexColor(unpack(one.looted and { 0.5, 0.48, 0.53 } or { 0.45, 0.9, 0.45 }))
  row.count:ClearAllPoints()
  row.count:SetPoint("TOPRIGHT", -EDGE - pouch, -1)

  local text = one.done and FAINT or one.away and { 0.8, 0.76, 0.8 } or led and { 1, 0.86, 0.45 } or PALE

  local broad = Fit(row.count, count, one.boss and 130 or 90)

  broad = broad + pouch
  row.count:SetTextColor(color[1], color[2], color[3])
  row.title:SetWidth(right - IN - (broad > 0 and broad + 6 or 0))
  BN.Verbatim(row.title, one.title)
  row.title:SetTextColor(text[1], text[2], text[3])
  y = y - LINE + 1

  if one.need and not one.done then
    row.beads:Set(IN, y - 1, right - IN, one.have, one.need, color)
    y = y - 5
  else
    row.beads:Hide()
  end

  for index, part in ipairs(one.lines or {}) do
    local line = Sub(row, index)
    local many = part.need and part.need > 1 and not part.done and format("%d/%d", part.have or 0, part.need) or ""

    for _, words in ipairs({ line.words, line.count }) do
      words:ClearAllPoints()
      words:Show()
    end

    line.words:SetPoint("TOPLEFT", IN, y - 1)
    line.count:SetPoint("TOPRIGHT", -EDGE, y - 1)

    local broad = Fit(line.count, many, 90)

    line.words:SetWidth(right - IN - (broad > 0 and broad + 6 or 0))
    BN.Verbatim(line.words, (many ~= "" or part.done) and part.name ~= "" and part.name or part.text)
    line.count:SetTextColor(color[1], color[2], color[3])
    line.words:SetTextColor(unpack(part.done and FAINT or { 0.84, 0.8, 0.8 }))
    y = y - PART
  end

  for index = #(one.lines or {}) + 1, #row.lines do
    row.lines[index].words:Hide()
    row.lines[index].count:Hide()
  end

  -- below: the arrow and how far it is, then the rest
  local far = not Tight(one) and Far(one) or nil
  local below = not Tight(one) and one.below or nil
  local x = IN

  UI.Show(row.arrow, far and one.near)
  UI.Show(row.far, far)
  UI.Show(row.words, below)

  if far then
    row.arrow:ClearAllPoints()
    row.arrow:SetPoint("TOPLEFT", IN - 2, y)
    row.far:ClearAllPoints()
    row.far:SetPoint("TOPLEFT", IN + 13, y - 1)
    row.far:SetTextColor(0.88, 0.85, 0.82)
    x = IN + 13 + max(34, Fit(row.far, far, 80) + 9)
  end

  if below then
    row.words:ClearAllPoints()
    row.words:SetPoint("TOPLEFT", x, y - 1)
    row.words:SetWidth(0)
    BN.Verbatim(row.words, below)

    if one.again and not one.over and row.words:GetStringWidth() > right - x then
      below = Bar.Below(one, true) or below
      BN.Verbatim(row.words, below)
    end

    -- when it's still too long, the last thing is left out, so that nothing ends in the middle of a word
    while row.words:GetStringWidth() > right - x and string.find(below, "   ", 1, true) do
      below = string.match(below, "^(.*)   ")
      BN.Verbatim(row.words, below)
    end

    row.words:SetWidth(right - x)
    row.words:SetTextColor(0.72, 0.68, 0.73)
  end
end

-- what the button of a section does: words, run, tip
local function Deed(section)
  if section.key ~= "board" and section.key ~= "place" or not BN.Switch.On("routes") then
    return nil
  end

  local done = BN.CanBoard() and #BN.Finished() or 0

  if done > 0 then
    return BN.Speak("Turn in %d", done), Quests.TurnIn, "Everything that's done, also from other zones."
  elseif section.waits > 0 then
    return BN.Speak("Take %d", section.waits), function() BN.Local.Pick() end, "Everything that the call board has for the place where you are. What you've taken the tick off on the page Moo's Routes stays there."
  end
end

local function SectionTip(self)
  local section = self.section
  local tip = GameTooltip

  tip:SetOwner(self, Side(self))
  tip:AddLine(section.title, section.color[1], section.color[2], section.color[3])

  for _, one in ipairs(Quests.SECTIONS) do
    if one[1] == section.key then
      tip:AddLine(BN.Tongue(one[8]), 1, 1, 1, 1)
    end
  end

  if section.key == "board" and BN.zone then
    local count, daily = BN.Routes.Count(BN.zone), BN.Resets()
    local prizes = BN.Prizes()

    tip:AddLine(" ")
    tip:AddDoubleLine(BN.Tongue("Still to turn in here"), BN.Number(count.times), 0.85, 0.8, 0.88, 1, 1, 1)
    tip:AddDoubleLine(BN.Tongue("What that pays"), BN.Speak("%s ashes", BN.Number(count.ashes)), 0.85, 0.8, 0.88, unpack(BN.Tree.MONEY.ash))

    if daily > 0 then
      tip:AddDoubleLine(BN.Tongue("The daily ones are back in"), BN.Long(daily), 0.85, 0.8, 0.88, 1, 1, 1)
    end

    if prizes then
      tip:AddDoubleLine(BN.Tongue("Next cache"), BN.Speak("%d of %d turn-ins", prizes.cache, prizes.full), 0.85, 0.8, 0.88, 1, 1, 1)
    end
  end

  tip:AddLine(" ")
  tip:AddLine(BN.Tongue(Folds()[section.key] and "Click: unfold it. Right-click: more." or "Click: fold it up. Right-click: more."), 0.62, 0.57, 0.66)
  tip:Show()
end

local function NewHead(index)
  local head = CreateFrame("Button", nil, window.body)

  head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  head:SetHeight(TOP)
  head.sign = UI.Flat(head, 17, 2, -3, 14, "ARTWORK")
  head.title = UI.Line(head, "GameFontNormal", IN, -3, 100)
  head.note = UI.Line(head, "GameFontHighlightSmall", 0, -4, 100, "RIGHT")
  head.note:ClearAllPoints()
  head.note:SetPoint("TOPRIGHT", -EDGE, -4)
  head.line = head:CreateTexture(nil, "BORDER")
  head.line:SetPoint("TOPLEFT", 3, -TOP + 2)
  head.line:SetHeight(1)
  -- the same line again, as far as the section is done
  head.part = head:CreateTexture(nil, "ARTWORK")
  head.part:SetPoint("TOPLEFT", 3, -TOP + 2)
  head.part:SetHeight(2)
  head.go = CreateFrame("Button", nil, head)
  head.go:SetHeight(15)
  head.go:SetPoint("TOPRIGHT", -EDGE, -2)
  head.go.back = UI.Fill(head.go, 1, 1, 1, 0.25, "BORDER")
  head.go.words = UI.Line(head.go, "GameFontHighlightSmall", 0, -2, 60, "CENTER")
  head.go:SetScript("OnEnter", function(self)
    self.back:SetAlpha(1)
    GameTooltip:SetOwner(self, Side(self))
    GameTooltip:AddLine(self.title, 1, 0.83, 0.45)
    GameTooltip:AddLine(BN.Tongue(self.tip), 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  head.go:SetScript("OnLeave", function(self)
    self.back:SetAlpha(0.62)
    GameTooltip:Hide()
  end)
  head.go:SetScript("OnClick", function(self)
    GameTooltip:Hide()
    self.run()
    BN.Changed()
  end)
  head:SetScript("OnEnter", SectionTip)
  head:SetScript("OnLeave", function() GameTooltip:Hide() end)
  head:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which == "RightButton" then
      Menu(self)
    else
      Folds()[self.section.key] = not Folds()[self.section.key] or nil
      BN.Changed()
    end
  end)
  heads[index] = head

  return head
end

local function PaintHead(head, section, wide)
  local color, folded = section.color, Folds()[section.key]
  local words, run, tip = Deed(section)

  head.section = section
  head:SetWidth(wide)
  UI.FlatAt(head.sign, section.sign)
  head.sign:SetVertexColor(color[1], color[2], color[3])
  head.title:SetTextColor(color[1], color[2], color[3])
  head.line:SetWidth(wide - 3 - EDGE)
  head.line:SetTexture(color[1], color[2], color[3], 0.34)
  UI.Show(head.part, (section.part or 0) > 0)
  head.part:SetWidth(max(1, floor((wide - 3 - EDGE) * min(1, section.part or 0) + 0.5)))
  head.part:SetTexture(color[1], color[2], color[3], 0.95)

  local room = wide - EDGE - IN

  UI.Show(head.go, words)

  if words then
    head.go.run, head.go.tip, head.go.title = run, tip, words

    local broad = Fit(head.go.words, words, 160) + 12

    head.go:SetWidth(broad)
    head.go.words:SetWidth(broad)
    head.go.back:SetTexture(color[1], color[2], color[3], 0.5)
    head.go.back:SetAlpha(0.62)
    room = room - broad - 6
  end

  local note = not words and (folded and format("%d", section.all - section.done) or section.note) or ""

  local broad = Fit(head.note, note, 130)

  UI.Show(head.note, broad > 0)
  head.note:SetTextColor(0.74, 0.7, 0.75)
  head.title:SetWidth(room - (broad > 0 and broad + 6 or 0))
  BN.Verbatim(head.title, section.title)
end

-- The buttons for things that a quest wants you to use. The game only lets a click use them when the button is one of its own kind, and those can't be moved, shown or hidden during a fight. So they stand in one row at the
-- top, whose place never changes while the list below does, and they hang at the screen and not at the window, or the game would hold that one during a fight, too.

local function NewThing(index)
  local button = CreateFrame("Button", "BullNecessitiesThing" .. index, UIParent, "SecureActionButtonTemplate")

  button:SetFrameStrata("LOW")
  button:SetFrameLevel(window:GetFrameLevel() + 12)
  button:SetWidth(THING)
  button:SetHeight(THING)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("type", "item")
  UI.Fill(button, 0.02, 0.02, 0.03, 1)
  button.icon = UI.Icon(button, 1, -1, THING - 2)
  button.count = UI.Line(button, "GameFontHighlightSmall", 0, -THING + 12, THING - 2, "RIGHT")
  button.wait = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
  button.wait:SetAllPoints(button)
  button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, Side(self))
    GameTooltip:SetHyperlink(match(self.thing.link, "|H(.-)|h") or self.thing.link)
    GameTooltip:AddLine(BN.Speak("For the quest \"%s\"", self.thing.title), 1, 0.83, 0.45, 1)
    GameTooltip:AddLine(BN.Speak("A macro with /click %s does the same as a click on it.", self:GetName()), 0.62, 0.57, 0.66, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  bag.list[index] = button

  return button
end

local function Things(on)
  if InCombatLockdown() then
    return
  end

  local list = on and not BN.opt.questfold and Quests.Things() or {}
  local left, k, top = nil, window and window:GetScale(), nil

  if list[1] then
    left, _, _, top = MooSize.Rect(window)
  end

  bag.count = left and min(THINGS, #list) or 0

  for index = 1, max(bag.count, #bag.list) do
    local one = list[index]
    local button = bag.list[index] or NewThing(index)

    if index <= bag.count then
      local x, y = left / k + IN + (index - 1) * (THING + 5), top / k - HEAD - 2

      if button.x ~= x or button.y ~= y or button.k ~= k then
        button.x, button.y, button.k = x, y, k
        button:SetScale(k)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
      end

      button.thing = one
      button.icon:SetTexture(one.icon)
      BN.Verbatim(button.count, one.charges > 1 and tostring(one.charges) or "")
      button:SetAttribute("item", GetItemInfo(one.link) or "item:" .. (one.item or 0))
      button:Show()
    else
      button:Hide()
    end
  end
end

local function Cooldowns()
  for index = 1, bag.count do
    local button = bag.list[index]
    local start, long, on = GetQuestLogSpecialItemCooldown(button.thing.index)

    if start and (button.start ~= start or button.long ~= long) then
      button.start, button.long = start, long
      CooldownFrame_SetTimer(button.wait, start, long, on)
    end

    local near = IsQuestLogSpecialItemInRange(button.thing.index)

    button.icon:SetVertexColor(1, near == 0 and 0.35 or 1, near == 0 and 0.3 or 1)
  end
end

-- Its place. As long as nobody has moved it, it's where Ebonhold's list is, and moves along with that.
function Bar.Seat()
  local at, k = BN.Place("quests"), MooSize.K(window)

  window:ClearAllPoints()

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local x, y = MooSize.Inside(at[1], at[2])

    window:SetPoint(at[3] == "left" and "TOPLEFT" or "TOPRIGHT", UIParent, "BOTTOMLEFT", x / k, y / k)
  elseif _G.WatchFrame and _G.WatchFrame:GetRight() then
    window:SetPoint("TOPRIGHT", _G.WatchFrame, "TOPRIGHT", 0, 0)
  else
    window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30 / k, -230 / k)
  end
end

local function Keep()
  local left, _, right, top = MooSize.Rect(window)

  if left then
    local side = (left + right) / 2 < UIParent:GetWidth() / 2 and "left" or "right"

    BN.SetPlace("quests", { BN.Round(side == "left" and left or right), BN.Round(top), side })
  end

  Bar.Seat()
  Things(true)
  -- the corner to pull at belongs on the other side now
  Bar.Draw()
end

local function Small(place, x, title, words, run, parent)
  local button = CreateFrame("Button", nil, parent or window.head)

  button:SetWidth(16)
  button:SetHeight(16)
  button:SetPoint("TOPRIGHT", x, -2)
  button.sign = UI.Art(button, place, 2, -2, 12, 12, "OVERLAY")
  button.sign:SetVertexColor(0.86, 0.8, 0.74)
  UI.Tip(button, title, words)
  button:SetScript("OnClick", run)

  return button
end

function Bar.Off()
  BN.opt.ownquests, BN.opt.questcog = false, true
  BN.Say("Ebonhold's own list of objectives is back. The small cog at its top brings Moophisto's one up again, or /bull quests.")
  BN.Changed()
end

function Bar.On()
  BN.opt.ownquests = true
  BN.Changed()
end

-- "/bull quests": brings it back when it's off, and otherwise its page
function Bar.Command(word)
  if word == "off" then
    Bar.Off()
  elseif word == "on" or not BN.opt.ownquests then
    Bar.On()
    BN.Say("Your objectives are at the right of the screen now. The small cog at their top has all choices, and Ebonhold's list.")
  else
    BN.OpenPage("mooquest")
  end
end

-- pulling at the lower corner makes it wider and higher
local function Pull(self)
  local x, y = GetCursorPosition()
  local k = window:GetEffectiveScale()
  local from = self.from
  local wide = max(THIN, min(BROAD, floor(from.wide + (from.left and 1 or -1) * (x - from.x) / k + 0.5)))
  local tall = max(LOW, min(MOST, floor(from.tall - (y - from.y) / k + 0.5)))

  if wide ~= from.now or tall ~= from.high then
    from.now, from.high = wide, tall
    BN.SetPlace("questshape", { wide, tall })
    Bar.Draw()
  end
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesQuests", UIParent)
  window:SetFrameStrata("LOW")
  window:SetWidth(WIDE)
  window:SetHeight(HEAD)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window.back = UI.Fill(window, 0.05, 0.04, 0.07, 0.4, "BACKGROUND")
  window.body = CreateFrame("Frame", nil, window)
  window.body:SetAllPoints(window)
  window:SetScript("OnMouseWheel", function(_, way)
    first = max(0, first - way * 2)
    Bar.Draw()
  end)

  local head = CreateFrame("Button", nil, window)

  window.head = head
  head:SetPoint("TOPLEFT")
  head:SetPoint("TOPRIGHT")
  head:SetHeight(HEAD)
  head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  head:RegisterForDrag("LeftButton")
  head.sign = UI.Art(head, "Minus", 5, -5, 11, 11, "ARTWORK")
  head.sign:SetVertexColor(0.86, 0.8, 0.74)
  head.title = UI.Line(head, "GameFontNormal", IN, -3, 160)
  head:SetScript("OnDragStart", function()
    GameTooltip:Hide()

    if not BN.opt.questlock and not (InCombatLockdown() and bag.count > 0) then
      window:StartMoving()
      window.moving = true
    end
  end)
  head:SetScript("OnDragStop", function()
    if window.moving then
      window.moving = nil
      window:StopMovingOrSizing()
      Keep()
    end
  end)
  head:SetScript("OnClick", function(self, which)
    if which == "RightButton" then
      Menu(self)
    else
      BN.opt.questfold = not BN.opt.questfold
      BN.Changed()
    end
  end)
  head:SetScript("OnEnter", function(self)
    local got = BN.earned

    GameTooltip:SetOwner(self, Side(self))
    GameTooltip:AddLine(BN.Tongue("Objectives"), 1, 0.83, 0.45)

    if got.count > 0 then
      GameTooltip:AddDoubleLine(BN.Tongue("Turned in since the login"), BN.Tongue(BN.Plural(got.count, "contract")), 0.85, 0.8, 0.88, 1, 1, 1)
      GameTooltip:AddDoubleLine(BN.Tongue("What that has paid"), BN.Speak("%s ashes", BN.Number(got.ashes)), 0.85, 0.8, 0.88, unpack(BN.Tree.MONEY.ash))
    end

    GameTooltip:AddLine(BN.Tongue(BN.opt.questfold and "Click: unfold it. Drag: moves it. Right-click: more." or "Click: fold it up. Drag: moves it. Right-click: more."), 0.62, 0.57, 0.66, 1)
    GameTooltip:Show()
  end)
  head:SetScript("OnLeave", function() GameTooltip:Hide() end)

  -- the cog is always there, so that everybody finds the way to Ebonhold's list
  window.more = Small("Wheel", -4, "MooQuest, or Ebonhold's list", "Click: go back to Ebonhold's list, or choose what this one shows and how it looks.", function(self) Menu(self) end)
  window.more:SetAlpha(DIM)
  window.off = Small("Cross", -22, "Ebonhold's list instead", "The small cog at that one brings this one back.", Bar.Off)

  local grip = CreateFrame("Button", nil, window)

  window.grip = grip
  grip:SetWidth(14)
  grip:SetHeight(14)
  grip.lines = {}

  for index = 1, 3 do
    grip.lines[index] = grip:CreateTexture(nil, "OVERLAY")
    grip.lines[index]:SetTexture(0.91, 0.6, 0.29, 0.9)
    grip.lines[index]:SetWidth(2)
    grip.lines[index]:SetHeight(2)
  end

  UI.Tip(grip, "Pull it", "Wider or narrower, and how high it may get.")
  grip:SetScript("OnMouseDown", function(self)
    local x, y = GetCursorPosition()

    self.from = { x = x, y = y, wide = Wide(), tall = window:GetHeight(), left = self.left }
    self:SetScript("OnUpdate", Pull)
  end)
  grip:SetScript("OnMouseUp", function(self)
    self:SetScript("OnUpdate", nil)
    self.from = nil
    BN.Changed()
  end)

  window.rest = CreateFrame("Button", nil, window)
  window.rest:SetHeight(FOOT)
  window.rest.words = UI.Line(window.rest, "GameFontHighlightSmall", IN, -1, 160)
  window.rest.words:SetTextColor(1, 0.83, 0.45)
  window.rest:SetScript("OnClick", function()
    first = window.rest.til and first + window.rest.til or 0
    Bar.Draw()
  end)
  UI.Tip(window.rest, "There's more", "The mouse wheel turns the list, and so does a click. Pull at the corner to make room for more.")
  Bar.Seat()
end

-- Puts everything at its place

local function Items()
  local list = {}

  for _, section in ipairs(data) do
    list[#list + 1] = { head = section, high = TOP }

    if not Folds()[section.key] then
      for _, row in ipairs(section.rows) do
        list[#list + 1] = { row = row, section = section, high = High(row) }
      end

      for index, text in ipairs(section.feet or {}) do
        list[#list + 1] = { foot = text, high = index == #section.feet and FOOT + 4 or FOOT - 1 }
      end
    end
  end

  return list
end

local function HideFrom(pool, index)
  for number = index, #pool do
    pool[number]:Hide()
  end
end

function Bar.Draw()
  if not window or not shown then
    return
  end

  local wide, folded = Wide(), BN.opt.questfold and true or false
  local k = BN.opt.questsize / 100

  if window:GetScale() ~= k then
    window:SetScale(k)
    Bar.Seat()
  end

  window:SetWidth(wide)
  window.back:SetTexture(0.05, 0.04, 0.07, BN.opt.questback / 100)

  local todo = 0

  for _, section in ipairs(data) do
    todo = todo + section.all - section.done
  end

  BN.Verbatim(window.head.title, BN.Tongue("Objectives") .. (todo > 0 and "  |cffb8afbc" .. todo .. "|r" or ""))
  window.head.sign:SetTexture(BN.ART .. (folded and "Down" or "Minus"))

  local top = MooSize.Rect(window) and select(4, MooSize.Rect(window)) or UIParent:GetHeight()
  local start = HEAD + (not folded and bag.count > 0 and THING + 6 or 0)
  local room = min(Tall(), max(LOW, (top - BELOW) / k)) - start - 4
  local list = folded and {} or Items()
  local all = 0

  for _, item in ipairs(list) do
    all = all + item.high
  end

  -- as far down as there's something
  local fits = all <= room

  if fits then
    first = 0
  else
    local high, last = FOOT, #list + 1

    while last > 1 and high + list[last - 1].high <= room do
      last = last - 1
      high = high + list[last].high
    end

    first = max(0, min(first, last - 1))
    room = room - FOOT
  end

  local y, h, r, f, til = start, 0, 0, 0, #list

  for index = first + 1, #list do
    local item = list[index]

    -- a title without anything below it says nothing
    if y + item.high - start > room or item.head and list[index + 1] and not list[index + 1].head and y + item.high + list[index + 1].high - start > room then
      til = index - 1
      break
    end

    local piece

    if item.head then
      h = h + 1
      piece = heads[h] or NewHead(h)
      PaintHead(piece, item.head, wide)
    elseif item.row then
      r = r + 1
      piece = rows[r] or NewRow(r)
      Paint(piece, item.row, item.section, wide)
    else
      f = f + 1
      piece = feet[f]

      if not piece then
        piece = CreateFrame("Frame", nil, window.body)
        piece:SetHeight(FOOT)
        piece.words = UI.Line(piece, "GameFontHighlightSmall", IN, -3, 100)
        piece.words:SetTextColor(0.74, 0.7, 0.75)
        feet[f] = piece
      end

      piece:SetWidth(wide)
      piece.words:SetWidth(wide - IN - EDGE)
      BN.Verbatim(piece.words, item.foot)
    end

    piece:ClearAllPoints()
    piece:SetPoint("TOPLEFT", 0, -y)
    piece:Show()
    y = y + item.high
  end

  HideFrom(heads, h + 1)
  HideFrom(rows, r + 1)
  HideFrom(feet, f + 1)

  local rest = 0

  for index = til + 1, #list do
    rest = rest + (list[index].row and 1 or 0)
  end

  UI.Show(window.rest, not fits)

  if not fits then
    window.rest.til = rest > 0 and til - first or nil
    BN.Verbatim(window.rest.words, rest > 0 and BN.Speak("%d more below", rest) or BN.Tongue("Back to the top"))
    window.rest:SetWidth(wide)
    window.rest:ClearAllPoints()
    window.rest:SetPoint("TOPLEFT", 0, -y)
    y = y + FOOT
  end

  window:EnableMouseWheel(not fits)
  window:SetHeight(y + (folded and 0 or 4))

  -- the corner is on the side that isn't at the edge of the screen
  local at = BN.Place("quests")
  local left = type(at) == "table" and at[3] == "left" or false
  local grip = window.grip

  if grip.left ~= left then
    grip.left = left
    grip:ClearAllPoints()
    grip:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT")

    for index, line in ipairs(grip.lines) do
      line:ClearAllPoints()
      line:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT", (left and -1 or 1) * (index == 1 and 2 or index == 2 and 6 or 2), index == 3 and 6 or 2)
    end
  end
end

-- Ebonhold's own list
local function Own()
  local get = BN.Part("QuestTracker", "GetFrame")

  return get and BN.Call(get) or _G.EbonholdQuestTracker
end

-- The cog at Ebonhold's list, or at the game's: one click, and MooQuest is back. Only as long as that list is on the screen, and a right-click puts the cog away.
local cog

local function Cog()
  local on, side, x, y = false, nil, 0, 0

  if BN.Switch.On("mooquest") and not BN.opt.ownquests and BN.opt.questcog then
    local own, button = Own(), _G.WatchFrameCollapseExpandButton

    if type(own) == "table" and own.IsVisible and own:IsVisible() and not (type(own.header) == "table" and own.header.IsShown and not own.header:IsShown()) then
      -- right of the button that folds it up
      on, side, x, y = own, "TOPRIGHT", 5, 3
    elseif button and button:IsVisible() then
      on, side, x, y = button, "TOPLEFT", -2, 0
    end
  end

  if on and not cog then
    cog = Small("Wheel", 0, "MooQuest instead", "Click: Moophisto's list of objectives takes the place of this one. Right-click: this cog goes away. /bull quests brings that list back, too.", function(_, which)
      GameTooltip:Hide()

      if which == "RightButton" then
        BN.opt.questcog = false
        BN.Changed()
      else
        Bar.On()
      end
    end, UIParent)
    cog:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cog:SetFrameStrata("MEDIUM")
    cog:SetClampedToScreen(true)
    cog:SetAlpha(DIM)
    cog:HookScript("OnEnter", function(self) self:SetAlpha(1) end)
    cog:HookScript("OnLeave", function(self) self:SetAlpha(DIM) end)
  end

  if cog then
    if on and cog.at ~= on then
      cog.at = on
      cog:ClearAllPoints()
      cog:SetPoint("TOPRIGHT", on, side, x, y)
    end

    UI.Show(cog, on)
  end
end

function Bar.Cog()
  return cog
end

-- everything new: what there is, and in which order
local function Refresh()
  local on = BN.Does("ownquests")

  if not on then
    if window and shown then
      shown = false
      window:Hide()
      Things(false)
    end

    Bar.Theirs()
    Cog()

    return
  end

  Cog()
  data = Quests.Sections()

  if data[1] and not window then
    Build()
  end

  Bar.Theirs()

  if not window then
    return
  end

  local keep, now, number = Still() and order or nil, {}, 0

  ticking = false

  for _, section in ipairs(data) do
    Quests.Sort(section.rows, keep)

    for _, row in ipairs(section.rows) do
      number = number + 1
      now[row.key], row.below = number, Bar.Below(row)
      ticking = ticking or row.til ~= nil
    end
  end

  order, shown = now, data[1] ~= nil
  UI.Show(window, shown)
  Things(shown)
  Bar.Draw()
end

Bar.Refresh = Refresh

-- Ebonhold's list, its one for dungeons, and the game's own go away as long as this one is there
function Bar.Theirs()
  local gone = BN.Does("ownquests")
  BN.PutAway(Own(), gone)
  BN.PutAway(_G.ProjectEbonholdInstanceTracker, gone and BN.opt.questplace)

  for _, name in ipairs({ "WatchFrameLines", "WatchFrameHeader", "WatchFrameCollapseExpandButton" }) do
    BN.PutAway(_G[name], gone)
  end
end

-- The arrows turn with you, a row lights up when something of it has been counted, and the small buttons come with the mouse.
local since, slow = 0, 0

local function Tick(_, past)
  since, slow = since + past, slow + past

  if since < STEP then
    return
  end

  local now, x, y = GetTime(), Quests.Here()
  local facing, over = GetPlayerFacing() or 0, MouseIsOver(window) and true or false

  since = 0
  UI.Show(window.off, over)
  window.more:SetAlpha(over and 1 or DIM)
  UI.Show(window.grip, over and not BN.opt.questfold and not BN.opt.questlock)

  for _, row in ipairs(rows) do
    if row:IsShown() then
      local spot, lit = row.row.near, row.row.id and Quests.flash[row.row.id]

      if spot and x and row.arrow:IsShown() then
        BN.Turn(row.arrow, atan2(spot.y - y, spot.x - x) - facing)

        if slow >= 0.4 and not row.row.next then
          row.row.far = BN.Yards(x, y, spot.x, spot.y)
          BN.Verbatim(row.far, Far(row.row))
        end
      end

      local bright = lit and now - lit < FLASH and 1 - (now - lit) / FLASH or 0

      UI.Show(row.flash, bright > 0)

      if bright > 0 then
        row.flash:SetTexture(row.color[1], row.color[2], row.color[3], 0.34 * bright)
      end
    end
  end

  if slow >= 0.4 then
    slow = 0
    Cooldowns()
  end
end

BN.Start(function()
  BN.View(Refresh)
  BN.Every(LOOK, function()
    looks = looks + 1

    if ticking or looks % CALM == 0 or not window then
      Refresh()
    end

    if window and not window.ticks then
      window.ticks = true
      window:SetScript("OnUpdate", Tick)
    end
  end)
end)
