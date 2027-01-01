-- The calculator of the skill tree: any number of ranks of a step, what they cost with everything that has to come before them, what's still missing, and what it takes to get there. Soul Essence only comes from a
-- prestige, so it works its way back to the shards that one has to have before it (a player's wish: nobody wants to prestige with too few of them for ten more ranks of Endless Harvest). Nothing is bought or picked
-- by calculating. The sums are in Chosen.lua and Mint.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Tree, Mint, Summit, Takings = BN.UI, BN.Tree, BN.Mint, BN.Summit, BN.Takings
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local WIDE = 420
local INNER = WIDE - 36
local FIRST = 10                        -- so many ranks at the start: every tenth one doubles what Endless Harvest gives
local MOST = 5000
local ROW = 18
local ORDER = { "ash", "shard", "artisan", "essence" }
local NAMES = { ash = "Soul Ashes", shard = "Soul Shards", essence = "Soul Essence", artisan = "Artisan Souls" }
local WAYS = { dungeon = "in dungeons", raid = "in raids", portal = "at Demonic Portals", board = "at the call board", world = "out in the world" }

local window
local part = {}
local chosen                            -- the number of the step
local count = FIRST

local function Gold(text)
  return UI.GOLD .. text .. "|r"
end

local function Color(currency, text)
  local color = Tree.MONEY[currency] or Tree.MONEY.ash

  return format("|cff%02x%02x%02x%s|r", color[1] * 255, color[2] * 255, color[3] * 255, text)
end

-- "+1,250%"
local function Percent(number)
  return format("+%s%%", BN.Number(floor(number + 0.5)))
end

-- how long it takes to earn that, with what has been measured so far: " That's about 3 h in dungeons, the way you've played so far."
local function Time(much, what)
  local seconds, way = Takings.Time(much, what)

  return seconds and " " .. BN.Speak("That's about %s %s, the way you've played so far.", BN.Tongue(BN.Long(seconds)), BN.Tongue(WAYS[way] or "")) or ""
end

-- What it takes to get so much essence that's still missing: some sentences
local function Way(missing)
  local next = Mint.Next()
  local prestiges, _, short = Mint.Cost(missing)
  local lines = { BN.Speak("Soul Essence only comes from a prestige. Your next one is number %d, and there %s Soul Shards make one.", Mint.Done() + 1, BN.Number(next.rate)) }

  if prestiges > 1 then
    lines[2] = BN.Speak("It gives %s at the most, so this takes %s.", BN.Number(next.most or 0), Gold(BN.Tongue(BN.Plural(prestiges, "prestige")))) .. (next.room and next.room > 0 and " " ..
      BN.Speak("For the most out of the next one you're missing %s shards.", BN.Number(next.room)) or "") .. Time(short, "shard")
  elseif short > 0 then
    lines[2] = UI.EMBER .. BN.Speak("Don't prestige yet: %s Soul Shards are missing for it.", BN.Number(short)) .. "|r" .. Time(short, "shard")
  else
    lines[2] = UI.GREEN .. BN.Tongue("You have enough shards: after that prestige you can pay all of it.") .. "|r"
  end

  if next.ashes > 0 then
    lines[3] = BN.Speak("A prestige also needs %s Soul Ashes that you've banked, spent or not. %s are missing.", BN.Number(next.gate), BN.Number(next.ashes))
  end

  return table.concat(lines, "\n")
end

-- the steps for the list: the Endless ones, and the one that somebody has clicked in the tree
local function Steps()
  local list, there = {}, false

  for _, one in ipairs(Tree.EndlessList()) do
    list[#list + 1] = { one.id, one.name }
    there = there or one.id == chosen
  end

  if chosen and not there then
    table.insert(list, 1, { chosen, (Tree.Node(chosen, 1)) })
  end

  return list
end

local function Set(number)
  count = max(1, min(MOST, floor(tonumber(number) or 1)))

  local one = chosen and Tree.Estimate(chosen, count)

  -- no more than there are
  if one and one.to > one.from then
    count = one.to - one.from
  end

  BN.Changed()
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesCalc", UIParent)
  window:Hide()
  window:SetWidth(WIDE)
  window:SetHeight(300)
  -- in front of the tree, so that one can click on its steps meanwhile
  window:SetFrameStrata("DIALOG")
  window:SetToplevel(true)
  UI.Sizable(window, "calc", false)
  UI.Place(window, "calc", min(460, floor(UIParent:GetWidth() / 2 - WIDE / 2 - 10)), 40)
  UI.Drag(window, "calc")
  UI.Fill(window, 0.085, 0.065, 0.115, 0.985)
  UI.Edge(window, 0.8)
  UI.Escape("BullNecessitiesCalc")
  UI.Line(window, "GameFontNormalLarge", 18, -15, 300):SetText("What would that cost?")

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -12, -12)
  UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  part.step = UI.Drop(window, 18, -44, INNER, Steps, function() return chosen end, function(id)
    chosen = id
    Set(count)
  end, 24)
  UI.Tip(part.step, "Which step", "The Endless ones are in this list. For any other one click it in the tree while this is open.")
  UI.Line(window, "GameFontHighlight", 18, -81, 90):SetText("More ranks")

  for index, one in ipairs({ { "-10", -10, 34 }, { "-1", -1, 28 }, { "+1", 1, 28 }, { "+10", 10, 34 } }) do
    local x = ({ 104, 141, 231, 262 })[index]

    UI.Button(window, one[1], x, -76, one[3], function() Set(count + one[2]) end, "quiet", 22)
  end

  part.number = UI.Input(window, 172, -76, 56, 4, "", function(text)
    if tonumber(text) and tonumber(text) ~= count then
      Set(text)
    end
  end)
  part.number:SetHeight(22)
  part.number:SetNumeric(true)
  part.number:SetJustifyH("CENTER")
  part.number:SetTextInsets(4, 4, 0, 0)
  -- what somebody has typed becomes what it really is
  part.number:HookScript("OnEditFocusLost", BN.Changed)
  UI.Tip(part.number, "How many", "Type how many more ranks you want.")
  part.ranks = UI.Line(window, "GameFontHighlightSmall", 302, -82, WIDE - 302 - 18, "RIGHT")
  part.ranks:SetTextColor(0.78, 0.73, 0.8)
  part.box = UI.Box(window, 18, -108, INNER, 24, 0.9, 0.5)

  for index, words in ipairs({ { "It costs", 128, 84 }, { "You have", 212, 84 }, { "Missing", 296, 80 } }) do
    local head = UI.Line(part.box, "GameFontHighlightSmall", words[2], -6, words[3], "RIGHT")

    head:SetTextColor(0.62, 0.57, 0.64)
    head:SetText(words[1])
    part.box["head" .. index] = head
  end

  part.rows = {}

  for index = 1, #ORDER + 1 do
    local y = -6 - index * ROW

    part.rows[index] = { UI.Line(part.box, "GameFontHighlightSmall", 10, y, 116), UI.Line(part.box, "GameFontHighlightSmall", 128, y, 84, "RIGHT"), UI.Line(part.box, "GameFontHighlightSmall", 212, y, 84, "RIGHT"),
      UI.Line(part.box, "GameFontHighlightSmall", 296, y, 80, "RIGHT") }
  end

  part.before = UI.Label(window, "GameFontHighlightSmall", 20, -140, INNER - 4)
  part.before:SetTextColor(0.78, 0.73, 0.8)
  part.gives = UI.Label(window, "GameFontHighlightSmall", 20, -160, INNER - 4)
  part.way = UI.Label(window, "GameFontHighlightSmall", 20, -180, INNER - 4)
  part.way:SetSpacing(3)
  part.pick = UI.Button(window, "Pick these ranks", 18, -260, 190, function()
    Tree.Unchoose(chosen, true)

    local ok, why = Tree.Choose(chosen, count)

    if not ok and why then
      BN.Say(why)
    else
      BN.OpenPage("ash", "web")
    end
  end, "main", 26)
  UI.Tip(part.pick, "Pick these ranks", "Puts them on the tree, with everything in front of them. Nothing is bought before you click Apply Changes there.")
  part.table = UI.Button(window, "All prestiges in a table", 214, -260, INNER - 196, function() BN.OpenPage("goals", "prestige") end, "quiet", 26)
  UI.Tip(part.table, "All prestiges in a table", "What each of the 75 takes and gives, also with other numbers than your own.")
end

local function Refresh()
  if not window or not window:IsShown() then
    return
  end

  local one = chosen and Tree.Estimate(chosen, count)
  local bridge = Tree.Bridge()
  local y, rows = -108, 0

  part.step:Refresh()

  if not part.number:HasFocus() then
    part.number:SetText(tostring(count))
  end

  part.ranks:SetText(one and (one.from >= one.top and UI.GREEN .. BN.Tongue("You have all of it.") .. "|r" or BN.Speak(one.to > one.from + 1 and "rank %d to %d" or "rank %d", one.from + 1, one.to)) or "")

  local missing = {}

  local function Row(words, cost, have)
    local short = max(0, ceil(cost - have))

    rows = rows + 1

    for index, text in ipairs({ words, BN.Number(cost), BN.Number(have), short > 0 and UI.EMBER .. BN.Number(short) .. "|r" or UI.GREEN .. BN.Tongue("nothing") .. "|r" }) do
      part.rows[rows][index]:SetText(text)
    end

    return short > 0 and short or nil
  end

  for _, currency in ipairs(one and ORDER or {}) do
    if (one.costs[currency] or 0) > 0 then
      missing[currency] = Row(Color(currency, BN.Tongue(NAMES[currency])), one.costs[currency], tonumber((BN.Call(bridge.Pool, currency))) or 0)
    end
  end

  -- the essence that's missing in shards, because that's what one collects before a prestige
  if missing.essence then
    local _, all = Mint.Cost(missing.essence)
    local _, shards = Mint.Have()

    Row(Color("shard", BN.Tongue("Shards for that")), all, shards)
  end

  for index, row in ipairs(part.rows) do
    for _, text in ipairs(row) do
      UI.Show(text, index <= rows)
    end
  end

  part.box:SetHeight(26 + max(1, rows) * ROW)
  y = y - 26 - max(1, rows) * ROW - 8

  -- a line of words below the last one, as high as it needs
  local function Put(label, text)
    label:SetText(text or "")
    UI.Show(label, text)

    if text then
      label:ClearAllPoints()
      label:SetPoint("TOPLEFT", 20, y)
      y = y - ceil(label:GetHeight()) - 7
    end
  end

  Put(part.before, not one and (Tree.Ready() and "Click a step in the tree, or take one out of the list." or "Open Ebonhold's skill tree once, then I can read it.") or one.why and UI.EMBER .. BN.Tongue(one.why) .. "|r" or
    one.before > 0 and BN.Speak("That's with %s in front of it. Without: %s.", BN.Tongue(BN.Plural(one.before, "step")), BN.Number(one.cost) .. " " .. BN.Tongue(Tree.Currency(one.currency, one.cost))) or nil)

  local gives

  if one and one.id == Summit.HARVEST and one.to > one.from then
    local ashes, shards = Summit.Gains(one.from)
    local ashes2, shards2 = Summit.Gains(one.to)

    gives = ashes2 and shards2 and BN.Speak("What it gives: %s ashes and %s shards. Now it's %s and %s.", Gold(Percent(ashes2)), Gold(Percent(shards2)), Percent(ashes or 0), Percent(shards or 0)) .. (one.to % 10 ~= 0 and " " ..
      BN.Speak("Every tenth rank doubles all of it, so rank %d is worth more.", ceil(one.to / 10) * 10) or "") or nil
  elseif one and one.to > one.from then
    for _, endless in ipairs(Tree.EndlessList()) do
      gives = gives or endless.id == one.id and endless.gives and BN.Speak("Each rank: %s", endless.gives) or nil
    end
  end

  Put(part.gives, gives)

  local way = {}

  if missing.ash then
    way[#way + 1] = BN.Speak("%s Soul Ashes are missing.", BN.Number(missing.ash)) .. Time(missing.ash, "ash")
  end

  if missing.shard then
    way[#way + 1] = BN.Speak("%s Soul Shards are missing.", BN.Number(missing.shard)) .. Time(missing.shard, "shard")
  end

  if missing.essence then
    way[#way + 1] = Way(missing.essence)
  end

  if missing.artisan then
    way[#way + 1] = BN.Speak("%s Artisan Souls are missing. They come from gathering and crafting.", BN.Number(missing.artisan))
  end

  Put(part.way, one and one.to > one.from and (way[1] and table.concat(way, "\n") or UI.GREEN .. BN.Tongue("You can pay all of it right now.") .. "|r") or nil)

  local low = y - 6

  for _, button in ipairs({ part.pick, part.table }) do
    button:ClearAllPoints()
  end

  part.pick:SetPoint("TOPLEFT", 18, low)
  part.table:SetPoint("TOPLEFT", 214, low)
  part.pick:Usable(one and not one.why and one.to > one.from)
  window:SetHeight(-low + 26 + 16)
end

-- opens it. id: the step that it's about, otherwise the last one, or Endless Harvest. number: how many ranks.
function BN.ShowCalc(id, number)
  if not window then
    Build()
  end

  Tree.Wake()

  if id and id ~= chosen then
    local one = Tree.Estimate(id, 1)

    -- a step with a few ranks: all that are left of it
    chosen, count = id, one and one.top - one.from <= FIRST and max(1, one.top - one.from) or FIRST
  end

  chosen = chosen or Summit.HARVEST
  window:Show()
  window:Raise()
  Set(number or count)
end

-- somebody has clicked a step in the tree: when it's open it's about that one now
function BN.CalcFor(id)
  if window and window:IsShown() then
    BN.ShowCalc(id)
  end
end

function BN.CalcOpen()
  return window ~= nil and window:IsShown() and true or false
end

-- for the walkthrough and the checks
function BN.CalcParts()
  return window, part
end

BN.View(Refresh)
