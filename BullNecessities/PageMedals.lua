-- The page Moo's Medals: every achievement that makes your ashes worth more, with what it brings, how far it is and what's still missing for it. What it knows is in Medals.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Medals = BN.UI, BN.Medals
local Skin = MooSkin
local floor, max = math.floor, math.max
local format = string.format

local WIDE, HIGH = 760, 446
local TOP = 70                          -- where the line with the buttons begins, below the sum
local HEAD = 30                         -- and how high that line is, with the room below it
local LIST, ROWS, ROW = 468, 12, 26     -- the list: how wide it is, how many rows, and how high one is
local BOX = WIDE - LIST - 12            -- the card at the right
local DEEP = ROWS * ROW                 -- and how high it is
local LINES, LINE = 8, 18               -- the list of what's missing in the card
local FOOT = 44                         -- the buttons at the lower edge of the card, and the golden one above them
local MAIN = 34
local HALF = (BOX - 32) / 2
local PIN = 34                          -- the medal among the simple icons: that's how one puts them on the small list
local WHICH = { { "missing", "Missing", 72 }, { "done", "Done", 54 }, { "all", "All", 42 } }
local SORTS = {
  { "close", "Closest first", "Those that you've nearly done." },
  { "most", "Most ashes first", "Those that bring the most." },
  { "name", "By name" },
}

local which, group, sort, words = "missing", false, "close", ""
local picked                            -- the number of the one in the card
local part = {}
local shown = {}                        -- what the list shows

