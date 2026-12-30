-- The page Moo School: the whole guide to Ebonhold, by topic, with what you've run into and what you've read. At the top one chooses how it's explained: bit by bit, or everything right away. The lessons are in
-- Lessons.lua, and when they come up in School.lua.

local _, BN = ...

local UI, School = BN.UI, BN.School
local max = math.max
local format = string.format

local LEFT, RIGHT = 226, 416            -- how wide the two sides are
local TOP = 32
local ROWS, HIGH = 14, 20
local DEEP = ROWS * HIGH + 6
local WAYS = {
  { "bit", "Bit by bit", 92, "A few modules at first. A small card explains each new thing when you run into it, and brings the module for it." },
  { "all", "Everything right away", 150, "All modules, and this guide to read through." },
  { "off", "Not at all", 84, "All modules and no cards. This guide is still here." },
}

local page = { name = "school", title = "Moo School", plain = "how Ebonhold works", moo = 24, hat = "HatSchool", tip =
  "New to Ebonhold? Each part of the game in a few sentences: Echoes, Soul Ashes, death, the Spirit Healer, Torment and everything else. Bit by bit while you play, or all at once." }

local part = {}
local chosen                            -- the key of the lesson that shows

-- what the list shows: a headline for each chapter, and its lessons
local items = {}

