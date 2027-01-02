-- The table of all prestiges, as the other side of the page for the prestige: what each one takes and gives, what you have, and what's still missing until then. See Mint.lua for the rules. The two
-- numbers at the top can be changed, so that one can see what would be.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Mint = BN.UI, BN.Mint
local format, gsub = string.format, string.gsub

local ROWS, HIGH = 11, 21
local ORANGE = UI.EMBER

-- its columns: { the place of its right end, how wide, the words above it, what they mean }
local COLUMNS = {
  { 66, 58, "Prestige", "From how many to how many." },
  { 150, 80, "Ashes", "So many Soul Ashes have to be banked, by offerings or at the end of your runs. Spent ones count, too. After the prestige all of them are gone, and they don't turn into anything." },
  { 226, 72, "Shards per essence", "So many Soul Shards make one Soul Essence. It's 50 more each time, and 375 from the eighth prestige on." },
  { 312, 82, "Most shards", "More than that a prestige doesn't take. The rest stays in your bank. From the 16th one on there's no limit." },
  { 398, 82, "Most essence", "What it gives when you have that many shards." },
  { 566, 164, "Still missing", "From where you are until this prestige is done: ashes, and shards when each of them gives the most that it can. Without a limit it's the shards for one essence." },
  { 640, 70, "Reward", "The rank that Ebonhold gives for it. The tooltip of its line says what comes with it." },
}

local view

-- "1,234,567", "1.234.567" or "1234567"
local function Read(text)
  return tonumber((gsub(text or "", "[^%d]", "")))
end

-- 24,190,864 is "24.2M" and 311,125 stays the way it is
local function Big(number)
  if number < 1000000 then
    return BN.Number(number)
  end

  local text = gsub(format("%.1fM", number / 1000000), "%.0M", "M")

  return BN.opt.lang ~= "en" and (gsub(text, "%.", ",")) or text
end

local function Typed(name, text)
  if not view or view.writing then
    return
  end

  Mint.Try(name, Read(text))
  BN.Changed()
end

