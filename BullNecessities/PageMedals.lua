-- The page Moo's Medals: every achievement that makes your ashes worth more, with what it brings, how far it is and what's still missing for it. What it knows is in Medals.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Medals = BN.UI, BN.Medals
local max = math.max
local format = string.format

local WIDE, HIGH = 760, 446
local TOP = 74                          -- how high the box with the sum is, with the room below it
local LIST, ROWS, ROW = 468, 12, 26     -- the list: how wide it is, how many rows, and how high one is
local BOX = WIDE - LIST - 10            -- the card at the right
local DEEP = 26 + ROWS * ROW            -- and how high it is
local LINES, LINE = 8, 16               -- the list of what's missing in the card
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
  local head = UI.Box(frame, 0, 0, WIDE, TOP - 8, 0.85, 0.5)

  part.head = head
  part.sum = UI.Line(head, "GameFontNormalLarge", 14, -11, WIDE - 330)
  part.under = UI.Line(head, "GameFontHighlightSmall", 14, -31, WIDE - 330)
  part.server = UI.Line(head, "GameFontHighlightSmall", WIDE - 320, -13, 306, "RIGHT")
  part.server:SetTextColor(0.72, 0.67, 0.74)
  part.bar = UI.Bar(head, 14, -49, WIDE - 28, 8, 0.93, 0.62, 0.2)

  part.which = UI.Choice(frame, 0, -TOP, WHICH, function() return which end, function(value) which = value end, 22)
  part.groups = UI.Drop(frame, 177, -TOP, 150, Groups, function() return group end, function(value) group = value end, 22)
  part.sorts = UI.Drop(frame, 331, -TOP, LIST - 331, SORTS, function() return sort end, function(value) sort = value end, 22)
  part.list = UI.List(frame, 0, -TOP - 26, LIST, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 5, -3, 20)
    row.name = UI.Line(row, "GameFontHighlightSmall", 32, -8, 214)
    row.bar = UI.Bar(row, 252, -7, 118, 12, 0.5, 0.34, 0.14)
    row.gain = UI.Line(row, "GameFontNormalSmall", 374, -8, 40, "RIGHT")
    row.pin = CreateFrame("Button", nil, row)
    row.pin:SetPoint("TOPLEFT", 424, -3)
    row.pin:SetWidth(20)
    row.pin:SetHeight(20)
    row.pin.art = UI.Flat(row.pin, PIN, 1, -1, 18, "ARTWORK")
    row.pin:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      Medals.Pin(row.item)
    end)
    UI.Tip(row.pin, function() return row.item and Medals.Pinned(row.item) and "On the small list" or "Put it on the small list" end,
      "The small list stays on your screen and shows how far these are. Without any it shows the closest ones.")
  end, function(row, one)
    local pinned = Medals.Pinned(one)

    row.icon:SetTexture(one.icon)
    row.icon:SetDesaturated(not one.done and one.far == 0)
    BN.Verbatim(row.name, one.name)
    row.name:SetTextColor(one.done and 0.6 or 1, one.done and 0.56 or 0.95, one.done and 0.62 or 0.88)
    UI.Show(row.bar, one.done or one.need)
    row.bar:Color(one.done and 0.2 or 0.5, one.done and 0.42 or 0.34, one.done and 0.27 or 0.14)
    row.bar:Set(one.far, one.done and BN.Tongue("done") or Medals.Far(one))
    row.gain:SetText(format("+%d%%", one.gain))
    UI.Show(row.pin, not one.done or pinned)
    row.pin.art:SetVertexColor(pinned and 1 or 0.42, pinned and 0.78 or 0.36, pinned and 0.3 or 0.44)
  end, function(one, button)
    if button == "RightButton" and not one.done then
      Medals.Pin(one)
    end

    picked = one.id
  end)

  part.search = UI.Input(frame, LIST + 10, -TOP, BOX, 40, "Search: a name, or what to do", function(text) words = text BN.Changed() end)

  local box = UI.Box(frame, LIST + 10, -TOP - 28, BOX, DEEP - 28, 0.85, 0.4)
  local deep = DEEP - 28

  part.box = box
  part.icon = UI.Icon(box, 12, -12, 36)
  part.name = UI.Label(box, "GameFontNormal", 56, -12, BOX - 68)
  part.name:SetTextColor(1, 0.83, 0.45)
  part.text = UI.Label(box, "GameFontHighlightSmall", 12, -58, BOX - 24)
  part.gain = UI.Label(box, "GameFontHighlightSmall", 12, -58, BOX - 24)
  part.gain:SetTextColor(0.6, 0.9, 0.62)
  part.gain:ClearAllPoints()
  part.gain:SetPoint("TOPLEFT", part.text, "BOTTOMLEFT", 0, -6)
  part.far = UI.Bar(box, 12, -120, BOX - 24, 14, 0.62, 0.42, 0.16)
  part.pieces = UI.List(box, 1, -120, BOX - 2, LINES, LINE, function(row)
    row.dot = UI.Art(row, "Dot", 11, -5, 7, 7, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 24, -3, BOX - 104)
    row.count = UI.Line(row, "GameFontHighlightSmall", BOX - 86, -3, 70, "RIGHT")
  end, function(row, piece)
    row.dot:SetVertexColor(piece.done and 0.5 or 0.98, piece.done and 0.85 or 0.72, piece.done and 0.58 or 0.3)
    BN.Verbatim(row.name, piece.text)
    row.name:SetTextColor(piece.done and 0.55 or 0.95, piece.done and 0.52 or 0.9, piece.done and 0.58 or 0.84)
    row.count:SetText(piece.done and "" or Medals.Far(piece))
  end)
  part.help = UI.Button(box, "", 12, -deep + 62, BOX - 24, function()
    if part.way then
      part.way[3]()
    end
  end, "main", 26)
  UI.Tip(part.help, function() return part.way and part.way[1] end, function() return part.way and part.way[2] end)
  part.pin = UI.Button(box, "", 12, -deep + 32, 142, function()
    if part.one then
      Medals.Pin(part.one)
    end
  end, "plain", 22)
  part.theirs = UI.Button(box, "Game's window", 158, -deep + 32, BOX - 170, function()
    if part.one then
      Medals.Theirs(part.one)
    end
  end, "quiet", 22)
  part.empty = UI.Label(box, "GameFontHighlightSmall", 14, -100, BOX - 28, "CENTER")
  part.empty:SetTextColor(0.7, 0.65, 0.72)

  local low = -TOP - DEEP - 10

  part.small = UI.Tick(frame, "Small list on my screen", 2, low, 230, function(on) Medals.Show(on) end)
  UI.Tip(part.small, "Small list on my screen", "The ones with a golden medal, and how far each of them is. Without any it shows the five that you're closest to. /bull medals list does the same.")
  part.pops = UI.Tick(frame, "Tell me when I get one", 236, low, 300, function(on) BN.opt.medalpop = on end)
  UI.Tip(part.pops, "Tell me when I get one", "A small popup says what it is, and how much more every ash is worth from now on.")
