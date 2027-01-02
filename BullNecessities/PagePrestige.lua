-- Prestige: how far you are, what it brings and what it costs, and what's worth doing before. It opens in the place of Ebonhold's own page for it, see Instead.lua. All numbers are Ebonhold's, and
-- its addon does the prestige itself, after two questions.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Tree = BN.UI, BN.Tree
local format, max, min = string.format, math.max, math.min

local HALF = 320                        -- how wide the boxes are
local LINES = 4                         -- of the list on what to do before

-- It's a tab of Moo's Stable, and with that module switched off it has a window of its own
local page = { name = "prestige", label = "Prestige", moo = 4, big = { BN.WIDE + 28, 446 } }
local Prestige = {}
local part = {}
local home                              -- the frame with all of it: there's only one, and it goes where it's shown
local turned = false                    -- its other side, the table of all prestiges

BN.Prestige = Prestige

-- What your other characters carry and haven't banked. An addon only sees the character that's logged in, so each of them writes down its own, and when that was. (Moophisto, January 1, 2027: "pop up a warning sign
-- with the amount of unbanked shards/ashes they will lose if they prestige based on unbanked/stored shards/ashes on other characters".)
--
-- Ebonhold's own words: a prestige takes "every Soul Ash on the account, banked or spent, on every character", and only banked shards become Soul Essence. But also: you keep your run. Nothing says for sure what
-- happens to ashes that aren't banked, so the warning doesn't claim to know it.
local KEY = "unbanked"                  -- of the question, for "Never ask this again"
local ROWS = 6                          -- so many characters by name
local WATCH = 5                         -- seconds between two looks at your own

local Unbanked = {}

BN.Unbanked = Unbanked

-- writes down what this character carries, as soon as the server has said it
function Unbanked.Keep()
  local run = BN.Run()
  local ash = tonumber(run.soulPoints)

  if ash then
    BN.me.unbanked = { ash = ash, shard = tonumber(run.soulShards) or 0, at = time() }
  end
end

-- The others of this realm that carry something: a list of { name, ash, shard, at }, the most ashes first, and then all ashes and all shards of them
function Unbanked.Others()
  local list, ashes, shards, realm = {}, 0, 0, GetRealmName()

  for who, one in pairs(BN.db.characters) do
    local name, where = string.match(who, "^(.-)%-(.*)$")

    if one ~= BN.me and where == realm and type(one) == "table" then
      local kept, life = one.unbanked, type(one.life) == "table" and one.life or {}
      -- who hasn't been played since the update still has the numbers in the book of his life, without a date
      local ash = tonumber(type(kept) == "table" and kept.ash or not kept and life.last) or 0
      local shard = tonumber(type(kept) == "table" and kept.shard or not kept and life.lastShard) or 0

      if ash > 0 or shard > 0 then
        list[#list + 1] = { name = name, ash = ash, shard = shard, at = type(kept) == "table" and tonumber(kept.at) or nil }
        ashes, shards = ashes + ash, shards + shard
      end
    end
  end

  table.sort(list, function(a, b)
    if a.ash ~= b.ash then
      return a.ash > b.ash
    elseif a.shard ~= b.shard then
      return a.shard > b.shard
    end

    return a.name < b.name
  end)

  return list, ashes, shards
end

-- has somebody ticked that he doesn't want to hear it any more?
function Unbanked.Silent()
  return UI.Unasked()[KEY] ~= nil
end

local function Amount(ash, shard)
  local one, other = BN.Speak("%s ashes", BN.Short(ash)), BN.Tongue(BN.Plural(shard, "shard"))

  return ash > 0 and shard > 0 and one .. ", " .. other or ash > 0 and one or other
end

function Unbanked.Words()
  local list, ashes, shards = Unbanked.Others()
  local lines = { BN.Tongue("Your other characters carry this, and it isn't banked:"), UI.EMBER .. Amount(ashes, shards) .. "|r", "" }

  for index = 1, min(ROWS, #list) do
    local one = list[index]

    lines[#lines + 1] = UI.GOLD .. one.name .. "|r: " .. Amount(one.ash, one.shard) .. ", " .. (one.at and BN.Speak("seen %s ago", BN.Tongue(BN.Long(max(0, time() - one.at)))) or BN.Tongue("not seen since the update"))
  end

  if #list > ROWS then
    lines[#lines + 1] = BN.Speak("and %d more", #list - ROWS)
  end

  lines[#lines + 1] = ""
  lines[#lines + 1] = BN.Tongue("Ebonhold says that a prestige takes all Soul Ashes of every character. It doesn't say for sure whether that means these, too, so count on losing them. Only banked shards become Soul Essence.")
  lines[#lines + 1] = ""
  lines[#lines + 1] = BN.Tongue("To be safe, log in to them and offer it to a Spirit Healer first. Then the shards count, and the ashes can still buy steps that stay.")

  return table.concat(lines, "\n")
end

-- The warning. go() comes when you go on, and at once when there's nothing to warn about. no() is for the other button.
function Unbanked.Warn(go, no)
  if #Unbanked.Others() == 0 or Unbanked.Silent() then
    return go()
  end

  UI.Ask({ KEY, "Not banked on your other characters", sign = true }, Unbanked.Words(), "Go on anyway", function() go() end, "Not now", true, no)
end

-- the same words without a prestige, out of the list on the page
function Unbanked.Look()
  local silent = Unbanked.Silent()

  UI.Ask({ false, "Not banked on your other characters", sign = true }, Unbanked.Words(), "All right", function() end, silent and "Warn me again" or "Don't warn me", nil, function()
    UI.Unasked()[KEY] = not silent and "yes" or nil
    BN.Changed()
  end)
end

-- Ebonhold's own question for the prestige gets the warning in front of it, too
local function Watch()
  local theirs = _G.EbonholdPrestigeConfirmFrame

  if Unbanked.hooked or type(theirs) ~= "table" or not theirs.HookScript then
    return
  end

  Unbanked.hooked = true
  theirs:HookScript("OnShow", function()
    BN.Safe(Unbanked.Warn, function() end, function() theirs:Hide() end)
  end)
  theirs:HookScript("OnHide", function()
    local question = _G.BullNecessitiesQuestion

    if UI.Asking() and question.key == KEY then
      question:Hide()
    end
  end)
end

BN.Start(function()
  BN.Every(WATCH, function()
    Unbanked.Keep()
    Watch()
  end)
  Watch()
end)

local function Ask(name, ...)
  return BN.Call(BN.Part("PrestigeService", name), ...)
end

local function Data(name, ...)
  return BN.Call(BN.Part("PrestigeData", name), ...)
end

-- "Pureblood Fire Hawk and the title the Prestigious"
local function Rewards(milestone)
  local list = {}

  for _, one in ipairs(milestone and Data("GetRewardItems", milestone) or {}) do
    local name = type(one) == "table" and (one.name and one.name ~= "" and one.name or one.itemID and GetItemInfo(one.itemID)) or nil

    list[#list + 1] = name and (one.type == "mount" and BN.Speak("%s, a mount", name) or one.type == "weapon" and BN.Speak("the looks of %s", name) or one.type == "transmogSet" and BN.Speak("the looks %s", name) or name) or
      nil
  end

  if milestone and type(milestone.title) == "table" and milestone.title.name then
    list[#list + 1] = BN.Speak("the title %s", milestone.title.name)
  end

  if milestone and type(milestone.unlock) == "string" then
    list[#list + 1] = milestone.unlock
  end

  return table.concat(list, ", ")
end

Prestige.Rewards = Rewards

-- does the saved tree that you follow have everything that's in your skill tree?
local function Saved()
  local path, applied = Tree.Path(), Tree.Applied()

  if not path or not applied then
    return false
  end

  local reach = {}

  for _, step in ipairs(path.steps) do
    reach[step[1]] = max(reach[step[1]] or 0, step[2])
  end

  for _, node in ipairs(Tree.Nodes()) do
    -- those stay, so nobody has to buy them back
    if not node.classId and not node.permanent and not node.infinite and (applied[node.id] or 0) > (reach[node.id] or 0) then
      return false
    end
  end

  return true
end

-- { sign, words, button, what it does, tip }
local function Advice()
  local list = {}
  local steps, purse = Tree.StepsNow(), Tree.Purse() or 0
  local shards = tonumber((Ask("GetPendingEssence"))) or 0
  local rate, used = tonumber((Ask("GetShardsPerEssence"))) or 0, tonumber((Ask("GetShardsConsumed"))) or 0

  if not Tree.Ready() then
    list[#list + 1] = { false, "I can't see your skill tree yet.", "Open it", function() BN.OpenPage("ash") end }
  elseif steps and #steps > 0 then
    local saved = Saved()

    list[#list + 1] = { saved, saved and "Your skill tree is saved, one click buys it back." or "Your skill tree isn't saved yet.", not saved and "Save it" or nil, function()
      local path = Tree.FromNow()

      if path then
        Tree.Follow(path)
      end
    end }
  end

  local others, ashes, carried = Unbanked.Others()

  if #others > 0 then
    list[#list + 1] = { Unbanked.Silent(), BN.Speak("On others: %s", Amount(ashes, carried)), "Show me", Unbanked.Look, "What each of your other characters carries." }
  end

  if purse > 0 and Tree.Ready() then
    -- the prestige does that itself, see Regrow.lua
    list[#list + 1] = { true, BN.Speak(BN.Regrow.Saves() and "First %s ashes go into steps that stay." or "%s ashes aren't enough for a step that stays.", BN.Short(purse)) }
  end

  if rate > 0 and shards > used then
    list[#list + 1] = { true, format("%s stay in your bank.", BN.Plural(shards - used, "shard")) }
  elseif rate > 0 and shards >= rate and shards % rate > 0 then
    -- a reason to wait, and nobody can undo it, so it stands first
    table.insert(list, 1, { false, format("%s more would make one more essence.", BN.Plural(rate - shards % rate, "shard")) })
  end

  list[#list + 1] = { true, "Your level, Echoes and gear stay as they are." }

  return list
end

Prestige.Advice = Advice

-- the question before it. Like all the others it has the tick "Never ask this again" (Moophisto, December 31, 2026).
local function Really(run)
  local rank, used = Tree.StepsNow() and #Tree.StepsNow() or 0, tonumber((Ask("GetShardsConsumed"))) or 0
  local _, essence = Ask("GetPendingEssence")
  local saves = BN.Regrow.Saves()

  local shards, gives = BN.Plural(used, "Soul Shard"), BN.Speak("%d Soul Essence", tonumber(essence) or 0)

  UI.Ask({ "prestige", "Prestige now?" }, BN.Tongue(rank > 0 and format("%s of your skill tree and all Soul Ashes of all your characters are gone after this. %s become %s.\n\nNobody can undo that.", BN.Plural(rank, "step"), shards,
    gives) or format("All Soul Ashes of all your characters are gone after this. %s become %s.\n\nNobody can undo that.", shards, gives)) .. (saves and "\n\n" .. BN.Speak("But first, what isn't spent yet goes into steps that stay, for %s:",
    Tree.Priced(saves.cost)) .. "\n" .. Tree.StepWords(saves.steps, 4) or ""), "Yes, prestige", function() run() end, "Not now", true)
end

-- first what your other characters would lose, and then that one
function Prestige.Sure(run)
  Unbanked.Warn(function() Really(run) end)
end

local function Build(frame)
  local head = UI.Box(frame, 0, 0, BN.WIDE, 88, 0.85, 0.5)

  part.icon = UI.Icon(head, 12, -12, 64)
  part.title = UI.Line(head, "GameFontNormalLarge", 90, -12, 396)
  part.table = UI.Button(head, "All 75 prestiges", BN.WIDE - 142, -9, 130, function() Prestige.Turn(true) end, "plain", 22)
  UI.Tip(part.table, "All 75 prestiges", "What each prestige takes and gives, from the first to the 75th: ashes, Soul Shards and Soul Essence, and how much of it you still need.")
  part.next = UI.Line(head, "GameFontHighlightSmall", 90, -34, BN.WIDE - 102)
  MooSkin.Ink(part.next, "soft")
  part.ranks = UI.Meter(head, 90, -52, BN.WIDE - 102)

  part.gates = {}

  for index = 1, 2 do
    local box = UI.Box(frame, (index - 1) * (HALF + 12), -96, HALF, 100, 0.85, 0.4)
    -- the number that counts is large, and what it takes is small next to it
    local gate = { title = UI.Line(box, "GameFontHighlightSmall", 12, -10, HALF - 24), bar = UI.Meter(box, 12, -30, HALF - 24), much = UI.Line(box, "GameFontNormalLarge", 12, -25, 130), text =
      UI.Label(box, "GameFontHighlightSmall", 12, -60, HALF - 24) }

    -- up to three lines in the longer languages
    gate.text:SetHeight(38)
    gate.text:SetJustifyV("TOP")

    MooSkin.Ink(gate.title, "soft")
    MooSkin.Ink(gate.bar.label, "soft")
    MooSkin.Ink(gate.text, "soft")
    part.gates[index] = gate
  end

  part.gates[1].title:SetText("Ashes that you've banked")
  part.gates[2].title:SetText("Soul Shards become Soul Essence")

  local before = UI.Box(frame, 0, -204, HALF, 120, 0.85, 0.4)

  part.before = before

  UI.Line(before, "GameFontNormal", 12, -9, HALF - 24):SetText("Before you do it")
  part.lines = {}

  for index = 1, LINES do
    local y = -30 - (index - 1) * 22
    local line = { ring = UI.Art(before, "Ring", 13, y - 4, 9, 9, "OVERLAY"), sign = UI.Art(before, "Tick", 12, y - 3, 11, 11, "OVERLAY"), text = UI.Line(before, "GameFontHighlightSmall", 30, y - 2, HALF - 42), go = UI.Button(before, "", HALF - 92, y + 1, 80, function()
      part.lines[index].run()
    end, "plain", 19) }

    UI.Tip(line.go, function() return part.lines[index].words end, function() return part.lines[index].tip end)
    part.lines[index] = line
  end

  local after = UI.Box(frame, HALF + 12, -204, HALF, 120, 0.85, 0.4)

  UI.Line(after, "GameFontNormal", 12, -9, 140):SetText("What goes")
  UI.Line(after, "GameFontNormal", 166, -9, 142):SetText("What stays")
  part.goes = UI.Label(after, "GameFontHighlightSmall", 12, -30, 144)
  part.stays = UI.Label(after, "GameFontHighlightSmall", 166, -30, 142)
  MooSkin.Ink(part.goes, "soft")
  MooSkin.Ink(part.stays, "soft")
  part.stays:SetText("Your level and your run\nEchoes, tomes and builds\nGear and professions\nEndless and lasting steps\nThe stars of your class\nSoul Essence")

  part.auto = UI.Tick(frame, "Buy my skill tree back automatically", 6, -336, 230, Tree.Switch)
  UI.Tip(part.auto, "Buy my skill tree back automatically", "The steps of your saved tree, in your order, as your ashes come back. You see it five seconds before, with a No.")
  part.full = UI.Tick(frame, "Fill it when I'm back at level 1", 6, -357, 230, BN.Regrow.Switch)
  UI.Tip(part.full, "Fill it when I'm back at level 1", BN.Regrow.TIP)
  part.go = UI.Button(frame, "Prestige now", BN.WIDE - 230, -330, 230, function()
    Prestige.Sure(function()
      BN.Regrow.Before(function()
        if Ask("CanPrestige") and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") then
          BN.Call(BN.Part("PrestigeService", "DoPrestige"))
        end
      end)
    end)
  end, "danger", 26)
  -- what keeps it from working right now
  UI.Tip(part.go, function() return part.why and "Prestige now" end, function() return part.why end)
  part.says = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", BN.WIDE - 308, -366, 170, "RIGHT"), "soft")
  part.quick = UI.Button(frame, "Quick", BN.WIDE - 308, -330, 70, function() BN.OpenPage("quick") end, "plain", 26)
  part.theirs = UI.Button(frame, "Ebonhold's window", BN.WIDE - 130, -361, 130, function() BN.Switch.Theirs("prestige") end, "quiet", 22)
end

function Prestige.Show(parent)
  if not home then
    home = CreateFrame("Frame", nil, parent)
    home:SetWidth(BN.WIDE)
    home:SetHeight(388)
    part.front = CreateFrame("Frame", nil, home)
    part.front:SetPoint("TOPLEFT")
    part.front:SetWidth(BN.WIDE)
    part.front:SetHeight(388)
    Build(part.front)
  end

  MooSize.Under(home, parent)
  home:ClearAllPoints()
  home:SetPoint("TOPLEFT")
  home:Show()
  Tree.Wake()
  BN.Call(BN.Part("PrestigeService", "RequestPrestigeData"))
end

-- It's in Moo's Goals and in Moo's Stable, and goes where somebody has opened it last. Is it in this one right now?
function Prestige.In(parent)
  return home ~= nil and home:GetParent() == parent
end

-- turns to the table of all prestiges, or back
function Prestige.Turn(on)
  turned = on and true or false

  if turned then
    BN.Mint.Fresh()
  end

  BN.Changed()
end

function Prestige.Refresh()
  if not home then
    return
  end

  if turned and not part.back then
    part.back = BN.Mint.View(home)
  end

  UI.Show(part.front, not turned)

  if part.back then
    UI.Show(part.back, turned)
  end

  if turned then
    BN.Mint.Refresh()
    BN.HeadLine("")
    return
  end

  local total, rank = tonumber((Ask("GetTotalPrestiges"))) or 0, tonumber((Ask("GetRank"))) or 0
  local index, coming = Data("GetNextMilestone", total)
  local have, need = tonumber((Ask("GetGateProgress"))) or 0, tonumber((Ask("GetGateThreshold"))) or 0
  local shards, essence = Ask("GetPendingEssence")
  local rate, used, missing = tonumber((Ask("GetShardsPerEssence"))) or 0, tonumber((Ask("GetShardsConsumed"))) or 0, tonumber((Ask("GetMissingShards"))) or 0
  local lost = BN.Call(BN.Part("SkillTree", "CountNodesLostAtPrestige"))
  local there = type(BN.Part("PrestigeService")) == "table"

  part.icon:SetTexture(rank > 0 and Data("GetRankIcon", rank) or "Interface\\Icons\\inv_misc_supersoulash")
  part.title:SetText(total == 0 and "No prestige yet" or rank > 0 and BN.Speak("%s, rank %d", BN.Tongue(BN.Plural(total, "prestige", "prestiges")), rank) or BN.Plural(total, "prestige", "prestiges"))

  if type(coming) == "table" then
    local left = max(0, (coming.totalPrestiges or 0) - total)

    part.next:SetText(BN.Speak("%s for rank %d: %s", BN.Tongue(BN.Plural(left, "more prestige", "more prestiges")), index or rank + 1, UI.WHITE .. Rewards(coming) .. "|r"))
    part.ranks:Set(total / max(1, coming.totalPrestiges), BN.Speak("%d of %d", total, coming.totalPrestiges))
  else
    part.next:SetText(there and total > 0 and "That's the highest rank. More prestiges still bring Soul Essence." or "")
    part.ranks:Set(there and total > 0 and 1 or 0, "")
  end

  part.gates[1].much:SetText(need > 0 and BN.Number(have) or UI.GREY .. "-|r")
  part.gates[1].bar:Set(need > 0 and have / need or 0, need > 0 and BN.Speak("of %s", BN.Number(need)) or "", "")
  part.gates[1].text:SetText(have >= need and need > 0 and "That's enough. All of them are gone after the prestige, spent or not, on every one of your characters." or
    "Offerings and finished runs bank them. A prestige takes all of them, spent or not, from every character.")

  -- until the first essence it's about that one, and then about the most that this prestige takes
  local mine, limit = tonumber(shards) or 0, BN.Mint.Most(total)
  local first = mine < rate

  part.gates[2].much:SetText(rate > 0 and BN.Number(mine) or UI.GREY .. "-|r")
  part.gates[2].bar:Set(rate <= 0 and 0 or first and mine / rate or limit and mine / limit or 1, rate <= 0 and "" or first and BN.Speak("of %s for the first one", BN.Number(rate)) or limit and BN.Speak("of %s that count", BN.Number(limit)) or "All of them count", "")
  part.gates[2].text:SetText(missing > 0 and format("%s missing. Shards come from Demonic Portals, contracts and high Torment.", BN.Plural(missing, "shard is", "shards are")) or rate > 0 and format(
    "This prestige turns %s into %s. It buys the Prestige branch of the tree, and no prestige takes that back.", BN.Plural(used, "shard"), BN.Speak("%s Soul Essence", UI.WHITE .. (tonumber(essence) or 0) .. "|r")) or "")
  part.goes:SetText(BN.Tongue("All Soul Ashes") .. "\n" .. BN.Speak("%s shards", BN.Number(used)) .. "\n" .. (tonumber(lost) and BN.Speak("%s of your skill tree", BN.Tongue(BN.Plural(tonumber(lost), "step"))) or BN.Tongue(
    "Your skill tree")))

  local list = Advice()

  -- only as high as its lines
  part.before:SetHeight(32 + min(LINES, #list) * 22)

  for at, line in ipairs(part.lines) do
    local one = list[at]

    UI.Show(line.sign, one and one[1])
    UI.Show(line.ring, one and not one[1])
    UI.Show(line.go, one and one[3])
    line.text:SetText(one and one[2] or "")

    if one then
      -- what's still to do is brighter than what's in order
      MooSkin.Fill(line.ring, "ink")
      MooSkin.Ink(line.text, one[1] and "soft" or "ink")
      -- as long as the tree can't be seen nothing here is sure, so opening it is the next step
      line.go:Look(one[3] == "Open it" and "main" or "plain")
      line.go:Words(one[3] or "")
      line.run, line.tip, line.words = one[4], one[5], one[2]
      line.text:SetWidth(HALF - (one[3] and 126 or 42))
    end
  end

  local can = Ask("CanPrestige") and true or false

  UI.Show(part.quick, BN.Quick.Allowed())
  part.auto:Set(Tree.Buys())
  part.full:Set(BN.Regrow.On())
  part.go:Look("danger")
  part.why = not can and (not there and "Ebonhold hasn't told me yet" or have < need and BN.Speak("%s ashes missing", BN.Short(need - have)) or missing > 0 and BN.Speak("%s missing", BN.Tongue(BN.Plural(missing,
    "shard"))) or "Not yet") or nil
  part.go:Usable(can)
  part.says:SetText(part.why or "")
  BN.HeadLine("")
end

function Prestige.Parts() return setmetatable({ lines = part.lines and part.lines[1] and { part.lines[1].text, part.lines[2].text, part.lines[3].text, part.lines[4].text }, ashes = part.gates and part.gates[1].bar, shards = part.gates and part.gates[2].bar }, { __index = part }) end

function page.build() end

function page.show()
  Prestige.Show(page.frame)
end

function page.go()
  if BN.Switch.On("goals") then
    BN.OpenPage("goals", "prestige")

    return true
  elseif BN.Switch.May("stable") then
    BN.OpenPage("stable", "prestige")

    return true
  end
end

page.refresh, page.parts = Prestige.Refresh, Prestige.Parts
BN.Page(page)