-- the words of a line's tooltip, with the whole calculation
local function Explain(row)
  local list = {}
  local ashes, shards, least = Mint.Until(row.to)
  local steps = row.to - Mint.Done()

  list[1] = BN.Speak("It takes %s Soul Ashes that you've banked, spent or not, and all of them are gone after it.", BN.Number(row.gate))

  if row.limit then
    list[2] = BN.Speak("%s shards make one Soul Essence. It takes %s at most, for %s Soul Essence, and the rest stays in your bank.", BN.Number(row.rate), BN.Number(row.limit), BN.Number(row.most))
  else
    list[2] = BN.Speak("%s shards make one Soul Essence, and all that you have are turned into it. What doesn't make a whole one is lost.", BN.Number(row.rate))
  end

  if row.done then
    list[3] = "\n" .. UI.GREEN .. BN.Tongue("Done.") .. "|r"
  else
    list[3] = "\n" .. UI.GOLD .. (steps == 1 and BN.Tongue("It's your next one:") or BN.Speak("%d prestiges from where you are:", steps)) .. "|r"
    list[4] = ashes > 0 and BN.Speak("%s ashes are missing.", BN.Number(ashes)) or UI.GREEN .. BN.Tongue("You have the ashes for it.") .. "|r"
    list[5] = least > 0 and BN.Speak("%s shards are missing for one essence each time.", BN.Number(least)) or UI.GREEN .. BN.Tongue("You have the shards for one essence each time.") .. "|r"

    if row.limit then
      list[6] = shards > 0 and BN.Speak("%s shards are missing for the most each time.", BN.Number(shards)) or UI.GREEN .. BN.Tongue("You have the shards for the most each time.") .. "|r"
    end
  end

  if row.limit then
    list[#list + 1] = "\n" .. BN.Speak("All of them up to here: %s Soul Essence at most.", BN.Number(row.sum))
  end

  local rank, milestone = Mint.Rank(row.to)

  if rank then
    list[#list + 1] = "\n" .. UI.GOLD .. BN.Speak("Rank %d: %s", rank, BN.Prestige.Rewards(milestone)) .. "|r"
  end

  return table.concat(list, "\n")
end

local function Paint(row, item)
  local color = item.done and UI.GREY or item.now and UI.GOLD or UI.WHITE
  local cells = row.cells

  cells[1]:SetText(color .. format("%d - %d", item.to - 1, item.to) .. "|r")
  cells[2]:SetText(color .. BN.Number(item.gate) .. "|r")
  cells[3]:SetText(color .. BN.Number(item.rate) .. "|r")
  cells[4]:SetText(color .. (item.limit and BN.Number(item.limit) or BN.Tongue("no limit")) .. "|r")
  cells[5]:SetText(color .. (item.most and BN.Number(item.most) or BN.Tongue("no limit")) .. "|r")

  if item.done then
    cells[6]:SetText(UI.GREEN .. BN.Tongue("done") .. "|r")
  else
    local ashes, shards = Mint.Until(item.to)
    local words = ashes > 0 and shards > 0 and BN.Speak("%s ashes, %s shards", Big(ashes), Big(shards)) or ashes > 0 and BN.Speak("%s ashes", Big(ashes)) or shards > 0 and
      BN.Speak("%s shards", Big(shards)) or nil

    cells[6]:SetText(words and (item.now and ORANGE or color) .. words .. "|r" or UI.GREEN .. BN.Tongue("you have it all") .. "|r")
  end

  cells[7]:SetText(item.rank and (item.done and UI.GREY or item.now and UI.GOLD or UI.WHITE) .. BN.Speak("Rank %d", item.rank) .. "|r" or "")
end

-- the two lines at the top: the next prestige with these numbers
local function Sums()
  local now = Mint.Next()
  local _, shards = Mint.Have()
  local one = now.ashes > 0 and BN.Speak("%s of %s ashes are missing.", UI.EMBER .. BN.Number(now.ashes) .. "|r", BN.Number(now.gate)) or UI.GREEN .. BN.Speak("You have the %s ashes for it.",
    BN.Number(now.gate)) .. "|r"
  local two

  if now.shards > 0 then
    two = BN.Speak("%s shards are missing for the first Soul Essence, it costs %s.", UI.EMBER .. BN.Number(now.shards) .. "|r", BN.Number(now.rate))
  else
    two = BN.Speak("%s shards make %s Soul Essence, at %s for one.", BN.Number(shards), UI.GREEN .. BN.Number(now.essence) .. "|r", BN.Number(now.rate))

    if now.room and now.room > 0 then
      two = two .. " " .. BN.Speak("%s more make %s, and that's the most.", BN.Number(now.room), BN.Number(now.most))
    elseif now.room then
      two = two .. " " .. BN.Speak("That's the most, %s stay in your bank.", BN.Number(now.stay))
    elseif now.more then
      two = two .. " " .. BN.Speak("%s more make another one.", BN.Number(now.more))
    end
  end

  return BN.Speak("Your next prestige, %d to %d:", now.done, now.done + 1) .. " " .. one, two
end

Mint.Words = Sums

function Mint.View(parent)
  view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT")
  view:SetWidth(BN.WIDE)
  view:SetHeight(388)

  local head = UI.Box(view, 0, 0, BN.WIDE, 82, 0.85, 0.55)

  view.head = head
  UI.Line(head, "GameFontHighlightSmall", 12, -14, 104):SetText("Ashes in your tree")
  head.ashes = UI.Input(head, 118, -9, 96, 13, "", function(text) Typed("ashes", text) end)
  UI.Line(head, "GameFontHighlightSmall", 228, -14, 78):SetText("Your shards")
  head.shards = UI.Input(head, 306, -9, 84, 13, "", function(text) Typed("shards", text) end)
  head.mine = UI.Button(head, "My own numbers", 402, -9, 122, function()
    Mint.Mine()
    head.ashes:ClearFocus()
    head.shards:ClearFocus()
    BN.Changed()
  end, "plain", 20)
  UI.Tip(head.mine, "My own numbers", "What Ebonhold says that you have right now.")
  UI.Tip(head.ashes, "Ashes in your tree", "This is what you have. Type in something else to see what would be.")
  UI.Tip(head.shards, "Your shards", "This is what you have. Type in something else to see what would be.")
  view.back = UI.Button(head, "Go back", BN.WIDE - 90, -9, 80, function() BN.Prestige.Turn(false) end, "plain", 20)
  head.one = UI.Line(head, "GameFontHighlight", 12, -38, BN.WIDE - 24)
  head.two = UI.Line(head, "GameFontHighlight", 12, -58, BN.WIDE - 24)

  for index, one in ipairs(COLUMNS) do
    local title = CreateFrame("Frame", nil, view)

    title:SetPoint("TOPLEFT", one[1] - one[2], -86)
    title:SetWidth(one[2])
    title:SetHeight(18)
    title.words = UI.Line(title, "GameFontNormalSmall", 0, -4, one[2], index == 1 and "LEFT" or "RIGHT")
    MooSkin.Ink(title.words, "soft")
    title.words:SetText(one[3])
    title:EnableMouse(true)
    UI.Tip(title, one[3], one[4])
  end

  local box = UI.Box(view, 0, -104, BN.WIDE, ROWS * HIGH + 2)

  view.list = UI.List(box, 1, -1, BN.WIDE - 2, ROWS, HIGH, function(row)
    row.cells = {}

    for index, one in ipairs(COLUMNS) do
      row.cells[index] = UI.Line(row, "GameFontHighlightSmall", one[1] - one[2] - 1, -5, one[2], index == 1 and "LEFT" or "RIGHT")
    end
  end, Paint)
  view.note = UI.Label(view, "GameFontHighlightSmall", 4, -110 - ROWS * HIGH, BN.WIDE - 8)
  MooSkin.Ink(view.note, "soft")
  view.fresh = true

  return view
end

function Mint.Refresh()
  if not view or not view:IsVisible() then
    return
  end

  local ashes, shards, own = Mint.Have()
  local head = view.head

  -- the boxes say what it's calculated with, but nobody writes into the one that you're in
  view.writing = true

  if not head.ashes:HasFocus() then
    head.ashes:Write(BN.Number(ashes))
  end

  if not head.shards:HasFocus() then
    head.shards:Write(BN.Number(shards))
  end

  view.writing = nil
  UI.Show(head.mine, not own)

  local one, two = Sums()

  head.one:SetText(one)
  head.two:SetText(two)

  local rows = Mint.Table()

  for _, row in ipairs(rows) do
    row.tipTitle, row.tip = BN.Speak("Prestige %d to %d", row.to - 1, row.to), Explain(row)
    view.list.selected = row.now and row or view.list.selected
  end

  -- it opens where you are
  if view.fresh then
    view.fresh = nil
    view.list:To(Mint.Done() - 2)
  end

  view.list:Set(rows, "")
  view.note:SetText(not Mint.Known() and "Ebonhold hasn't told me your numbers yet." or not Mint.Same() and
    "Ebonhold has changed what an essence costs. The next prestige is right, but the ones after it may be different." or
    "Ashes don't turn into shards: a prestige takes both, and you get them from dungeons, raids, portals and contracts. Shards turn into essence. Move the mouse over a line for its whole calculation.")
end

-- where you are, the next time that it opens
function Mint.Fresh()
  if view then
    view.fresh = true
  end
end
