-- What protects Echoes and orbs, for every way that spends or destroys some. (Moophisto's yes, January 1, 2027, after a panel of other AIs had looked at all of it.)
-- One rule says which Echoes are safe: caught by the lasso in a good enough quality, marked with Keep, or locked for the next life. Nothing that goes by itself ever touches those. Whoever picks one by hand
-- can still give it away, but the question names it first. One number says how many orbs stay. And before orbs roll there's a list of what goes, and afterwards a line about what has gone.

local _, BN = ...

local UI, Echoes, Swap = BN.UI, BN.Echoes, BN.Swap
local concat, sort = table.concat, table.sort
local max, min = math.max, math.min

local RARE = 2                          -- from this quality on each one has its name in the question, and it's always asked
local LOTS = 20                         -- a run that may take all of more orbs than this has no limit
local WAIT = 600                        -- seconds that a swap by hand may take until its cards are picked
local CALM = 1.5                        -- seconds without cards, and it's over

local Guard = {}

BN.Guard = Guard
Guard.RARE = RARE

function Guard.Kept(group)
  return BN.Under(BN.me, "kept")[group] or false
end

-- why this one is safe, or nil. id: the number of its spell, for the lock.
function Guard.Why(group, quality, id)
  if not group then
    return nil
  elseif BN.Lasso.Holds(group, quality) then
    return "on your lasso"
  elseif Guard.Kept(group) then
    return "you keep it"
  elseif id then
    local have = Echoes.Mine()[group]

    return have and have.ids[id] and Echoes.Free(have, id) < 1 and "locked for your next life" or nil
  end
end

-- so many stacks would go if they weren't safe: those that the build doesn't want
function Guard.Spared(build)
  local count = 0

  for group, have in pairs(Echoes.Mine()) do
    if not (build and BN.HasEcho(build, group)) then
      for id, stacks in pairs(have.ids) do
        local safe = BN.Lasso.Holds(group, Echoes.Quality(id)) or Guard.Kept(group)

        count = count + (safe and stacks or stacks - max(0, Echoes.Free(have, id)))
      end
    end
  end

  return count
end

-- orbs

-- "412 orbs, 50 stay"
function Guard.Words()
  local stay, orbs = BN.opt.orbkeep or 0, Echoes.Orbs()

  -- each part in its own language, because the whole line is in no list
  return "|TInterface\\Icons\\inv_112_arcane_orb:13|t " .. BN.Tongue(BN.Plural(orbs, "orb")) .. UI.GREY .. ", " .. (stay < 1 and BN.Tongue("none held back") or orbs <= stay and BN.Tongue("all of them stay") or BN.Speak("%d stay", stay)) .. "|r"
end

local boxes = {}

-- The box for it. It's the same number wherever it stands. x, y: of the words, wide: how much room they have.
function Guard.Stay(parent, x, y, wide)
  local words = UI.Line(parent, "GameFontHighlightSmall", x, y, wide, "RIGHT")
  local box = UI.Input(parent, x + wide + 6, y + 4, 44, 4, "0", function(text)
    BN.opt.orbkeep = tonumber(string.match(text, "%d+")) or 0
  end)

  words:SetText("Keep at least")
  UI.Tip(box, "Keep at least", "So many orbs are never spent, whatever takes some: the hunt, the lasso, a swap, an upgrade, or My Echoes. It's one number for all of them.")
  boxes[#boxes + 1] = box

  return box, words
end

BN.View(function()
  for _, box in ipairs(boxes) do
    if box:IsVisible() and not box:HasFocus() then
      box:Write((BN.opt.orbkeep or 0) > 0 and tostring(BN.opt.orbkeep) or "")
    end
  end
end)

-- lists of stacks: { { id, name, quality, hand = you've picked it yourself }, ... }

-- the same Echo only once: { { id, group, name, quality, count, hand, why }, ... }, the best first
function Guard.Sum(list)
  local rows, at = {}, {}

  for _, one in ipairs(list) do
    local row = at[one.id]

    if not row then
      local group = Echoes.Group(one.id)
      local quality = one.quality or Echoes.Quality(one.id)

      row = { id = one.id, group = group, name = one.name or GetSpellInfo(one.id) or "?", quality = quality, count = 0, hand = one.hand or false, why = Guard.Why(group, quality) }
      at[one.id], rows[#rows + 1] = row, row
    end

    row.count = row.count + 1
  end

  sort(rows, function(a, b)
    if a.quality ~= b.quality then
      return a.quality > b.quality
    end

    return a.name < b.name
  end)

  return rows
end

-- Rare ones and better ones by name: "Frostbolt x2, Swift Step", or "" when there are none
local function Precious(rows)
  local names = {}

  for _, row in ipairs(rows) do
    if row.quality >= RARE then
      names[#names + 1] = Echoes.Color(row.name, row.quality) .. (row.count > 1 and " x" .. row.count or "")
    end
  end

  return concat(names, ", ")
end

-- "3 Rare, 8 Uncommon"
local function Counts(rows, most)
  local of, words = {}, {}

  for _, row in ipairs(rows) do
    of[row.quality] = (of[row.quality] or 0) + row.count
  end

  for quality = most or 9, 0, -1 do
    if of[quality] then
      words[#words + 1] = Echoes.Color(of[quality] .. " " .. BN.Tongue(BN.QUALITY[quality] or "?"), quality)
    end
  end

  return concat(words, ", ")
end

-- what has gone, in one piece: the good ones by name, the others counted
function Guard.Gone(list)
  local rows = Guard.Sum(list)
  local names, rest = Precious(rows), Counts(rows, RARE - 1)

  return names .. (names ~= "" and rest ~= "" and ", " or "") .. rest
end

-- Before

-- May this one begin without a question, for whoever never wants to be asked again? Not when something good or something safe goes, and not when nothing ends it but the last orb. (Moophisto, January 1, 2027)
function Guard.Risky(list, open)
  if open then
    return true
  end

  for _, row in ipairs(Guard.Sum(list)) do
    if row.quality >= RARE or row.why then
      return true
    end
  end

  return false
end

-- may a run with this limit take all the orbs that there are?
function Guard.Endless(most)
  return most >= Swap.Left() and Swap.Left() > LOTS
end

-- what the question says about what goes. some: not all of them have to.
function Guard.Before(list, some)
  local rows = Guard.Sum(list)

  if not rows[1] then
    return ""
  end

  local names, safe, all = Precious(rows), {}, Counts(rows)

  for _, row in ipairs(rows) do
    if row.why then
      safe[#safe + 1] = Echoes.Color(row.name, row.quality) .. " (" .. BN.Tongue(row.why) .. ")"
    end
  end

  -- a single one that you've picked is in the question already
  local lone = not rows[2] and rows[1].hand and rows[1].count == 1
  local words = lone and "" or some and BN.Speak("At most these go: %s.", all) or BN.Speak("These go: %s.", all)

  words = words .. (names ~= "" and not lone and "\n" .. UI.EMBER .. BN.Speak("Rare or better among them: %s.", names .. UI.EMBER) .. "|r" or "")

  return words .. (safe[1] and (words ~= "" and "\n" or "") .. UI.RED .. BN.Speak("You protect this, and it would go anyway: %s.", concat(safe, ", ") .. UI.RED) .. "|r" or "")
end

-- Asks, and every question about orbs comes through here. ask, yes, run, no, other: see UI.Ask. text: a function, because "Keep" in the list changes what it says. list: a function, what goes.
-- open: nothing but the last orb ends it. some: not all of the list has to go. hand: you've picked them all yourself, so there's no "Keep" next to them.
function Guard.Ask(ask, text, list, yes, run, no, danger, other, open, some, hand)
  ask.must = function()
    return Guard.Risky(list(), type(open) == "function" and open() or open)
  end

  ask.goes = not hand and function() return Guard.Sum(list()) end or nil

  UI.Ask(ask, function()
    local before = Guard.Before(list(), some)

    return text() .. (before ~= "" and "\n\n" .. before or "")
  end, yes, run, no, danger, other)
end

-- A banish by hand: an Echo that you want is gone for the whole life then. index: of the card on the table.
function Guard.Banish(index)
  local cards, build = Echoes.Choice(), BN.Build()
  local card = cards and cards[index or 1]
  local group = card and Echoes.Group(card.spellId)
  local why = group and (BN.Lasso.At(group) and "on your lasso" or Guard.Kept(group) and "you keep it" or build and BN.HasEcho(build, group) and "in your build")

  if not why then
    return Echoes.ByHand("banish", index)
  end

  UI.Ask({ false, "Banish it?" }, UI.RED .. BN.Speak("%s is one that you want: %s.", GetSpellInfo(card.spellId) or "?", BN.Tongue(why)) .. "|r\n\n" .. BN.Tongue("After a banish it doesn't come any more in this life, in none of its qualities."), "Yes, banish it", function()
    local now = Echoes.Choice()

    if now and now[index] and now[index].spellId == card.spellId then
      Echoes.ByHand("banish", index)
    else
      BN.Say("That card isn't on the table any more.")
    end
  end, "No, leave it", true)

  return true
end

-- Afterwards

local watch                             -- { at, orbs, had = the number of a spell -> stacks, calm }

local function Having()
  local all = {}

  for _, have in pairs(Echoes.Mine()) do
    for id, count in pairs(have.ids) do
      all[id] = count
    end
  end

  return all
end

-- A swap by hand on My Echoes: you pick the new ones yourself. So it looks at what you have before it and after it.
function Guard.Watch()
  watch = watch or { at = GetTime(), orbs = Echoes.Orbs(), had = Having(), calm = GetTime() }
end

local function More(a, b)
  local list = {}

  for id, count in pairs(a) do
    for _ = 1, count - (b[id] or 0) do
      list[#list + 1] = { id = id }
    end
  end

  return list
end

local function Look()
  if not watch then
    return
  elseif Swap.On() or GetTime() - watch.at > WAIT then
    watch = nil
    return
  elseif Echoes.Orbs() >= watch.orbs or Echoes.Choice() or Echoes.OrbOffer() or BN.Part("Perks", "pendingSelectSpellId") then
    watch.calm = GetTime()
    return
  elseif GetTime() - watch.calm < CALM then
    return
  end

  local now = Having()
  local got, gone = More(now, watch.had), More(watch.had, now)
  local orbs = watch.orbs - Echoes.Orbs()

  watch = nil
  BN.Say(BN.Speak("%s spent. New: %s. Gone: %s.", BN.Tongue(BN.Plural(orbs, "orb")), got[1] and Guard.Gone(got) or BN.Tongue("nothing"), gone[1] and Guard.Gone(gone) or BN.Tongue("nothing")))
end

BN.Start(function()
  BN.Every(0.5, Look)
end)
