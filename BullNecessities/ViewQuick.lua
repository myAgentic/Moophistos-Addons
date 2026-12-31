-- The page for Quick.lua, and the show with the bamboo pole. Both only exist with Moophisto's own key.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Quick = BN.UI, BN.Quick
local cos, floor, max, min, pi, random, sin = math.cos, math.floor, math.max, math.min, math.pi, math.random, math.sin
local format = string.format

local WIDE, HIGH = 640, 380
local LEFT, ROW = 176, 45
local STEPS = { { "level", "Level and collect" }, { "offer", "Offer the ashes" }, { "end", "Self-Execution" }, { "accept", "Accept the death" }, { "spend", "Spend the ashes" }, { "prestige", "Prestige" } }
local BONUSES = { { 0, "any bonus" }, { 100, "+100%" }, { 200, "+200%" }, { 300, "+300%" }, { 400, "+400%" } }
local ASHES = { { 0, "any ashes" }, { 1e5, "100K ashes" }, { 1e6, "1M ashes" }, { 3e6, "3M ashes" }, { 1e7, "10M ashes" }, { 3e7, "30M ashes" }, { 1e8, "100M ashes" } }

local part = {}

BN.SAMURAI.files = { { "Samurai1", 1024 }, { "Samurai2", 1024, BN.SAMURAI.tall } }

local function Ask(name)
  return tonumber((BN.Call(BN.Part("PrestigeService", name)))) or 0
end

-- what stands below the title of a step, the words of its button, and whether that one does something
local DETAIL = {
  level = function()
    local _, _, bonus = Quick.Brings()

    return BN.Speak("Level %d, contracts +%d%%", UnitLevel("player"), bonus), BN.Mode() and "Stop the route" or "Start the route", BN.Mode() or BN.opt.quickroute ~= "off"
  end,
  offer = function()
    local ashes, _, bonus, all, offers = Quick.Brings()

    return BN.me.quickpaid and BN.Speak("Done: %s ashes.", BN.Short(BN.me.quickpaid)) or not offers and "No offering is left this week." or ashes == 0 and "This run hasn't brought any ashes yet." or
      BN.Speak("A Spirit Healer pays %s for your %s ashes, +%d%%.", BN.Short(all), BN.Short(ashes), bonus), "To the healer", offers and ashes > 0
  end,
  ["end"] = function()
    local ashes, _, bonus, _, offers = Quick.Brings()

    return not Quick.Skill() and "It isn't in your spellbook yet." or UnitAffectingCombat("player") and "Not during a fight." or ashes > 0 and bonus > 0 and offers and
      UI.EMBER .. BN.Speak("The bonus of +%d%% is gone after it, so offer first.", bonus) .. "|r" or "The run is over, and the contracts begin anew. Last Resort goes, too.", "Self-Execution", Quick.Macro() ~= nil
  end,
  accept = function()
    local worn, free = Quick.Room()

    return worn > free and UI.EMBER .. BN.Speak("%d pieces of gear need a place in your bags, and %d are free.", worn, free) .. "|r" or BN.Speak("Back to level 1. %d pieces of gear go into your bags, %d places are free.", worn, free),
      "Accept it", UnitIsDeadOrGhost("player")
  end,
  spend = function()
    local first = Quick.Before()

    return BN.Speak("%s ashes are unspent.", BN.Short(BN.Tree.Purse() or 0)) .. (first and first[2] and " " .. BN.Tongue(first[2]) or ""), "Skill tree", true
  end,
  prestige = function()
    local have, need = Ask("GetGateProgress"), Ask("GetGateThreshold")

    return need > 0 and BN.Speak("%s of %s ashes in the tree, %d prestiges so far", BN.Short(have), BN.Short(need), Ask("GetTotalPrestiges")) or "Ebonhold hasn't told me yet.", "Open it", true
  end,
}

local DOES = {
  level = function()
    if BN.Mode() then
      BN.SetMode(nil)
    else
      Quick.Route()
    end
  end,
  offer = Quick.Offer,
  ["end"] = function() end,
  accept = function()
    UI.Ask("Accept the death?", "You're back at level 1 then. The ashes and shards of this run go to the bank, and the contracts begin anew.", "Accept it", Quick.Accept, "Not yet", true)
  end,
  spend = function() BN.OpenPage("ash") end,
  prestige = function() BN.OpenPage("prestige") end,
}

