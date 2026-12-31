-- The call board as a view of its own: all of its contracts in one list, with a button on each that takes it, turns it in or gives it up. It's on the
-- page Toolbelt, and it can have a window of its own.

local _, BN = ...

local UI, Belt = BN.UI, BN.Belt
local format, gsub = string.format, string.gsub

local ROWS, ROW = 7, 30                 -- two lines each: names and wishes of the board are too long to share one
local MANY = 5                          -- it asks before it fills your quest log with more than that
local HIGH = 300

local part
local kind = "all"                      -- which contracts it shows
local text = ""                         -- what's in the search

-- { name, words, the board's kinds, tip }
local KINDS = {
  { "all", "All", 34 }, { "now", "Mine", 40, "The ones that you've taken, and those that can be turned in." }, { "world", "World", 46, "Creatures out in the world." },
  { "dungeon", "Dungeons", 64, "Bosses and creatures in dungeons." }, { "raid", "Raids", 42, "What raids are asked for." },
  { "torment", "Torment", 56, "What a Torment contract asks for can be done once for your whole account, with one character." }, { "craft", "Professions", 74, "Things to gather or to craft." },
  { "other", "Other", 44, "Everything else." },
}
local BELONGS = { [1] = "dungeon", [2] = "raid", [7] = "torment", [3] = "world", [4] = "craft" }
local ORDER = { [BN.DONE] = 1, [BN.TAKEN] = 2, [BN.FREE] = 3, [BN.OVER] = 4 }
local EVERY = { [0] = "today", [1] = "this week", [2] = "once" }

local function Fits(one)
  return (one.minLevel or 0) <= UnitLevel("player")
end

-- what it wants, in few words, and how far you are
local function Wants(one)
  local quest = BN.Quest(one.questId)
  local count, name = BN.Asks(one)

  if name then
    local bags, banks = BN.Have(name)

    return format("%d %s", count, name), bags >= count and UI.GREEN .. "you have them|r" or format("%d in your bags%s", bags, banks > 0 and
      format(", %d in banks", banks) or "")
  end

  for _, piece in ipairs(quest and quest.parts or {}) do
    if piece.need and not piece.done then
      return gsub(gsub(one.objectives or "", "%.%s*$", ""), "^Kill (%d)", "%1"), format("%d/%d", piece.have or 0, piece.need)
    end
  end

  return (gsub(gsub(one.objectives or "", "%.%s*$", ""), "^Kill (%d)", "%1"))
end

-- without a board here a gray button needs a word about where the next one is
local function Next()
  local board, stone = BN.NextBoard()

  return "\n\nFor that you have to stand next to a call board, or have the Toolbelt's." .. (board and format(" The next one is in %s.", stone and stone.name or board.name or "?") or "")
end

local function Items()
  local board, list = BN.Board(), {}
  local done, free = 0, 0

  for _, one in ipairs(board and board.quests or {}) do
    local state = BN.State(one)
    local fits = Fits(one)
    local mine = state == BN.TAKEN or state == BN.DONE
    local group = BELONGS[one.category] or "other"
    local words = text ~= "" and string.lower((one.title or "") .. " " .. (one.objectives or ""))

    done = done + (state == BN.DONE and (one.cost or 0) == 0 and 1 or 0)

    if (kind == "all" or kind == "now" and mine or kind == group) and (not words or string.find(words, string.lower(text), 1, true)) then
      free = free + (state == BN.FREE and fits and (one.cost or 0) == 0 and not BN.OnlyOnce(one) and not BN.Refused(one.questId) and 1 or 0)
      list[#list + 1] = { one = one, state = state, fits = fits }
    end
  end

  table.sort(list, function(a, b)
    local x, y = ORDER[a.state] or 5, ORDER[b.state] or 5

    if a.fits ~= b.fits then
      return a.fits
    elseif x ~= y then
      return x < y
    elseif (a.one.ashes or 0) ~= (b.one.ashes or 0) then
      return (a.one.ashes or 0) > (b.one.ashes or 0)
    end

    return a.one.questId < b.one.questId
  end)

  return list, done, free
end

-- a click on the button of a row
local function Act(item)
  local one, state = item.one, item.state

  BN.AllowBoard()

  if state == BN.TAKEN then
    UI.Ask("Give it up?", format("%s goes back to the call board. What you've done for it so far is lost.", one.title), "Give it up", function() BN.GiveUp(one.questId) end, "Keep it", true)
  elseif (one.cost or 0) > 0 then
    BN.Say(state == BN.DONE and "%s takes gold when it's turned in, so please do that in Ebonhold's own window. Right-click the tab \"Call board\" for it." or
      "%s costs gold, so please take that one in Ebonhold's own window. Right-click the tab \"Call board\" for it.", one.title)
  elseif not BN.CanBoard() then
    BN.Say("That works at a call board, or anywhere with the Toolbelt's.")
  elseif state == BN.FREE and BN.OnlyOnce(one) then
    UI.Ask("Once per account", format("%s can be done once for your whole account, with one character only. Take it with this one?", one.title), "Take it", function()
      if not BN.Queue("accept", one.questId, true) then
        BN.Say(BN.Refused(one.questId) or "One moment, the board is still answering.")
      end
    end, "Not now")
  elseif not BN.Queue(state == BN.DONE and "claim" or "accept", one.questId, true) then
    BN.Say(BN.Refused(one.questId) or "One moment, the board is still answering.")
  end
end

local function Several(state)
  return function()
    local room, asked = BN.Room(0), 0

    BN.AllowBoard()

    if not BN.CanBoard() then
      return BN.Say("That works at a call board, or anywhere with the Toolbelt's.")
    end

    for _, item in ipairs(state == BN.DONE and BN.Finished() or part.list.items) do
      local one = item.one or item

      if state == BN.DONE then
        asked = asked + (BN.Queue("claim", one.questId, true) and 1 or 0)
      elseif item.state == BN.FREE and item.fits and (one.cost or 0) == 0 and not BN.OnlyOnce(one) and room > 0 and not BN.Refused(one.questId) and BN.Queue("accept", one.questId, true) then
        room, asked = room - 1, asked + 1
      end
    end

    if asked == 0 then
      BN.Say(state == BN.DONE and "Nothing to turn in right now." or room <= 0 and "Your quest log is full." or "Nothing to take right now.")
    end
  end
end

-- the ones that you've taken and that aren't finished, as the list shows them
local function Open()
  local list = {}

  for _, item in ipairs(part.list.items) do
    list[#list + 1] = item.state == BN.TAKEN and item.one or nil
  end

  return list
end

-- the button for everything on the list: takes them, or on "Mine" gives them up
local function All()
  if kind == "now" then
    local list = Open()

    UI.Ask({ "giveupall", format("Give up %s?", BN.Plural(#list, "contract")) }, "They go back to the call board, and what you've done for them so far is lost. Finished ones stay. In Moo's Routes their ticks stay, too.",
      "Give them up", function() BN.GiveUpAll(list) end, "Keep them", true)
    return
  end

  local count = 0

  for _, item in ipairs(part.list.items) do
    count = count + (item.state == BN.FREE and item.fits and (item.one.cost or 0) == 0 and not BN.OnlyOnce(item.one) and not BN.Refused(item.one.questId) and 1 or 0)
  end

  count = math.min(count, BN.Room(0))

  if count > MANY then
    UI.Ask({ "takeall", format("Take %d contracts?", count) }, "That's as many as your quest log has room for, from every zone that the list shows. For the ones around you, Moo's Routes takes only those that fit together.",
      "Take them", Several(BN.FREE), "Not now")
  else
    Several(BN.FREE)()
  end
end

local LOOKS = { [BN.FREE] = { "Take", "plain" }, [BN.TAKEN] = { "Give up", "quiet" }, [BN.DONE] = { "Turn in", "main" } }

function BN.BuildBoardView(frame)
  local box = UI.Box(frame, 0, 0, BN.WIDE, HIGH)

  part = {}
  part.kinds = UI.Choice(box, 8, -6, KINDS, function() return kind end, function(value) kind = value end, 20)
  part.search = UI.Input(box, 448, -6, 98, 40, "Search", function(words) text = strtrim(words) end)
  part.near = UI.Line(box, "GameFontHighlightSmall", 552, -11, 92, "RIGHT")

  for _, one in ipairs({ { "Contract", 10, 160 }, { "How often", 398, 100 }, { "Ashes", 500, 62, "RIGHT" } }) do
    UI.Line(box, "GameFontNormalSmall", one[2], -33, one[3], one[4]):SetText(one[1])
  end

  part.list = UI.List(box, 1, -47, BN.WIDE - 2, ROWS, ROW, function(row)
    row.name = UI.Line(row, "GameFontHighlight", 10, -2, 384)
    row.what = UI.Line(row, "GameFontHighlightSmall", 10, -16, 384)
    row.what:SetTextColor(0.76, 0.7, 0.78)
    row.tally = UI.Line(row, "GameFontHighlightSmall", 398, -9, 104)
    row.tally:SetTextColor(0.7, 0.65, 0.72)
    row.ashes = UI.Line(row, "GameFontHighlightSmall", 500, -9, 62, "RIGHT")
    row.go = UI.Button(row, "", 570, -6, 66, function()
      if row.item then
        Act(row.item)
      end
    end, "plain", 17)
  end, function(row, item)
    local one, look = item.one, LOOKS[item.state]
    local what, far = Wants(one)
    local all = math.max(1, one.max or 1)
    local queued = BN.Queued(one.questId)

    row.name:SetText((item.state == BN.OVER or not item.fits) and UI.GREY .. one.title .. "|r" or UI.WHITE .. one.title .. "|r")
    row.what:SetText((what or "") .. (far and UI.GOLD .. "  " .. far .. "|r" or ""))
    row.tally:SetText(format("%d of %d %s", one.done or 0, all, EVERY[one.cadence or 0] or ""))
    row.ashes:SetText((one.ashes or 0) > 0 and UI.Pay(one.ashes, BN.Short(one.ashes)) or UI.GREY .. "-|r")
    UI.Show(row.go, look ~= nil and item.fits)

    if look then
      row.go:Words(queued and "..." or look[1])
      row.go:Look(look[2])
      row.go:Usable(not queued and (item.state == BN.TAKEN or BN.CanBoard() ~= nil))
    end

    item.tipTitle = one.title
    item.farm = BN.Farm.Named(select(2, BN.Asks(one)))
    item.tip = format("%s\n%s.%s%s%s%s", one.objectives ~= "" and one.objectives or one.title, gsub(BN.Tally(one), "^d", "D"), BN.OnlyOnce(one) and "\nOnce for your whole account, with one character only." or "", not item.fits and format("\nFrom level %d.", one.minLevel) or "",
      BN.Refused(one.questId) and "\n" .. BN.Refused(one.questId) or "", item.farm and "\n\nClick to see where to get it." or "") .. (item.state ~= BN.TAKEN and not BN.CanBoard() and Next() or "")
  end, function(item)
    if item.farm then
      BN.OpenPage("farm", item.farm.id)
    end
  end)
  part.sum = UI.Line(box, "GameFontHighlightSmall", 12, -264, 330)
  part.sum:SetTextColor(0.72, 0.67, 0.74)
  -- the main switch right here, because this is where somebody looks who didn't want that
  part.mine = UI.Tick(box, "Take and turn in for me", 12, -278, 200, function(on)
    BN.opt.board = on
    BN.StopBoard()
    BN.Say(on and "Contracts are taken and turned in for you. The settings say which ones." or "Nothing at the call board happens by itself any more, only what you click on.")
  end)
  UI.Tip(part.mine, "Take and turn in for me", "Without the tick nothing is taken, turned in or given back by itself, only what you click on.")
  part.which = UI.Button(box, "Which ones", 222, -278, 116, function() BN.PointSetting("self", "board") end, "quiet", 18)
  UI.Tip(part.which, "Which ones", "The settings: for your route, dungeons, raids, the page \"Other\" and what works once per account.")
  part.take = UI.Button(box, "", 350, -270, 142, All, "plain", 24)
  UI.Tip(part.take, function() return kind == "now" and "Give up all of these" or "Take all of these" end, function()
    return kind == "now" and "Every contract on the list that isn't finished goes back to the board. It asks first." or
      "Takes every contract that the list shows right now, as far as your quest log has room. Those that cost gold and those that work once for your account are left out."
  end)
  part.done = UI.Button(box, "", 498, -270, 146, Several(BN.DONE), "main", 24)
  UI.Tip(part.done, "Turn in everything that's done", "All finished contracts, from any zone.")
end

function BN.DrawBoardView()
  local list, done, free = Items()
  local can, daily = BN.CanBoard(), BN.Resets()

  BN.KeepBoard()
  part.kinds:Refresh()
  part.mine:Set(BN.opt.board)
  part.mine:Usable(BN.Switch.On("routes"))
  part.list:Set(list, not BN.Board() and "Asking for the call board..." or "Nothing of that kind on the board.")
  part.near:SetText(can == "belt" and UI.GREEN .. "works here|r" or can and UI.GREEN .. "at the board|r" or UI.GREY .. "no board here|r")
  part.sum:SetText(format("%s shown.%s", BN.Plural(#list, "contract"), daily > 0 and format(" The daily ones start again in %d:%02d hours.", math.floor(daily / 3600), math.floor(daily / 60) % 60) or ""))

  if kind == "now" then
    local open = #Open()

    part.take:Look("danger")
    part.take:Words(open > 0 and format("Give up all (%d)", open) or "Nothing to give up")
    part.take:Usable(open > 0)
  else
    part.take:Look("plain")
    part.take:Words(free > 0 and format("Take all of these (%d)", free) or "Nothing to take")
    part.take:Usable(can and free > 0)
  end

  part.done:Words(done > 0 and format("Turn in all (%d)", done) or "Nothing to turn in")
  part.done:Usable(can and done > 0)
end