local function Groups()
  local list = { { false, "All kinds" } }

  for _, one in ipairs(Medals.Groups()) do
    list[#list + 1] = { one.name, one.name, one.missing > 0 and BN.Speak("Still +%d%% to get", one.missing) or "All done" }
  end

  return list
end

local function Chosen()
  for _, one in ipairs(shown) do
    if one.id == picked then
      return one
    end
  end

  return picked and Medals.One(picked) or shown[1]
end

local function Build(frame)
  local head = CreateFrame("Frame", nil, frame)

  head:SetPoint("TOPLEFT", 0, -6)
  head:SetWidth(WIDE)
  head:SetHeight(TOP - 18)
  head:EnableMouse(true)
  UI.Tip(head, "Permanent ash bonus", function()
    local sum, server = Medals.Sum(), Medals.Server()

    return BN.Tongue("Many achievements make every Soul Ash permanently worth more, for all of your characters. This is the sum of yours, and how much there is to get.") .. "\n\n" ..
      BN.Speak("Your achievements: +%d%%", sum.got) .. (server and server ~= sum.got and "\n" .. BN.Speak("Ebonhold counts %d%%", server) .. "\n" .. BN.Tongue("Ebonhold's number has Endless Harvest in it, too.") or "")
  end)
  part.head = head
  -- the one number that matters, with its name below it. At the right, small: how many are done, and how much there is at the most.
  part.got = UI.Line(head, "GameFontNormalLarge", 0, 0, 240)
  part.what = Skin.Ink(UI.Line(head, "GameFontHighlightSmall", 0, -23, 360), "soft")
  part.what:SetText("more Soul Ashes from everything, permanently")
  part.count = Skin.Ink(UI.Line(head, "GameFontHighlightSmall", WIDE - 360, -5, 360, "RIGHT"), "soft")
  part.most = Skin.Ink(UI.Line(head, "GameFontHighlightSmall", WIDE - 360, -23, 360, "RIGHT"), "soft")
  part.bar = UI.Thin(head, 0, -44, WIDE)

  part.which = UI.Choice(frame, 0, -TOP, WHICH, function() return which end, function(value) which = value end, 22)
  part.groups = UI.Drop(frame, 177, -TOP, 150, Groups, function() return group end, function(value) group = value end, 22)
  part.sorts = UI.Drop(frame, 331, -TOP, LIST - 331, SORTS, function() return sort end, function(value) sort = value end, 22)
  part.list = UI.List(frame, 0, -TOP - HEAD, LIST, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 8, -3, 20)
    row.name = UI.Line(row, "GameFontHighlightSmall", 36, -7, 176)
    row.far = UI.Line(row, "GameFontHighlightSmall", 214, -7, 104, "RIGHT")
    row.bar = UI.Thin(row, 326, -11, 46)
    row.tick = UI.Art(row, "Tick", 361, -8, 11, 11, "OVERLAY")
    row.gain = UI.Line(row, "GameFontHighlightSmall", 376, -7, 38, "RIGHT")
    Skin.Ink(row.far, "soft")
    row.pin = CreateFrame("Button", nil, row)
    row.pin:SetPoint("TOPLEFT", 424, -3)
    row.pin:SetWidth(20)
    row.pin:SetHeight(20)
    row.pin.art = UI.Flat(row.pin, PIN, 2, -2, 16, "ARTWORK")
    UI.Row(row.pin, "HIGHLIGHT", 20, "veil", 0.12)
    row.pin:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      Medals.Pin(row.item)
    end)
    UI.Tip(row.pin, function() return row.item and Medals.Pinned(row.item) and "Take it off my screen" or "Show it on my screen" end,
      "The small list stays on your screen and shows how far these are. Without any it shows the closest ones.")
  end, function(row, one)
    local pinned = Medals.Pinned(one)

    row.icon:SetTexture(one.icon)
    row.icon:SetDesaturated(not one.done and one.far == 0)
    BN.Verbatim(row.name, one.name)
    Skin.Ink(row.name, one.done and "soft" or "ink")
    Skin.Ink(row.gain, one.done and "soft" or "ink")
    UI.Show(row.bar, one.need and not one.done)
    UI.Show(row.tick, one.done)
    row.bar:Set(one.far)
    row.far:SetText(one.done and (one.at or BN.Tongue("done")) or Medals.Far(one, true))
    row.gain:SetText(format("+%d%%", one.gain))
    UI.Show(row.pin, not one.done or pinned)
    Skin.Fill(row.pin.art, pinned and "goldink" or "faint")
  end, function(one, button)
    if button == "RightButton" and not one.done then
      Medals.Pin(one)
    end

    picked = one.id
  end)

  part.search = UI.Input(frame, LIST + 12, -TOP, BOX, 40, "Search: a name, or what to do", function(text) words = text BN.Changed() end)
  part.search:SetHeight(22)

  local box = UI.Box(frame, LIST + 12, -TOP - HEAD, BOX, DEEP, 0.85, 0.4)

  part.box = box
  part.icon = UI.Icon(box, 12, -12, 36)
  part.name = UI.Label(box, "GameFontNormal", 58, -13, BOX - 70)
  part.kind = UI.Line(box, "GameFontHighlightSmall", 58, -32, BOX - 70)
  part.text = UI.Label(box, "GameFontHighlightSmall", 12, -60, BOX - 24)
  part.gain = UI.Line(box, "GameFontNormalLarge", 12, -90, 54)
  part.why = UI.Label(box, "GameFontHighlightSmall", 70, -90, BOX - 82)
  part.far = UI.Line(box, "GameFontHighlightSmall", 12, -120, BOX - 40)
  part.tick = UI.Art(box, "Tick", BOX - 23, -120, 11, 11, "OVERLAY")
  part.meter = UI.Thin(box, 12, -138, BOX - 24)
  Skin.Ink(part.name, "ink")
  Skin.Ink(part.kind, "soft")
  Skin.Ink(part.why, "soft")
  part.why:SetText("Soul Ashes from everything, permanently and for all of your characters.")
  -- a ring is open, a tick is done
  part.pieces = UI.List(box, 4, -150, BOX - 8, LINES, LINE, function(row)
    row.ring = Skin.Fill(UI.Art(row, "Ring", 9, -5, 9, 9, "OVERLAY"), "faint")
    row.tick = UI.Art(row, "Tick", 8, -4, 11, 11, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 26, -3, BOX - 124)
    row.count = UI.Line(row, "GameFontHighlightSmall", BOX - 98, -3, 74, "RIGHT")
    Skin.Ink(row.count, "soft")
  end, function(row, piece)
    UI.Show(row.ring, not piece.done)
    UI.Show(row.tick, piece.done)
    -- without a number behind it there's room for a long name
    row.name:SetWidth((piece.done or piece.need <= 1) and BOX - 48 or BOX - 124)
    BN.Verbatim(row.name, piece.text)
    Skin.Ink(row.name, piece.done and "soft" or "ink")
    row.count:SetText(piece.done and "" or Medals.Far(piece, true))
  end, function(piece)
    if not piece.done and part.one and part.one.id == BN.Circle.id then
      BN.Circle.Go(piece.text)
    end
  end)
  part.help = UI.Button(box, "", 12, -DEEP + FOOT + MAIN - 8, BOX - 24, function()
    if part.way then
      part.way[3]()
    end
  end, "main", 26)
  UI.Tip(part.help, function() return part.way and part.way[1] end, function() return part.way and part.way[2] end)
  part.pin = UI.Button(box, "", 12, -DEEP + FOOT - 8, HALF, function()
    if part.one then
      Medals.Pin(part.one)
    end
  end, "plain", 24)
  part.theirs = UI.Button(box, "The game's window", BOX - 12 - HALF, -DEEP + FOOT - 8, HALF, function()
    if part.one then
      Medals.Theirs(part.one)
    end
  end, "quiet", 24)
  part.empty = UI.Label(box, "GameFontHighlightSmall", 14, -14, BOX - 28, "CENTER")
  Skin.Ink(part.empty, "soft")

  local low = -TOP - HEAD - DEEP - 12

  part.small = UI.Tick(frame, "Small list on my screen", 0, low, 230, function(on) Medals.Show(on) end)
  UI.Tip(part.small, "Small list on my screen", "The ones with a golden medal, and how far each of them is. Without any it shows the five that you're closest to. /bull medals list does the same.")
  part.pops = UI.Tick(frame, "Tell me when I get one", 236, low, 300, function(on) BN.opt.medalpop = on end)
  UI.Tip(part.pops, "Tell me when I get one", "A small popup says what it is, and how much more every ash is worth from now on.")
  -- as long as there's no list there's nothing else
  part.void = UI.Empty(frame, WIDE, HIGH, 22)
