-- The page Moo School: the whole guide to Ebonhold, by topic, with what you've run into and what you've read. At the left is what there is, at the right one lesson to read in peace, and in the last line how new things
-- are explained: bit by bit, or everything right away. The lessons are in Lessons.lua, and when they come up in School.lua.

local _, BN = ...

local UI, School, Skin = BN.UI, BN.School, MooSkin
local ceil, max = math.ceil, math.max
local format = string.format

local LEFT, GAP = 216, 12               -- how wide the list is, and how far the lesson is from it
local AT = LEFT + GAP
local RIGHT = BN.WIDE - AT
local FOOT = 22                         -- the last line
local DEEP = BN.HIGH - FOOT - 10        -- how high both cards are
local HEAD, ROWS, HIGH = 42, 14, 21     -- the list: how far down it begins, and its lines
local PAD, TEXT = 24, 88                -- in the lesson: the room around the words, and where they begin
local WORDS = RIGHT - 2 * PAD           -- about 65 letters in a line, that's what one reads best
local LETTER = 14
local MEAN = 16                         -- the line that says what the dot means
local AGAIN = 160
local BOTTOM = DEEP - 28 - 16           -- where its two buttons are
local WAYS = {
  { "bit", "Bit by bit", "A few modules at first. A small card explains each new thing when you run into it, and brings the module for it." },
  { "all", "Everything right away", "All modules, and this guide to read through." },
  { "off", "Not at all", "All modules and no cards. This guide is still here." },
}

local page = { name = "school", title = "Moo School", plain = "how Ebonhold works", moo = 24, hat = "HatSchool", tip =
  "New to Ebonhold? Each part of the game in a few sentences: Echoes, Soul Ashes, death, the Spirit Healer, Torment and everything else. Bit by bit while you play, or all at once." }

local part = {}
local chosen                            -- the key of the lesson that shows

-- what the list shows: a headline for each chapter, and its lessons
local items = {}