local function Build(frame)
  local side = UI.Box(frame, 0, 0, LEFT, HIGH - 6, 0.85, 0.5)

  part.him = UI.Mini(side, function() return BN.SAMURAI end)
  part.him:SetPoint("CENTER", side, "TOP", 0, -118)
  part.him:Fit(56)
  side:SetScript("OnUpdate", function() part.him:Idle(GetTime()) end)
  part.state = UI.Label(side, "GameFontHighlightSmall", 12, -210, LEFT - 24, "CENTER")
  part.go = UI.Button(side, "", 12, -250, LEFT - 24, function() Quick.Set(not BN.me.quick) end, "main", 32)
  UI.Tip(part.go, "Quick prestige", "While it's on, the route begins by itself when you're back, the steps at the right light up one after the other, and Moophisto wears his red band.")
  part.show = UI.Button(side, "Show me the pole", 12, -292, LEFT - 24, function() Quick.Cut(BN.name, UnitLevel("player"), "only a look at it") end, "quiet", 22)

  local note = UI.Label(side, "GameFontHighlightSmall", 12, -324, LEFT - 24, "CENTER")

  note:SetText("Only you see this page.")
  note:SetTextColor(0.6, 0.55, 0.62)
  part.rows = {}

  for index, step in ipairs(STEPS) do
    local row = UI.Box(frame, LEFT + 10, -(index - 1) * ROW, WIDE - LEFT - 10, ROW - 5, 0.85, 0.35)

    row.lit = UI.Fill(row, 0.93, 0.68, 0.24, 1)
    row.lit:ClearAllPoints()
    row.lit:SetPoint("TOPLEFT")
    row.lit:SetPoint("BOTTOMLEFT")
    row.lit:SetWidth(4)
    row.title = UI.Line(row, "GameFontNormal", 14, -6, 290)
    row.title:SetText(format("%d. %s", index, step[2]))
    row.text = UI.Line(row, "GameFontHighlightSmall", 14, -23, 312)
    row.go = UI.Button(row, "", WIDE - LEFT - 134, -8, 114, function() DOES[step[1]]() end, "quiet", 24)
    part.rows[step[1]] = row
  end

  UI.Cover(part.rows["end"].go, Quick.Macro, Quick.Clicked)
  UI.Tip(part.rows["end"].go, "Self-Execution", "Ebonhold's own skill, with your click. It ends the run, and with \"Accept the death\" all that it has brought goes to the bank.")

  local x, y = LEFT + 12, -6 * ROW - 6

  UI.Line(frame, "GameFontHighlightSmall", x, y - 4, 130):SetText("When I'm back")
  part.route = UI.Drop(frame, x + 118, y, 180, Quick.ROUTES, function() return BN.opt.quickroute end, function(value) BN.opt.quickroute = value end, 20)
  UI.Line(frame, "GameFontHighlightSmall", x, y - 30, 130):SetText("Ask me to end it from")
  part.bonus = UI.Drop(frame, x + 118, y - 26, 88, BONUSES, function() return BN.opt.quickbonus end, function(value) BN.opt.quickbonus = value end, 20)
  part.ashes = UI.Drop(frame, x + 210, y - 26, 104, ASHES, function() return BN.opt.quickashes end, function(value) BN.opt.quickashes = value end, 20)
  part.ticks = {}

  for index, one in ipairs({ { "quickearly", "Also below level 80", 320, 0, 140 }, { "quickothers", "The pole for others, too", 320, -26, 140, "When somebody near you ends a run." }, { "quickaccept", "Accept the death by itself", 0, -56, 200,
    "Only after your own click on Self-Execution, with enough room in your bags, and four seconds to say no." }, { "quickprestige", "Prestige by itself", 0, -78, 200,
    "As soon as it's possible, your skill tree is saved and no ashes are unspent. You have ten seconds to say no. It takes all ashes and the skill tree of all your characters." } }) do
    part.ticks[one[1]] = UI.Tick(frame, one[2], x + one[3], y - 1 + one[4], one[5], function(on)
      BN.opt[one[1]] = on
      BN.Changed()
    end)

    if one[6] then
      UI.Tip(part.ticks[one[1]], one[2], one[6])
    end
  end
end