end

local EMPTY = { missing = "Nothing is missing here.", done = "None of these yet.", all = "Nothing here." }

local function Card(one)
  local pieces = one and Medals.Parts(one) or {}
  local many = #pieces > 1
  local goes = one and (one.done or one.need)

  part.one, part.way = one, one and Medals.Help(one) or nil

  for _, thing in ipairs({ part.icon, part.name, part.kind, part.text, part.gain, part.why, part.theirs }) do
    UI.Show(thing, one)
  end

  local pins = one and (not one.done or Medals.Pinned(one))

  part.empty:SetText(one and "" or "Pick one at the left.")
  UI.Show(part.far, goes)
  UI.Show(part.meter, goes)
  UI.Show(part.tick, one and one.done)
  UI.Show(part.pieces, one and many)
  UI.Show(part.help, part.way)
  UI.Show(part.pin, pins)

  if not one then
    return
  end

  part.icon:SetTexture(one.icon)
  BN.Verbatim(part.name, one.name)
  part.kind:SetText(one.group)
  BN.Verbatim(part.text, one.text)
  part.gain:SetText(format("+%d%%", one.gain))

  -- one below the other, each as high as its words need it
  local y = -13 - part.name:GetHeight() - 4

  part.kind:SetPoint("TOPLEFT", 58, y)
  y = math.min(-60, y - 24)
  part.text:SetPoint("TOPLEFT", 12, y)
  y = y - part.text:GetHeight() - 12
  part.gain:SetPoint("TOPLEFT", 12, y - 2)
  part.why:SetPoint("TOPLEFT", 70, y)
  y = y - max(22, part.why:GetHeight()) - 12

  if goes then
    part.far:SetPoint("TOPLEFT", 12, y)
    part.tick:SetPoint("TOPLEFT", BOX - 23, y)
    part.meter:SetPoint("TOPLEFT", 12, y - 18)
    part.far:SetText(one.done and (one.at and BN.Speak("Done on %s", one.at) or BN.Tongue("done")) or Medals.Far(one))
    part.meter:Set(one.far)
    y = y - 30
  end

  -- the nine artisans: where each of them stands, and a click leads there
  if one.id == BN.Circle.id then
    for _, piece in ipairs(pieces) do
      piece.hover = not piece.done and BN.Circle.Hover(piece.text) or nil
    end
  end

  if many then
    part.pieces:SetPoint("TOPLEFT", 4, y)
    part.pieces:Rows(max(2, floor((DEEP + y - FOOT - (part.way and MAIN or 0)) / LINE)))
    part.pieces:Set(pieces)
  end

  if part.way then
    -- golden only for one that's in the list
    part.help:Words(part.way[1])
    part.help:Look(shown[1] and "main" or "plain")
  end

  part.pin:Words(Medals.Pinned(one) and "Take it off my screen" or "Show it on my screen")
