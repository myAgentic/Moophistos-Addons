-- Talents: the three trees of your class, what a build wants in them, and putting your points there. Nothing here is for good: Ebonhold's own
-- talent window takes every point back.

local _, BN = ...

local max, min = math.max, math.min
local format, gmatch, gsub, match = string.format, string.gmatch, string.gsub, string.match

local TREES, LONG = 3, 40               -- trees, and talents in one of them at most
local ROW = 5                           -- points above it that each further row of a tree needs
local MOST, EXTENDED = 71, 115          -- points at level 80, and with everything that Ebonhold adds
local PATIENCE = 6                      -- seconds for the server to answer
local CALM = 8                          -- seconds after the login before anything is learned by itself
local NOTICE = 4                        -- seconds for a No, because a talent costs gold to take back

local Talents = {}

BN.Talents = Talents

local trees                             -- the trees of your class, read once
local known                             -- the points that you have, read once a second at most
local state                             -- how it stands with the build that was asked for last
local sent                              -- what the server was asked for: { at, spent, ranks, words }
local refused                           -- so many points were left to you, by a "No" or by the server
local wish                              -- a build whose points are moved as soon as the fight is over
local trouble                           -- { build, line }: the server didn't move them, and that's said once
local last                              -- how the last move went, for a report
local loggedAt = 0

local function Group()
  return GetActiveTalentGroup(false, false) or 1
end