for number, name in ipairs(School.CHAPTERS) do
  items[#items + 1] = { head = name }

  for _, one in ipairs(School.LESSONS) do
    if one.chapter == number then
      items[#items + 1] = { one = one }
    end
  end
end

local function Item(key)
  for index, item in ipairs(items) do
    if item.one and item.one.key == key then
      return item, index
    end
  end
end

-- the first one that you've run into and not read yet, or the first one of all that you haven't read
local function Open()
  local first

  for _, one in ipairs(School.LESSONS) do
    if not School.IsRead(one.key) then
      if School.IsMet(one.key) then
        return one.key
      end

      first = first or one.key
    end
  end

  return first or School.LESSONS[1].key
end

local function Turn(one)
  if one then
    chosen = one.key
    part.jump = true
    BN.Changed()
  end
end

-- how many are there to read. Whoever doesn't want any cards doesn't want a number either.
function page.badge()
  return School.Mode() == "bit" and (select(3, School.Count())) or 0
end

function page.show(more)
  chosen = more and School.Lesson(more) and more or chosen or Open()
  part.jump = true
end

function page.build(frame)
  part.ways = UI.Choice(frame, 0, 0, WAYS, function() return School.Mode() end, function(mode)
    if mode ~= School.Mode() then
      School.Begin(mode, School.New(), BN.Copy(School.Likes()))
    end
  end, 22)
  part.again = UI.Button(frame, "The three questions", LEFT + 10 + RIGHT - 150, 0, 150, function() School.Enrol() end, "quiet", 22)
  UI.Tip(part.again, "The three questions", "How well you know Ebonhold, what you like to do, and how you want to learn it. They decide which modules come first.")

  local box = UI.Box(frame, 0, -TOP, LEFT, DEEP)

  part.box = box
  part.list = UI.List(box, 1, -3, LEFT - 2, ROWS, HIGH, function(row)
    row.head = UI.Line(row, "GameFontNormal", 7, -4, LEFT - 30)
    row.tick = UI.Art(row, "Tick", 5, -2, 16, 16, "OVERLAY")
    row.dot = UI.Art(row, "Dot", 9, -6, 8, 8, "OVERLAY")
    row.dot:SetVertexColor(1, 0.72, 0.25)
    row.name = UI.Line(row, "GameFontHighlightSmall", 26, -5, LEFT - 48)
  end, function(row, item)
    local one = item.one
    local read, met = one and School.IsRead(one.key), one and School.IsMet(one.key)

    UI.Show(row.head, not one)
    UI.Show(row.name, one)
    UI.Show(row.tick, read)
    UI.Show(row.dot, one and met and not read)

    if one then
      row.name:SetText(one.title)
      row.name:SetTextColor(read and 0.72 or met and 1 or 0.86, read and 0.68 or met and 0.86 or 0.82, read and 0.74 or met and 0.55 or 0.88)
      item.tipTitle, item.tip = one.title, read and "You've read this one." or met and "You've run into this one, and haven't read about it yet." or "You haven't run into this one yet. You can read it all the same."
    else
      row.head:SetText(item.head)
    end
  end, function(item)
    if item.one then
      chosen = item.one.key
    end
  end)

  -- at the right: the lesson
  local card = UI.Box(frame, LEFT + 10, -TOP, RIGHT, DEEP, 0.85, 0.4)

  part.card = card
  part.icon = UI.Icon(card, 16, -16, 42)
  part.title = UI.Line(card, "GameFontNormalLarge", 70, -18, RIGHT - 84)
  part.chapter = UI.Line(card, "GameFontHighlightSmall", 70, -40, RIGHT - 84)
  part.chapter:SetTextColor(0.66, 0.6, 0.68)
  part.text = UI.Label(card, "GameFontHighlight", 16, -74, RIGHT - 32)
  part.text:SetSpacing(3)
  part.more = UI.Label(card, "GameFontHighlight", 16, -160, RIGHT - 32)
  part.more:SetTextColor(0.86, 0.76, 0.56)
  part.more:SetSpacing(3)
  part.see = UI.Button(card, "", 16, -DEEP + 78, 190, function()
    local one = School.Lesson(chosen)

    if one and one.see then
      School.Read(one.key)
      BN.OpenPage(one.see[1], one.see[2])
    end
  end, "plain", 26)
  part.back = UI.Button(card, "Back", 16, -DEEP + 40, 70, function() Turn(School.Before(chosen)) end, "quiet", 28)
  part.next = UI.Button(card, "", 94, -DEEP + 40, RIGHT - 110, function()
    School.Read(chosen)
    Turn(School.Next(chosen))
  end, "main", 28)

  -- below: what's still to come
  part.few = UI.Line(frame, "GameFontHighlightSmall", 2, -TOP - DEEP - 11, LEFT + 10 + RIGHT - 196)
  part.few:SetTextColor(0.78, 0.72, 0.8)
  part.full = UI.Button(frame, "", LEFT + 10 + RIGHT - 190, -TOP - DEEP - 6, 190, function() School.Full(School.Few()) end, "plain", 22)
  UI.Tip(part.full, "Modules", "With only a few of them there's less to look at. Each of the others comes in with the lesson for it, and at level 80 all of them are there.")
end

function page.refresh()
  local all, read = School.Count()
  local one = School.Lesson(chosen or Open())
  local mode, waits = School.Mode(), School.Waiting()
  local after = School.Next(one.key)
  local _, index = Item(one.key)

  chosen = one.key
  part.ways:Refresh()
  part.list.selected = Item(chosen)
  part.list:Set(items)

  if part.jump then
    part.jump = nil
    part.list:To(max(1, index - 3))
  end

  part.icon:SetTexture(one.icon)
  part.title:SetText(one.title)
  part.chapter:SetText(BN.Speak("%s, %d of %d", BN.Tongue(School.CHAPTERS[one.chapter]), one.index, all))
  part.text:SetText(one.text)
  part.more:SetText(one.more or "")
  part.more:SetPoint("TOPLEFT", 16, -74 - part.text:GetHeight() - 12)
  UI.Show(part.see, one.see)

  if one.see then
    part.see:Words(one.see[3] or "Show me")
  end

  part.back:Usable(School.Before(chosen) ~= nil)
  part.next:Words(after and BN.Speak("Next: %s", BN.Tongue(after.title)) or School.IsRead(chosen) and "That was all of it" or "Done")
  part.next:Usable(after ~= nil or not School.IsRead(chosen))

  UI.Show(part.few, mode == "bit")
  UI.Show(part.full, mode == "bit" and (waits > 0 or not School.Few()))
  part.few:SetText(waits > 0 and BN.Speak("%s still to come, each at its time.", BN.Tongue(BN.Plural(waits, "module"))) or "All modules are there.")
  part.full:Words(School.Few() and "Show me all of them" or "Only what I need so far")
  BN.HeadLine(BN.Speak("%d of %d read", read, all))
end

-- what a walkthrough can point at
page.parts = function() return part end

BN.Page(page)

-- somebody who looks at a lesson for a while has read it
BN.Start(function()
  local since, what = 0, nil

  BN.Every(1, function()
    if BN.PageOpen("school") and chosen then
      since = what == chosen and since + 1 or 0
      what = chosen

      if since >= 6 then
        School.Read(chosen)
      end
    else
      what = nil
    end
  end)
end)

function School.Chosen()
  return format("%s", chosen or "")
end