end

local function Refresh()
  local sum, server = Medals.Sum(), Medals.Server()

  shown = Medals.Find(which, group, sort, words)
  part.which:Refresh()
  part.groups:Refresh()
  part.sorts:Refresh()

  local one = Chosen()

  local there = sum.count > 0

  part.got:SetText(format("+%d%%", server or sum.got))
  part.count:SetText(BN.Speak("%d of %d achievements done", sum.done, sum.count))
  part.most:SetText(BN.Speak("+%d%% is the most", max(sum.most, server or 0)))
  part.void:Set(not there and "Waiting for Ebonhold. This takes a moment." or nil)

  -- nothing to choose from as long as there's nothing
  for _, thing in ipairs({ part.head, part.groups, part.sorts, part.search, part.list, part.box, part.small, part.pops }) do
    UI.Show(thing, there)
  end

  part.which:Show(there)
  part.bar:Set(sum.got / max(1, sum.most))
  part.list.selected = one
  part.list:Set(shown, words ~= "" and "Nothing found. Try other words." or EMPTY[which])
  Card(one)
  part.small:Set(BN.opt.medallist)
  part.pops:Set(BN.opt.medalpop)
  BN.HeadLine("")
end

BN.Page({ name = "medals", title = "Moo's Medals", plain = "achievements for ashes", moo = 22, big = { WIDE + 28, HIGH + 58 }, build = Build, refresh = Refresh,
  tip = "Every achievement that makes your Soul Ashes permanently worth more: how much it brings, how far you are, and what's still missing.",
  has = function()
    local sum = Medals.Sum()

    return sum.count > 0 and BN.Speak("You have +%d%% of +%d%%.", sum.got, sum.most) or nil
  end,
  -- more: the number of one of them, or "list" for the small list
  show = function(more)
    local one = tonumber(more) and Medals.One(tonumber(more))

    if one then
      picked, which, group, words = one.id, one.done and "all" or "missing", false, ""

      if part.search then
        part.search:SetText("")
      end

      for index, other in ipairs(Medals.Find(which, group, sort, words)) do
        if other == one and part.list then
          part.list:To(max(1, index - 4))
        end
      end
    end
  end,
  parts = function()
    local row = part.list and part.list.rows[1]
    local void = part.void and part.void:IsShown() and part.void

    -- a walkthrough has something to point at, too, as long as there's no list
    if void then
      return { top = void, list = void, box = void, small = Medals.Frame() or void }
    end

    return { top = part.head, list = part.list, which = part.which and part.which.buttons, sorts = { part.groups, part.sorts }, pin = row and row.item and row.pin or nil, box = part.box, help = part.way and
      part.help or nil, small = Medals.Frame() or part.small, pops = part.pops }
  end })
