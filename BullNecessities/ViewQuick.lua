-- The page for Quick.lua, and the show at the end of a run. Both only exist with Moophisto's own key.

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

Quick.SHOWS = { { "fall", "The fall" }, { "pole", "The pole" } }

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
    return "Back to level 1. Your gear stays on.", "Accept it", UnitIsDeadOrGhost("player")
  end,
  spend = function()
    local first = Quick.Before()

    return BN.Speak("%s ashes are unspent.", BN.Short(BN.Tree.Purse() or 0)) .. (first and first[2] and " " .. BN.Tongue(first[2]) or BN.Regrow.Waits() and " " .. BN.Tongue("It fills your tree by itself.") or ""), "Skill tree", true
  end,
  prestige = function()
    local have, need = Ask("GetGateProgress"), Ask("GetGateThreshold")

    return need > 0 and BN.Speak("%s of %s ashes are banked, %d prestiges so far", BN.Short(have), BN.Short(need), Ask("GetTotalPrestiges")) or "Ebonhold hasn't told me yet.", "Open it", true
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
  part.what = UI.Drop(side, 12, -292, 88, Quick.SHOWS, function() return BN.opt.quickshow end, function(value) BN.opt.quickshow = value end, 22)
  part.show = UI.Button(side, "Show me", 106, -292, LEFT - 118, function() Quick.Play(BN.name, UnitLevel("player"), "only a look at it") end, "quiet", 22)
  UI.Tip(part.show, "The end of a run", "What Moophisto does then: he turns until he's dizzy and falls flat on his face, or he cuts the bamboo pole.")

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

  for index, one in ipairs({ { "quickearly", "Also below level 80", 320, 0, 140 }, { "quickothers", "The show for others, too", 320, -26, 140, "When somebody near you ends a run." }, { "quickaccept", "Accept the death by itself", 0, -56, 200,
    "Only after your own click on Self-Execution, and with four seconds to say no." }, { "quickprestige", "Prestige by itself", 0, -78, 200,
    "As soon as it's possible and your skill tree is saved. What isn't spent goes into steps that stay first. You have ten seconds to say no. It takes all ashes and the skill tree of all your characters." }, { "quickask", "Ask me when I'm back", 210, -78, 200,
    "A small window at level 1, as soon as a prestige is possible. It waits until the server has counted your ashes. Also while quick prestige is off." } }) do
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

  for _, one in ipairs({ part.what, part.route, part.bonus, part.ashes }) do
    one:Refresh()
  end
end

BN.Page({ name = "quick", label = "Quick prestige", moo = 4, big = { WIDE + 28, HIGH + 56 }, build = Build, refresh = Refresh, tip = "One run after the other.", parts = function() return part end })

-- The small window after a death: "Prestige now?" With the tick for it, the other choice is the skill tree, which fills itself as soon as there's no prestige. See Regrow.lua.
local asking

local function BuildAsk()
  asking = UI.Popup("BullNecessitiesPrestigeNow", 356, 128)
  UI.Drag(asking, "prestigenow")
  UI.Place(asking, "prestigenow", 0, 150)
  asking.icon = UI.Icon(asking, 16, -16, 36)
  asking.title = UI.Line(asking, "GameFontNormal", 64, -16, 270)
  asking.text = UI.Label(asking, "GameFontHighlightSmall", 64, -35, 276)
  asking.go = UI.Button(asking, "Prestige now", 16, -88, 112, function() BN.Prestige.Sure(Quick.Now) end, "main", 26)
  asking.no = UI.Button(asking, "", 134, -88, 118, function()
    BN.Regrow.Now()
    asking:Hide()
  end, "plain", 26)
  UI.Tip(asking.no, function() return BN.Regrow.On() and "Rebuild the tree" or "Not now" end, function()
    return (BN.Regrow.On() and "No prestige in this life. Your ashes go into your skill tree right away: your saved steps first, then as many others as they pay for." or "It doesn't ask again in this life.") ..
      " The page Prestige is always there, and a tick on the page Quick prestige switches this window off."
  end)
  asking.other = UI.Button(asking, "", 258, -88, 82, function() asking.run() end, "quiet", 26)
  -- the cross, Escape and "Not now" are the same: not in this life. What closes it by itself says so before.
  asking:SetScript("OnHide", function(self)
    if self.asks then
      self.asks = nil
      Quick.NotNow()
    end
  end)
end