local function Refresh()
  -- without the key there's nothing here, however somebody has come to it
  if not Quick.Allowed() then
    return BN.ClosePage("quick")
  end

  local on, now = Quick.On(), Quick.Step()

  part.go:Look(on and "on" or "main")
  part.go:Words(on and "Stop it" or "Start quick prestige")
  part.state:SetText(on and "It's on. The bright step is the next one." or "Level, end the run, spend, prestige, and again.")

  for _, step in ipairs(STEPS) do
    local row, lit = part.rows[step[1]], now == step[1]
    local words, button, usable = DETAIL[step[1]]()

    UI.Show(row.lit, lit)
    row.title:SetTextColor(1, lit and 0.86 or 0.74, lit and 0.5 or 0.42)
    row.text:SetText(words)
    row.text:SetTextColor(lit and 0.95 or 0.68, lit and 0.92 or 0.63, lit and 0.96 or 0.7)
    row.go:Words(button)
    row.go:Look(lit and usable and "main" or "quiet")
    row.go:Usable(usable)
  end

  for name, tick in pairs(part.ticks) do
    tick:Set(BN.opt[name])
  end

  for _, one in ipairs({ part.route, part.bonus, part.ashes }) do
    one:Refresh()
  end
end

BN.Page({ name = "quick", label = "Quick prestige", moo = 4, big = { WIDE + 28, HIGH + 56 }, build = Build, refresh = Refresh, tip = "One run after the other.", parts = function() return part end })

-- "/bull quick", which only his copy knows
function Quick.Command(word)
  if not Quick.Allowed() then
    return false
  elseif word == "on" or word == "off" then
    Quick.Set(word == "on")
  elseif word == "pole" then
    Quick.Cut(BN.name, UnitLevel("player"))
  else
    BN.OpenPage("quick")
  end

  return true
end

-- The show: he stands next to a bamboo pole with the level of the run on it, draws, cuts it in two, blossoms come down, and he bows. It never comes during a fight, and it takes no clicks.

local STAND, READY, UP, THROUGH, BOW = 1, 2, 3, 4, 5
local WHOLE, LOWER, UPPER, PETAL, WAY = 6, 7, 8, 9, 15          -- the pictures of Data/Samurai.lua
local CUT, LONG = 1.15, 5.6             -- seconds until the blade goes through, and until it's over
local BLOSSOMS = 22
local AGAIN = 10                        -- seconds between two for others
local ACTS = { { 0, STAND }, { 0.4, READY }, { 0.85, UP }, { CUT, THROUGH }, { 2.3, STAND }, { 2.8, BOW }, { 4.5, STAND } }

local stage, began, lastAt = nil, nil, -99

local function Put(art, one, x, y, k)
  local file = BN.SAMURAI.acts[one]

  art:SetTexture(BN.ART .. "Samurai2")
  art:SetTexCoord(file[2] / 1024, (file[2] + file[4]) / 1024, file[3] / BN.SAMURAI.tall, (file[3] + file[5]) / BN.SAMURAI.tall)
  art:SetWidth(file[4] * k)
  art:SetHeight(file[5] * k)
  art:ClearAllPoints()
  art:SetPoint("TOPLEFT", stage, "CENTER", x + file[6] * k, y - file[7] * k)
end

local function Play()
  local now = GetTime() - began

  if now >= LONG or UnitAffectingCombat("player") then
    stage:Hide()
    began = nil

    return
  end

  stage:SetAlpha(min(1, now / 0.25, (LONG - now) / 0.7))

  local act = STAND

  for _, one in ipairs(ACTS) do
    act = now >= one[1] and one[2] or act
  end

  Put(stage.him, act, -62, 22, 1)

  local after = now - CUT

  UI.Show(stage.whole, after < 0)
  UI.Show(stage.lower, after >= 0)
  UI.Show(stage.upper, after >= 0 and after < 1.1)
  UI.Show(stage.way, after >= 0 and after < 0.3)

  if after < 0 then
    Put(stage.whole, WHOLE, 92, 22, 1)
    stage.sign:SetPoint("CENTER", stage, "CENTER", 92, 72)
    stage.sign:SetAlpha(1)
  else
    -- it slides along the cut first, and then it falls
    local slide = min(after, 0.45) / 0.45
    local fall = max(0, after - 0.3)
    local x, y = 92 + 26 * slide * slide + 34 * fall, 22 - 16 * slide * slide - 210 * fall * fall

    Put(stage.lower, LOWER, 92, 22, 1)
    Put(stage.upper, UPPER, x, y, 1)
    stage.upper:SetAlpha(max(0, 1 - max(0, after - 0.6) / 0.5))
    stage.sign:SetPoint("CENTER", stage, "CENTER", x, y + 50)
    stage.sign:SetAlpha(max(0, 1 - max(0, after - 0.6) / 0.5))

    if after < 0.3 then
      Put(stage.way, WAY, -22, 92, 1)
      stage.way:SetAlpha(1 - after / 0.3)
    end
  end

  if after >= 0 and not stage.cut then
    stage.cut = true
    PlaySoundFile("Sound\\Item\\Weapons\\WeaponSwings\\mWooshLarge1.wav")
  end

  for index, petal in ipairs(stage.petals) do
    local age = after - petal.wait
    local there = age > 0 and age < petal.long

    UI.Show(petal, there)

    if there then
      Put(petal, PETAL + floor(age * petal.spin + index) % 6, petal.x + sin(age * 2.2 + index) * 13 + age * petal.drift, 118 - age * petal.fall, petal.size)
      petal:SetAlpha(min(1, age / 0.3, (petal.long - age) / 0.5))
    end
  end

  stage.title:SetAlpha(min(1, max(0, after / 0.4)))
  stage.line:SetAlpha(min(1, max(0, (after - 0.3) / 0.4)))