end

local EMPTY = { missing = "Nothing is missing here.", done = "None of these yet.", all = "Nothing here." }

local function Card(one)
  local pieces = one and Medals.Parts(one) or {}
  local many = #pieces > 1

  part.one, part.way = one, one and Medals.Help(one) or nil

  for _, thing in ipairs({ part.icon, part.name, part.text, part.gain, part.theirs }) do
    UI.Show(thing, one)
  end

  part.empty:SetText(one and "" or "Pick one at the left.")
  UI.Show(part.far, one and (one.done or one.need))
  UI.Show(part.pieces, one and many)
  UI.Show(part.help, part.way)
  UI.Show(part.pin, one and (not one.done or Medals.Pinned(one)))

  if not one then
    return
  end

  part.icon:SetTexture(one.icon)
  BN.Verbatim(part.name, one.name)
  BN.Verbatim(part.text, one.text)
  part.gain:SetText(BN.Speak(one.done and "+%d%% Soul Ashes from everything, for good." or "+%d%% Soul Ashes from everything, for good, and for all of your characters.", one.gain))

  local y = -58 - part.text:GetHeight() - 6 - part.gain:GetHeight() - 10

  part.far:ClearAllPoints()
  part.far:SetPoint("TOPLEFT", 12, y)
  part.far:Color(one.done and 0.2 or 0.62, one.done and 0.42 or 0.42, one.done and 0.27 or 0.16)
  part.far:Set(one.far, one.done and (one.at and BN.Speak("Done on %s", one.at) or BN.Tongue("done")) or Medals.Far(one))

  if one.done or one.need then
    y = y - 22
  end

  if many then
    part.pieces:ClearAllPoints()
    part.pieces:SetPoint("TOPLEFT", 1, y)
    part.pieces:Rows(max(2, math.floor((DEEP - 28 + y - (part.way and 68 or 38)) / LINE)))
    part.pieces:Set(pieces)
  end

  if part.way then
    part.help:Words(part.way[1])
  end

  part.pin:Words(Medals.Pinned(one) and "Off the small list" or "On the small list")
end

local function Refresh()
  local sum, server = Medals.Sum(), Medals.Server()

  shown = Medals.Find(which, group, sort, words)
  part.which:Refresh()
  part.groups:Refresh()
  part.sorts:Refresh()

  local one = Chosen()

  part.sum:SetText(sum.count > 0 and BN.Speak("+%d%% Soul Ashes from achievements", sum.got) or "Achievements that bring more ashes")
  part.under:SetText(sum.count > 0 and BN.Speak("%d of %d done. All of them together make +%d%%, for good and for all of your characters.", sum.done, sum.count, sum.most)
    or "Ebonhold's addon hasn't told me its list yet.")
  part.server:SetText(server and BN.Speak("Ebonhold counts +%d%%, with Endless Harvest", server) or "")
  part.bar:Set(sum.got / max(1, sum.most))
  part.list.selected = one
  part.list:Set(shown, sum.count == 0 and "Ebonhold's addon hasn't told me its list yet." or words ~= "" and "Nothing has these words." or EMPTY[which])
  Card(one)
  part.small:Set(BN.opt.medallist)
  part.pops:Set(BN.opt.medalpop)
  BN.HeadLine("")
end

BN.Page({ name = "medals", title = "Moo's Medals", plain = "achievements for ashes", moo = 22, big = { WIDE + 28, HIGH + 58 }, build = Build, refresh = Refresh,
  tip = "Every achievement that makes your Soul Ashes worth more for good: how much it brings, how far you are, and what's still missing.",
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

    return { top = part.head, list = part.list, which = part.which and part.which.buttons, sorts = { part.groups, part.sorts }, pin = row and row.item and row.pin or nil, box = part.box, help = part.way and
      part.help or nil, small = Medals.Frame() or part.small, pops = part.pops }
  end })