function Quick.Window(on)
  if not on then
    if asking and asking:IsShown() then
      asking.asks = nil
      asking:Hide()
    end

    return
  elseif not asking then
    BuildAsk()
  end

  -- what's left to do, but not as long as nobody knows the tree yet
  local first, saves = BN.Tree.Ready() and Quick.Before() or nil, BN.Regrow.Saves()
  local _, essence = BN.Call(BN.Part("PrestigeService", "GetPendingEssence"))
  local rank = Ask("GetRank")

  asking.asks = true
  asking.icon:SetTexture(rank > 0 and BN.Call(BN.Part("PrestigeData", "GetRankIcon"), rank) or "Interface\\Icons\\inv_misc_supersoulash")
  asking.title:SetText("Prestige now?")
  asking.text:SetText(BN.Speak("It takes all %s ashes and your skill tree, and brings %s Soul Essence.", BN.Short(Ask("GetGateProgress")), UI.GREEN .. (tonumber(essence) or 0) .. "|r") .. (first and "\n" .. UI.EMBER .. BN.Tongue(first[2]) .. "|r" or
    saves and "\n" .. BN.Speak("First, %s go into steps that stay.", BN.Tree.CostText(saves.cost, true)) or ""))
  asking.no:Words(BN.Regrow.On() and "Rebuild the tree" or "Not now")
  asking.other:Words(first and first[3] or "Look first")
  asking.run = first and first[4] or function() BN.OpenPage("prestige") end

  if not asking:IsShown() then
    asking:Show()
  end
end

-- "/bull quick", which only his copy knows
function Quick.Command(word)
  if not Quick.Allowed() then
    return false
  elseif word == "on" or word == "off" then
    Quick.Set(word == "on")
  elseif word == "pole" then
    Quick.Cut(BN.name, UnitLevel("player"))
  elseif word == "fall" then
    Quick.Fall(BN.name, UnitLevel("player"))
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

local STAGE, TALL = 420, 280             -- how big all of it is
local HALF, RIM = 160, 46               -- Ebonhold's window "You are dead": half as wide as it is, and how far its ornaments stick out

local stage, began, lastAt = nil, nil, -99

-- Ebonhold's window "You are dead" stands in the middle of the screen as soon as a run is over, right where the show was, and covered it. (Moophisto, December 31, 2026: "the graphic should not be hidden".) So when it's
-- your own run, or that window is there anyway, he stands to the left of it, or at the right when there's more room, and on a narrow screen he's a bit smaller.
local function Stand()
  local window, wide = _G.ProjectEbonholdDeathFrame, UIParent:GetWidth()
  local there = type(window) == "table" and window:IsVisible() and window:GetLeft() ~= nil
  local left, right = wide / 2 - HALF, wide / 2 + HALF

  stage.there = there and true or false
  stage:ClearAllPoints()

  if not there and not stage.own then
    stage:SetScale(1)
    stage:SetPoint("CENTER", 0, 30)
    return
  elseif there then
    local k = window:GetEffectiveScale() / UIParent:GetEffectiveScale()

    left, right = window:GetLeft() * k, window:GetRight() * k
  end

  local other = wide - right > left + 40
  local room = (other and wide - right or left) - RIM
  local k = max(0.5, min(1, room / STAGE))
  local x = other and right + RIM + STAGE * k / 2 or left - RIM - STAGE * k / 2

  stage:SetScale(k)
  stage:SetPoint("CENTER", UIParent, "LEFT", x / k, 14 / k)
end

local function Put(art, one, x, y, k, from)
  from = from or BN.SAMURAI

  local file = from.acts[one]

  -- "Samurai1" and "Samurai2", and "Samurai3" for the fall
  art:SetTexture(BN.ART .. "Samurai" .. file[1])
  art:SetTexCoord(file[2] / 1024, (file[2] + file[4]) / 1024, file[3] / from.tall, (file[3] + file[5]) / from.tall)
  art:SetWidth(file[4] * k)
  art:SetHeight(file[5] * k)
  art:ClearAllPoints()
  art:SetPoint("TOPLEFT", stage, "CENTER", x + file[6] * k, y - file[7] * k)
end