end

local function BuildStage()
  stage = CreateFrame("Frame", "BullNecessitiesPole", UIParent)
  stage:Hide()
  stage:SetFrameStrata("HIGH")
  stage:SetWidth(420)
  stage:SetHeight(280)
  UI.Place(stage, "pole", 0, 30)

  local function Art(layer)
    local art = stage:CreateTexture(nil, layer)

    art:Hide()

    return art
  end

  stage.lower, stage.whole, stage.upper = Art("BORDER"), Art("BORDER"), Art("ARTWORK")
  stage.front = CreateFrame("Frame", nil, stage)
  stage.front:SetAllPoints()
  stage.front:SetFrameLevel(stage:GetFrameLevel() + 2)
  stage.him = stage.front:CreateTexture(nil, "BORDER")
  stage.way = stage.front:CreateTexture(nil, "ARTWORK")
  stage.way:SetBlendMode("ADD")
  -- a slip of paper on the pole, with the level of the run
  stage.sign = CreateFrame("Frame", nil, stage)
  stage.sign:SetFrameLevel(stage:GetFrameLevel() + 1)
  stage.sign:SetWidth(30)
  stage.sign:SetHeight(19)
  UI.Fill(stage.sign, 0.07, 0.06, 0.06, 1)

  local paper = stage.sign:CreateTexture(nil, "ARTWORK")

  paper:SetTexture(0.98, 0.95, 0.86, 1)
  paper:SetPoint("TOPLEFT", 1, -1)
  paper:SetPoint("BOTTOMRIGHT", -1, 1)
  stage.sign.words = stage.sign:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  stage.sign.words:SetPoint("CENTER", 0, 0)
  stage.sign.words:SetTextColor(0.72, 0.1, 0.08)
  stage.sign.words:SetShadowColor(0, 0, 0, 0)
  stage.petals = {}

  for index = 1, BLOSSOMS do
    local petal = stage.front:CreateTexture(nil, "OVERLAY")

    petal:Hide()
    petal.wait, petal.long, petal.x, petal.fall = random() * 1.8, 2.2 + random(), random(-190, 190), 62 + random(40)
    petal.drift, petal.spin, petal.size = random(-14, 18), 2 + random() * 3, 0.6 + random() * 0.5
    stage.petals[index] = petal
  end

  stage.title = UI.Line(stage.front, "GameFontNormalLarge", 0, -244, 420, "CENTER")
  stage.line = UI.Line(stage.front, "GameFontHighlight", 0, -264, 420, "CENTER")
  stage:SetScript("OnUpdate", Play)
end

-- name: whose run it was. level: 0 when nobody knows it.
function Quick.Cut(name, level, words)
  if not Quick.Allowed() or UnitAffectingCombat("player") or began or name ~= BN.name and GetTime() - lastAt < AGAIN then
    return
  elseif not stage then
    BuildStage()
  end

  began, lastAt, stage.cut = GetTime(), GetTime(), nil
  stage.sign.words:SetText((level or 0) > 0 and level or "")
  UI.Show(stage.sign, (level or 0) > 0)
  BN.Verbatim(stage.title, format("%s: this run is over", name or "?"))
  BN.Verbatim(stage.line, words or "")
  stage.title:SetAlpha(0)
  stage.line:SetAlpha(0)
  stage:SetAlpha(0)
  stage:Show()
end

function Quick.Stage()
  return stage, began
end