-- the places in the tree of what a talent needs. The game tells row and column of each, and two more values.
local function Needs(tree, ...)
  local list = {}

  for index = 1, select("#", ...), 4 do
    local row, column = select(index, ...)

    for place, other in ipairs(tree) do
      if other.row == row and other.column == column then
        list[#list + 1] = place
      end
    end
  end

  return list
end

-- Builds have their points in the order of the website's calculator. For some classes the game has a few talents more than that, and those come behind the others, so that a build means the
-- same for everybody.
local function Arrange(tree, tab)
  local text = BN.TALENT_TREES and BN.TALENT_TREES[BN.class] and BN.TALENT_TREES[BN.class][tab]
  local at, list = {}, { name = tree.name }

  for _, talent in ipairs(tree) do
    at[talent.row .. "." .. talent.column] = talent
  end

  for row, column in gmatch(match(text or "", "/(.*)$") or "", "(%w)(%d)%d%w+") do
    local key = tonumber(row, 36) .. "." .. column

    -- one that the game doesn't have: then nobody knows how the two belong together
    if not at[key] then
      return tree
    end

    list[#list + 1], at[key] = at[key], nil
  end

  for _, talent in ipairs(tree) do
    if at[talent.row .. "." .. talent.column] then
      list[#list + 1] = talent
    end
  end

  return list
end

-- { { name, { tab, index, name, icon, row, column, most, needs }, ... }, ... }, each tree row by row. The game only knows the ones of your class.
function Talents.Trees()
  if trees then
    return trees
  end

  local list, all = {}, 0

  for tab = 1, min(TREES, GetNumTalentTabs(false, false) or 0) do
    local tree = { name = GetTalentTabInfo(tab, false, false, Group()) or "" }

    for index = 1, GetNumTalents(tab, false, false) or 0 do
      local name, icon, row, column, _, most = GetTalentInfo(tab, index, false, false, Group())

      if name and #tree < LONG then
        tree[#tree + 1] = { tab = tab, index = index, name = name, icon = icon, row = row, column = column, most = most }
      end
    end

    table.sort(tree, function(a, b)
      if a.row ~= b.row then
        return a.row < b.row
      end

      return a.column < b.column
    end)

    tree = Arrange(tree, tab)

    for _, talent in ipairs(tree) do
      talent.needs = Needs(tree, GetTalentPrereqs(tab, talent.index, false, false, Group()))
    end

    list[tab], all = tree, all + #tree
  end

  if all > 0 then
    trees = list
  end

  return list
end

-- The same for any class. Those of another one come from Ebonhold's talent calculator, see Data/Trees.lua: { name, { tab, name, icon, row, column, most, spell }, ... }
local others = {}

function Talents.TreesOf(class)
  if not class or class == BN.class then
    return Talents.Trees()
  elseif not others[class] then
    others[class] = {}

    for tab, text in ipairs(BN.TALENT_TREES and BN.TALENT_TREES[class] or {}) do
      local name, list = match(text, "^([^/]*)/(.*)$")
      local tree = { name = (gsub(name, "_", " ")) }

      for row, column, most, spell in gmatch(list, "(%w)(%d)(%d)(%w+)") do
        local id = tonumber(spell, 36)
        local called, _, icon = GetSpellInfo(id)

        tree[#tree + 1] = { tab = tab, name = called or "?", icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark", row = tonumber(row, 36), column = tonumber(column), most =
          tonumber(most), spell = id, needs = {} }
      end

      others[class][tab] = tree
    end
  end

  return others[class]
end

-- What a tree of the game looks like: row, column and points of each talent, row by row. website: the same for the one of the calculator. nil when there's none.
function Talents.Shape(class, tab, website)
  local list = {}

  if website then
    for row, column, most in gmatch(match(BN.TALENT_TREES and BN.TALENT_TREES[class] and BN.TALENT_TREES[class][tab] or "", "/(.*)$") or "", "(%w)(%d)(%d)%w+") do
      list[#list + 1] = row .. column .. most
    end
  else
    for _, talent in ipairs(Talents.TreesOf(class)[tab] or {}) do
      list[#list + 1] = ("123456789abcdefgh"):sub(talent.row, talent.row) .. talent.column .. talent.most
    end

    table.sort(list)
  end

  return list[1] and table.concat(list) or nil
end

-- Points as a text: one digit for each talent, row by row, and a line between the trees: "0533030313-23-". Zeros at the end aren't written.

local function Write(ranks)
  local parts = {}

  for tab = 1, TREES do
    parts[tab] = (gsub(table.concat(ranks[tab] or {}), "0+$", ""))
  end

  local text = table.concat(parts, "-")

  return text ~= "--" and text or nil
end

local function Read(text)
  local ranks = {}

  for tree in gmatch((text or "") .. "-", "([^%-]*)%-") do
    local list = {}

    for digit in gmatch(tree, "%d") do
      if #list < LONG then
        list[#list + 1] = min(5, tonumber(digit))
      end
    end

    if #ranks < TREES then
      ranks[#ranks + 1] = list
    end
  end

  return ranks
end

-- such a text from anywhere in order, or nil when there's nothing in it
function Talents.Mend(text)
  return type(text) == "string" and Write(Read(text)) or nil
end

local function Sum(list)
  local sum = 0

  for _, rank in ipairs(list or {}) do
    sum = sum + rank
  end

  return sum
end

-- "0/13/58", and all points together. That works for every class.
function Talents.Short(text)
  local ranks = Read(text)
  local a, b, c = Sum(ranks[1]), Sum(ranks[2]), Sum(ranks[3])

  return format("%d/%d/%d", a, b, c), a + b + c
end

-- "Fire": the tree that most points of a build are in, or nil when nobody knows
function Talents.Main(build)
  local ranks = build.talents and Read(build.talents)
  local best, most = nil, 0

  for tab = 1, ranks and TREES or 0 do
    local sum = Sum(ranks[tab])

    if sum > most then
      best, most = tab, sum
    end
  end

  local text = best and BN.TALENT_TREES and BN.TALENT_TREES[build.class] and BN.TALENT_TREES[build.class][best]

  return text and (gsub(match(text, "^([^/]*)/") or "", "_", " ")) or nil
end

-- with a number for each talent of the trees, and none higher than the game allows
local function Fit(ranks, class)
  local fit = {}

  for tab, tree in ipairs(Talents.TreesOf(class)) do
    fit[tab] = {}

    for place, talent in ipairs(tree) do
      fit[tab][place] = min(talent.most, ranks[tab] and ranks[tab][place] or 0)
    end
  end

  return fit
end

function Talents.Ranks(text, class)
  return Fit(Read(text), class)
end

-- what you've learned: { at, ranks, spent, free }
local function Known()
  if not known or GetTime() - known.at >= 1 then
    local ranks, spent = {}, 0

    for tab, tree in ipairs(Talents.Trees()) do
      ranks[tab] = {}

      for place, talent in ipairs(tree) do
        ranks[tab][place] = (select(5, GetTalentInfo(tab, talent.index, false, false, Group()))) or 0
        spent = spent + ranks[tab][place]
      end
    end

    known = { at = GetTime(), ranks = ranks, spent = spent, free = GetUnspentTalentPoints(false, false, Group()) or 0 }
  end

  return known
end

-- your talents of this moment as such a text, or nil
function Talents.Mine()
  return Write(Known().ranks)
end

-- so many points one has at level 80, or more when you have more already
function Talents.Most()
  return max(MOST, Known().spent + Known().free)
end

-- is everything there that a talent needs? Points in the rows above it, and the talents that lead to it.
local function Reached(tree, ranks, place)
  local talent, above = tree[place], 0

  for other, one in ipairs(tree) do
    above = above + (one.row < talent.row and ranks[other] or 0)
  end

  if above < (talent.row - 1) * ROW then
    return false, format("%s needs %d points in %s above it.", talent.name, (talent.row - 1) * ROW, tree.name)
  end

  for _, other in ipairs(talent.needs) do
    if ranks[other] < tree[other].most then
      return false, format("%s needs %s first.", talent.name, tree[other].name)
    end
  end

  return true
end

local function Valid(ranks)
  for tab, tree in ipairs(Talents.Trees()) do
    for place in ipairs(tree) do
      if ranks[tab][place] > 0 and not Reached(tree, ranks[tab], place) then
        return false
      end
    end
  end

  return true
end

-- One point more (way 1) or less (way -1) in a build of yours. Returns false and why not.
function Talents.Step(build, tab, place, way)
  local want = Fit(Read(build.talents))
  local tree = Talents.Trees()[tab]
  local rank = want[tab][place] + way
  local spent = Sum(want[1]) + Sum(want[2]) + Sum(want[3])

  if rank < 0 or rank > tree[place].most then
    return false
  elseif way > 0 and spent >= EXTENDED then
    return false, format("Nobody gets more than %d points.", EXTENDED)
  end

  want[tab][place] = rank

  if way > 0 then
    local ok, why = Reached(tree, want[tab], place)

    if not ok then
      return false, why
    end
  elseif not Valid(want) then
    return false, "A talent further down needs this point."
  end

  build.talents = Write(want)
  BN.Touch(build)

  return true
end

-- In which order the points go in: the tree with the most of them first, each tree row by row, and a talent after the one that it needs. So
-- every beginning of this list is something that the game allows.
local function Order(want)
  local list, tabs = {}, {}

  for tab in ipairs(want) do
    tabs[tab] = tab
  end

  table.sort(tabs, function(a, b)
    if Sum(want[a]) ~= Sum(want[b]) then
      return Sum(want[a]) > Sum(want[b])
    end

    return a < b
  end)

  for _, tab in ipairs(tabs) do
    local tree, ranks, deepest = Talents.Trees()[tab], {}, 0

    for place, talent in ipairs(tree) do
      ranks[place], deepest = 0, max(deepest, talent.row)
    end

    for row = 1, deepest do
      local more = true

      -- the same row again, as long as something in it has become possible
      while more do
        more = false

        for place, talent in ipairs(tree) do
          if talent.row == row and ranks[place] == 0 and want[tab][place] > 0 and Reached(tree, ranks, place) then
            ranks[place], more = want[tab][place], true

            for rank = 1, want[tab][place] do
              list[#list + 1] = { tab = tab, place = place, rank = rank }
            end
          end
        end
      end
    end
  end

  return list
end

-- How it stands with the talents of a build, or nil when it has none or is for another class:
-- total = its points, done = the ones that you have already, free = points that you haven't spent, next = what they go into right now,
-- elsewhere = points that you have in talents that it doesn't want, ranks = yours, want = the build's
function Talents.State(build)
  if not build or not build.talents or build.class ~= BN.class or not Talents.Trees()[1] then
    return nil
  end

  local now = Known()

  if not state or state.build ~= build or state.text ~= build.talents or state.now ~= now then
    local want = Fit(Read(build.talents))
    local one = { build = build, text = build.talents, now = now, want = want, ranks = now.ranks, order = Order(want), free = now.free, next = {}, done = 0 }

    one.total = #one.order

    for _, step in ipairs(one.order) do
      if now.ranks[step.tab][step.place] >= step.rank then
        one.done = one.done + 1
      elseif #one.next < now.free then
        one.next[#one.next + 1] = step
      end
    end

    one.elsewhere = max(0, now.spent - one.done)
    state = one
  end

  return state
end

-- "Improved Frostbolt 3, Ice Shards 2". most: so many names at most, the others are counted.
local function Words(steps, most)
  local names, counts = {}, {}

  for _, step in ipairs(steps) do
    local name = Talents.Trees()[step.tab][step.place].name

    if not counts[name] then
      names[#names + 1] = name
    end

    counts[name] = (counts[name] or 0) + 1
  end

  for index, name in ipairs(names) do
    names[index] = name .. (counts[name] > 1 and " " .. counts[name] or "")
  end

  most = most or 2

  return #names <= most + 1 and table.concat(names, ", ") or format("%s and %d more", table.concat(names, ", ", 1, most), #names - most)
end

-- Learning. The free points go in all together, like with the talent window's own button.
function Talents.Learn(build)
  local now = not sent and Talents.State(build)

  if not now or not now.next[1] then
    return
  end

  ResetGroupPreviewTalentPoints(false, Group())

  for _, step in ipairs(now.next) do
    AddPreviewTalentPoints(step.tab, Talents.Trees()[step.tab][step.place].index, 1, false, Group())
  end

  sent = { at = GetTime(), spent = now.now.spent + #now.next, all = now.now.spent + now.free, words = Words(now.next) }

  if (GetGroupPreviewTalentPointsSpent(false, Group()) or 0) > 0 then
    LearnPreviewTalents(false)
  end

  BN.Changed()
end

-- Points that are in other talents go to where the build wants them. The game itself can't do that, but Ebonhold's server can: it takes a whole
-- plan, and sets it in one go or not at all. That's what "Apply Changes" in its talent window does.
-- Whatever comes of it: for the same build nobody asks a second time by itself. The button on the page By the Tomes stays.
local function Move(build)
  local now = not sent and Talents.State(build)
  local send, number = BN.Part("sendToServer"), BN.Part("CS", "REQUEST_APPLY_TALENT_PLAN")

  if not now then
    return
  end

  BN.me.steps.move, wish, trouble = build.id, nil, nil

  if UnitAffectingCombat("player") then
    wish = build
    BN.Say("Talents can't be changed during a fight. I do it as soon as it's over.")
    BN.Changed()
    return
  end

  -- what's right already stays where it is, when that's possible
  local plan, left, changes = {}, now.now.spent + now.free, {}

  for _, keep in ipairs({ true, false }) do
    plan, left = {}, now.now.spent + now.free

    for tab, list in ipairs(now.want) do
      plan[tab] = {}

      for place, rank in ipairs(list) do
        plan[tab][place] = keep and min(rank, now.ranks[tab][place]) or 0
        left = left - plan[tab][place]
      end
    end

    for _, step in ipairs(now.order) do
      if left > 0 and plan[step.tab][step.place] < step.rank then
        plan[step.tab][step.place], left = step.rank, left - 1
      end
    end

    if Valid(plan) then
      break
    end
  end

  local whole = true

  for tab, tree in ipairs(Talents.Trees()) do
    for place, talent in ipairs(tree) do
      if plan[tab][place] ~= now.ranks[tab][place] then
        local id = match(GetTalentLink(tab, talent.index, false, false, Group()) or "", "talent:(%d+)")

        -- the server checks the whole plan, so half of one would only be refused
        whole = whole and id ~= nil
        changes[#changes + 1] = (id or "0") .. ":" .. plan[tab][place]
      end
    end
  end

  if type(send) ~= "function" or not number or not changes[1] or not whole then
    last = { at = time(), text = format("%d changes, not sent, all known: %s", #changes, tostring(whole)) }
    trouble = { build = build, line = "I can't move points that are spent already." }
    BN.Say("I can't move points here. Take them back in the talent window, then I put them where %s wants them.", build.name)
    BN.Changed()
    return
  end

  sent = { at = GetTime(), ranks = plan, all = now.now.spent + now.free, words = Talents.Short(Write(plan)), build = build, changes = #changes }
  BN.Call(send, number, table.concat(changes, ","))
  BN.Changed()
end

-- What the server says about it: "OK", or "FAIL,why,number of the talent". What we've sent comes back, too, and that's nothing of the kind.
local WHY = { required = "another talent needs %s", tier = "a talent deeper in the tree needs %s", combat = "you're in a fight", points = "that takes more talent points than you have",
  learn = "it took the points back, but %s didn't go in, so they're free now", invalid = "%s doesn't fit" }

BN.Hear("1301", function(text)
  local why, id = match(text or "", "^FAIL,(%a+),?(%d*)")

  if not sent or not sent.ranks then
    return
  elseif why then
    local name = "a talent"

    for tab, tree in ipairs(Talents.Trees()) do
      for _, talent in ipairs(tree) do
        if id ~= "" and match(GetTalentLink(tab, talent.index, false, false, Group()) or "", "talent:(%d+)") == id then
          name = talent.name
        end
      end
    end

    sent.why = format(BN.Tongue(WHY[why] or WHY.invalid), BN.Tongue(name))
    sent.code = why .. " " .. id
  elseif match(text or "", "^OK") then
    sent.ok, known = GetTime(), nil
  end

  BN.Changed()
end)

-- how many points a move is about
local function Moves(now)
  return min(now.elsewhere, now.total - now.done - #now.next)
end

function Talents.AskMove(build)
  local now = Talents.State(build)

  if now and Moves(now) > 0 then
    BN.UI.Ask({ "movetalents", format("Move %s?", BN.Plural(Moves(now), "talent point")) }, format("You have them in other talents, and %s wants them elsewhere. It's the same as changing "
      .. "them by hand in the talent window.", build.name), "Move them", function() Move(build) end, "Not now")
  end
end

-- What the button on the page does: { words, run, tip }, or nil when there's nothing to do
function Talents.Button(build)
  local now = Talents.State(build)

  if not now then
    return nil
  elseif sent then
    return { "Learning..." }
  elseif now.next[1] then
    return { format("Learn %s", BN.Plural(#now.next, "point")), function() Talents.Learn(build) end, Words(now.next) }
  elseif Moves(now) > 0 then
    return { format("Move %s", BN.Plural(Moves(now), "point")), function() Talents.AskMove(build) end, "They're in talents that this build doesn't want." }
  end
end

-- what the pointer says while there are points for the build that you follow
function Talents.Show()
  local build = BN.Build()

  -- once, with the way that's left
  if trouble and trouble.build == build then
    return { title = "Your talents stayed as they are", line = trouble.line, sign = "Head", button = { "Talent window", function()
      trouble = nil
      BN.Call(_G.ToggleTalentFrame)
      BN.Changed()
    end, "Take them all back in there with Reset Talents. Then I put them where this build wants them, with one click." }, other = { "OK", function()
      trouble = nil
      BN.Changed()
    end, "I don't ask again for this build. The button on the page By the Tomes tries it once more." } }
  end

  local now = build and not sent and not BN.MyOwn.On() and BN.me.steps.talents ~= build.id and Talents.State(build)

  if not now then
    return nil
  end

  local later = { "Not now", function()
    BN.me.steps.talents = build.id
    BN.Changed()
  end, "The page By the Tomes has the same button whenever you want it." }

  if now.next[1] and not BN.opt.talents then
    return { title = format("%s to spend", BN.Plural(#now.next, "talent point")), line = Words(now.next), sign = "Head", button = { #now.next > 1 and "Learn them" or "Learn it",
      function() Talents.Learn(build) end, format("Puts them where %s wants them.", build.name) }, other = later }
  elseif not now.next[1] and Moves(now) > 0 and BN.me.steps.move ~= build.id then
    return { title = format("%s elsewhere", BN.Plural(Moves(now), "talent point")), line = format("%s wants %s", build.name, (Talents.Short(build.talents))), sign = "Head",
      button = { "Move them", function() Talents.AskMove(build) end, "Takes them back and puts them where this build wants them. It asks first." }, other = later }
  end
end

-- has the server taken it?
local function Check()
  local now, done = Known(), true

  if sent.ranks then
    for tab, list in ipairs(sent.ranks) do
      for place, rank in ipairs(list) do
        done = done and now.ranks[tab][place] == rank
      end
    end
  else
    done = now.spent >= sent.spent
  end

  -- when the server has said yes, the game itself can take a moment longer
  if done or sent.ok and GetTime() - sent.ok > 2 then
    BN.Say(sent.ranks and "Your talents are %s now." or "Learned: %s.", sent.words)
  elseif sent.ranks and (sent.why or not sent.ok and GetTime() - sent.at > PATIENCE) then
    refused = sent.all
    trouble = { build = sent.build, line = sent.why and BN.Speak("Ebonhold says: %s", sent.why) or "Ebonhold hasn't answered. Maybe it doesn't allow that right now." }
    BN.Say("Your talents stayed as they are. %s", BN.Tongue(trouble.line))
  elseif not sent.ranks and GetTime() - sent.at > PATIENCE then
    refused = sent.all
    BN.Say("Ebonhold hasn't taken that. Try it in its talent window.")
  else
    return
  end

  if sent.ranks then
    last = { at = time(), text = format("%d changes, %s", sent.changes, done and "done" or sent.ok and "OK, but the game shows others" or sent.code or "no answer") }
  end

  sent = nil
  BN.Changed()
end

-- for a report: how the last move of talents went
BN.Noted(function()
  return last and format("talents moved %s ago: %s", BN.Long(time() - last.at), last.text) or nil
end)

-- by itself, when you want that
local function Work()
  if sent then
    Check()
    return
  elseif wish and not UnitAffectingCombat("player") then
    local build = wish

    wish = nil

    if BN.Build() == build then
      Move(build)
      return
    end
  end

  local build = BN.opt.talents and not BN.MyOwn.On() and GetTime() - loggedAt > CALM and not BN.HasSoon("talents") and BN.Build()
  local now = build and Talents.State(build)

  if not now or not now.next[1] or refused == now.now.spent + now.free then
    return
  end

  BN.Soon({ key = "talents", text = #now.next > 1 and format("Learning %d talent points", #now.next) or "Learning a talent", why = Words(now.next, 1), seconds = math.max(NOTICE, BN.opt.grace), run = function()
    if BN.Build() == build then
      Talents.Learn(build)
    end
  end, stop = function()
    refused = now.now.spent + now.free
    BN.Say("These points are yours. I look after the next ones again.")
  end })
end

local function Forget()
  known = nil
  BN.Changed()
end

for _, event in ipairs({ "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_LEVEL_UP" }) do
  BN.On(event, Forget)
end

BN.Start(function()
  loggedAt = GetTime()
  BN.Every(0.5, Work)
end)