-- The fall: he means to draw his sword as always, but he swings it so hard that he turns around himself. Then he's dizzy, the sword flies away, and he lies flat on his face, with stars over him and a sign that says "BRB",
-- until he hops up again. The sword goes to the left and comes down there, far away from him, and nobody gets hurt.
local FALL = BN.FALL
local SPIN, WOOZY, DIZZY, TIP, DOWN, SIGN, HOP, LANDED, STILL, OVER = 0.8, 2.3, 2.7, 3.7, 3.95, 4.5, 6.3, 6.85, 7.3, 8.6      -- seconds: when each part begins. STILL: the sword is in the ground
local ROUNDS, STARS, PUFFS = 4, 5, 4    -- how often he turns around himself, and how many stars and clouds of dust there are
local HIM, FAR, FLOOR = 34, -140, 22    -- where he stands, where the sword comes down, and how high that is
local FLIGHT = 1.1                      -- seconds until the sword is out of sight, and it comes back as fast

local function Hidden(...)
  for index = 1, select("#", ...) do
    select(index, ...):Hide()
  end
end

-- the stars go around a place, and the ones at the back are smaller
local function Stars(now, x, y, wide, bright)
  for index, star in ipairs(stage.stars) do
    local turn = now * 4.2 + index * 2 * pi / STARS
    local near = 0.5 - 0.5 * sin(turn)

    UI.Show(star, bright > 0)
    Put(star, FALL.star + (floor(now * 7) + index) % 3, x + cos(turn) * wide, y + sin(turn) * wide * 0.3, 0.55 + 0.3 * near, FALL)
    star:SetAlpha(bright * (0.6 + 0.4 * near))
  end
end

local function Tumble(now)
  local him, x, y, one = stage.him, HIM, FLOOR, nil

  Hidden(stage.blade, stage.board, stage.spot)

  if now < SPIN then
    -- the same beginning as at the pole, with the grass in the picture
    Put(him, now < 0.3 and STAND or now < 0.6 and READY or UP, x, y, 1)
  elseif now < WOOZY then
    -- fast at first, then slower and slower, and the last picture is the one where he looks at you
    local part = (now - SPIN) / (WOOZY - SPIN)

    one = FALL.spin + floor(ROUNDS * 8 * (1 - (1 - part) ^ 1.7)) % 8
    x = x + sin(part * pi * 3) * 6
  elseif now < DIZZY then
    one = FALL.woozy
  elseif now < TIP then
    one = FALL.dizzy + floor((now - DIZZY) / 0.25) % 2
    x = x + sin((now - DIZZY) * 2 * pi / 0.5) * 5
  elseif now < DOWN then
    one = FALL.tip
    y = y - 4 * (now - TIP) / (DOWN - TIP)
  elseif now < HOP then
    -- a small bounce when he hits the grass
    local after = now - DOWN

    one = after < 0.16 and FALL.flat or FALL.flat + 1
    y = y + (after < 0.3 and sin(after / 0.3 * pi) * 7 or 0)
  elseif now < LANDED then
    one = FALL.hop
    y = y + sin((now - HOP) / (LANDED - HOP) * pi) * 46
  else
    one = FALL.stand
  end

  UI.Show(stage.grass, one ~= nil)

  if one then
    Put(stage.grass, FALL.ground, HIM, FLOOR, 1, FALL)
    Put(him, one, x, y, 1, FALL)
  end

  -- up and away to the left it goes, turning, and much later it comes down there
  local flown = now - DIZZY

  if flown >= 0 and flown < FLIGHT then
    local part = flown / FLIGHT

    stage.blade:Show()
    Put(stage.blade, FALL.blade + floor((1 - part) * 30 + 10) % 12, HIM - 92 - 70 * part, 30 + 250 * part - 60 * part * part, 1, FALL)
    stage.blade:SetAlpha(min(1, (1 - part) / 0.25))
  elseif now >= LANDED then
    local part = min(1, (now - LANDED) / (STILL - LANDED))

    stage.spot:Show()
    Put(stage.spot, FALL.ground, FAR, -6, 0.5, FALL)
    stage.spot:SetAlpha(min(1, (now - LANDED) / 0.2))
    stage.blade:Show()
    Put(stage.blade, FALL.stuck, FAR + (part == 1 and sin((now - STILL) * 40) * 3 * max(0, 1 - (now - STILL) / 0.4) or 0), -40 + 190 * (1 - part * part), 1, FALL)
    stage.blade:SetAlpha(min(1, part / 0.25))
  end

  -- stars while he's dizzy, and more of them while he lies there
  if now >= WOOZY and now < TIP then
    Stars(now, x - 2, 82, 40, min(1, (now - WOOZY) / 0.3))
  elseif now >= DOWN and now < HOP then
    Stars(now, HIM + 44, 54, 36, min(1, (now - DOWN) / 0.2, (HOP - now) / 0.2))
  else
    Hidden(unpack(stage.stars))
  end

  -- the sign comes up behind him, and goes down before he's up again
  if now >= SIGN and now < HOP then
    local out = min(1, (now - SIGN) / 0.18, (HOP - now) / 0.18)

    stage.board:Show()
    Put(stage.board, FALL.sign, HIM - 64, 64 - 50 * (1 - out) + (out == 1 and sin((now - SIGN) * 5) * 2 or 0), 1, FALL)
    stage.board:SetAlpha(out)
  end

  for index, cloud in ipairs(stage.clouds) do
    local age = (now - DOWN) / 0.7
    local there = age >= 0 and age < 1

    UI.Show(cloud, there)

    if there then
      local way = (index - (PUFFS + 1) / 2) / PUFFS * 2

      Put(cloud, FALL.puff, HIM + 14 + way * (40 + 44 * age), -22 + 12 * age, 0.5 + 0.5 * age, FALL)
      cloud:SetAlpha((1 - age) * 0.9)
    end
  end

  -- one sound when he swings, and one when the sword goes
  local heard = now >= DIZZY and 2 or now >= SPIN and 1 or 0

  if heard > stage.heard then
    stage.heard = heard
    PlaySoundFile("Sound\\Item\\Weapons\\WeaponSwings\\mWooshLarge1.wav")
  end

  stage.title:SetAlpha(min(1, max(0, (now - DOWN) / 0.4)))
  stage.line:SetAlpha(min(1, max(0, (now - DOWN - 0.3) / 0.4)))