for number, name in ipairs(School.CHAPTERS) do
  items[#items + 1] = { head = name, number = number }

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

-- how many lessons of a chapter there are, how many of them you've read, and the place of this one among them
local function Chapter(number, this)
  local all, read, at = 0, 0, nil

  for _, one in ipairs(School.LESSONS) do
    if one.chapter == number then
      all, read = all + 1, read + (School.IsRead(one.key) and 1 or 0)
      at = one == this and all or at
    end
  end

  return all, read, at
end

function page.build(frame)
  local box = UI.Box(frame, 0, 0, LEFT, DEEP)

  part.box = box
  part.sum = UI.Meter(box, 12, -11, LEFT - 24)
  -- what the dot means, as long as there is one
  part.mean = Skin.Ink(UI.Line(box, "GameFontHighlightSmall", 12, -HEAD, LEFT - 24), "faint")
  part.mean:SetText("A dot: it has come up in your game already.")
  part.list = UI.List(box, 1, -HEAD, LEFT - 2, ROWS, HIGH, function(row)
    row.head = UI.Line(row, "GameFontHighlight", 11, -5, LEFT - 70)
    row.many = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", LEFT - 62, -6, 40, "RIGHT"), "faint")
    row.tick = Skin.Fill(UI.Art(row, "Tick", 11, -5, 11, 11, "OVERLAY"), "good")
    row.dot = Skin.Fill(UI.Art(row, "Dot", 13, -7, 7, 7, "OVERLAY"), "gold")
    row.name = UI.Line(row, "GameFontHighlightSmall", 29, -5, LEFT - 52)
  end, function(row, item)
    local one = item.one
    local read, met = one and School.IsRead(one.key), one and School.IsMet(one.key)

    UI.Show(row.head, not one)
    UI.Show(row.many, not one)
    UI.Show(row.name, one)
    UI.Show(row.tick, read)
    UI.Show(row.dot, one and met and not read)
    UI.Show(row.lit, one)
    row.hair:Hide()

    if one then
      row.name:SetText(one.title)
      Skin.Ink(row.name, (chosen == one.key or met and not read) and "ink" or "soft")
      item.tipTitle, item.tip = one.title, read and "You've read this one." or met and "You've run into this one, and haven't read about it yet." or "You haven't run into this one yet. You can read it all the same."
    else
      local all, done = Chapter(item.number)

      row.head:SetText(item.head)
      row.many:SetText(format("%d/%d", done, all))
    end
  end, function(item)
    if item.one then
      chosen = item.one.key
    end
  end)

  -- at the right: the lesson
  local card = UI.Box(frame, AT, 0, RIGHT, DEEP)

  part.card = card
  part.chapter = Skin.Ink(UI.Line(card, "GameFontHighlightSmall", PAD, -24, WORDS - 52), "soft")
  part.title = UI.Line(card, "GameFontNormalLarge", PAD, -42, WORDS - 52)
  part.icon = UI.Icon(card, RIGHT - PAD - 40, -22, 40)

  -- larger than anything else on a page: this is for reading
  part.text = UI.Label(card, "GameFontHighlight", PAD, -TEXT, WORDS)
  part.text:SetFont(part.text:GetFont(), LETTER, "")
  part.text:SetSpacing(4)
  part.text.airy = true
  part.line = Skin.Fill(card:CreateTexture(nil, "ARTWORK"), "line")
  part.line:SetWidth(WORDS)
  part.line:SetHeight(1)
  Skin.Hair(part.line, true)
  part.more = Skin.Ink(UI.Label(card, "GameFontHighlight", PAD, -TEXT, WORDS), "soft")
  part.more:SetSpacing(3)
  part.more.airy = true
  part.see = UI.Button(card, "", PAD + 92, -BOTTOM + 32, WORDS - 92, function()
    local one = School.Lesson(chosen)

    if one and one.see then
      School.Read(one.key)
      School.Go(one.see)
    end
  end, "quiet", 24)
  part.back = UI.Button(card, "Go back", PAD, -BOTTOM, 84, function() Turn(School.Before(chosen)) end, "quiet", 28)
  part.next = UI.Button(card, "", PAD + 92, -BOTTOM, WORDS - 92, function()
    School.Read(chosen)
    Turn(School.Next(chosen))
  end, "main", 28)

  -- below: how new things are explained, and the modules that are still to come
  local y = -BN.HIGH + FOOT

  Skin.Ink(UI.Line(frame, "GameFontHighlightSmall", 12, y - 5, 112), "soft"):SetText("Explain new things")
  part.ways = UI.Drop(frame, 128, y, 160, WAYS, function() return School.Mode() end, function(mode)
    if mode ~= School.Mode() then
      School.Begin(mode, School.New(), BN.Copy(School.Likes()))
    end
  end, FOOT)
  part.full = UI.Button(frame, "", BN.WIDE - AGAIN - 8 - 170, y, 170, function() School.Full(School.Few()) end, "plain", FOOT)
  UI.Tip(part.full, "Modules", "With only a few of them there's less to look at. Each of the others comes in with the lesson for it, and at level 80 all of them are there.")
  part.again = UI.Button(frame, "Change how I learn", BN.WIDE - AGAIN, y, AGAIN, function() School.Enrol() end, "quiet", FOOT)
  UI.Tip(part.again, "Change how I learn", "How you want to begin, bit by bit or all at once, and which modules you want.")
end

-- the words one below the other, each as high as it needs to be
local function Lay(one)
  local y = TEXT + ceil(part.text:GetHeight())

  UI.Show(part.line, one.more)
  UI.Show(part.more, one.more)

  if one.more then
    part.line:SetPoint("TOPLEFT", PAD, -y - 14)
    part.more:SetPoint("TOPLEFT", PAD, -y - 26)
  end

  UI.Show(part.see, one.see)

  if one.see then
    part.see:Words(one.see[3] or "Show me")
  end
end

function page.refresh()
  local all, read = School.Count()
  local one = School.Lesson(chosen or Open())
  local mode, waits = School.Mode(), School.Waiting()
  local after = School.Next(one.key)
  local _, index = Item(one.key)

  local many, _, place = Chapter(one.chapter, one)

  chosen = one.key
  part.ways:Refresh()
  part.sum:Set(read / max(1, all), nil, BN.Speak("%d of %d read", read, all))
  part.list.selected = Item(chosen)

  local dots = false

  for _, other in ipairs(School.LESSONS) do
    dots = dots or School.IsMet(other.key) and not School.IsRead(other.key)
  end

  -- it takes the room of one lesson
  UI.Show(part.mean, dots)
  part.list:SetPoint("TOPLEFT", 1, -HEAD - (dots and MEAN or 0))
  part.list:Rows(dots and ROWS - 1 or ROWS)

  if part.jump then
    part.jump = nil
    part.list:To(max(1, index - 3))
  end

  part.list:Set(items)
  part.icon:SetTexture(one.icon)
  part.title:SetText(one.title)
  part.chapter:SetText(BN.Speak("%s, lesson %d of %d", BN.Tongue(School.CHAPTERS[one.chapter]), place, many))
  part.text:SetText(one.text)
  part.more:SetText(one.more or "")
  Lay(one)
  part.back:Usable(School.Before(chosen) ~= nil)
  part.next:Words(after and BN.Speak("Next: %s", BN.Tongue(after.title)) or School.IsRead(chosen) and "That was all of it" or "Done")
  part.next:Usable(after ~= nil or not School.IsRead(chosen))

  UI.Show(part.full, mode == "bit" and (waits > 0 or not School.Few()))
  part.full:Words(School.Few() and "Show all modules" or "Only the modules so far")
  BN.HeadLine(mode ~= "bit" and "" or waits > 0 and BN.Speak("%s still to come, each at its time.", BN.Tongue(BN.Plural(waits, "module"))) or "All modules are there.")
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