end

local function Play()
  local now, long = GetTime() - began, stage.falls and OVER or LONG

  if now >= long or UnitAffectingCombat("player") then
    stage:Hide()
    began = nil

    return
  end

  -- that window has come up in the meantime, or it's gone
  local window = _G.ProjectEbonholdDeathFrame

  if (type(window) == "table" and window:IsVisible() and true or false) ~= stage.there then
    Stand()
  end

  stage:SetAlpha(min(1, now / 0.25, (long - now) / 0.7))

  if stage.falls then
    return Tumble(now)
  end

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
  stage:SetWidth(STAGE)
  stage:SetHeight(TALL)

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

  -- what only the fall needs: the grass and the sign behind him, the rest in front
  stage.grass, stage.spot, stage.board = Art("BACKGROUND"), Art("BACKGROUND"), Art("BORDER")
  stage.blade = stage.front:CreateTexture(nil, "ARTWORK")
  stage.stars, stage.clouds = {}, {}

  for index = 1, STARS do
    stage.stars[index] = stage.front:CreateTexture(nil, "OVERLAY")
  end

  for index = 1, PUFFS do
    stage.clouds[index] = stage.front:CreateTexture(nil, "ARTWORK")
  end

  stage.title = UI.Line(stage.front, "GameFontNormalLarge", 0, -244, 420, "CENTER")
  stage.line = UI.Line(stage.front, "GameFontHighlight", 0, -264, 420, "CENTER")
  stage:SetScript("OnUpdate", Play)
end

-- name: whose run it was. level: 0 when nobody knows it.
local function Begin(falls, name, level, words)
  if not Quick.Allowed() or UnitAffectingCombat("player") or began or name ~= BN.name and GetTime() - lastAt < AGAIN then
    return
  elseif not stage then
    BuildStage()
  end

  began, lastAt, stage.cut, stage.own, stage.falls, stage.heard = GetTime(), GetTime(), nil, name == BN.name, falls, 0
  Stand()
  -- nothing of the other show stays there
  Hidden(stage.whole, stage.lower, stage.upper, stage.way, stage.grass, stage.spot, stage.board, stage.blade)
  Hidden(unpack(stage.petals))
  Hidden(unpack(stage.stars))
  Hidden(unpack(stage.clouds))
  stage.sign.words:SetText((level or 0) > 0 and level or "")
  UI.Show(stage.sign, not falls and (level or 0) > 0)
  BN.Verbatim(stage.title, format("%s: this run is over", name or "?"))
  BN.Verbatim(stage.line, words or "")
  stage.title:SetAlpha(0)
  stage.line:SetAlpha(0)
  stage:SetAlpha(0)
  stage:Show()
end

function Quick.Cut(...)
  Begin(false, ...)
end

function Quick.Fall(...)
  Begin(true, ...)
end

-- the one that's chosen on the page
function Quick.Play(...)
  Begin(BN.opt.quickshow ~= "pole", ...)
end

function Quick.Stage()
  return stage, began
end
