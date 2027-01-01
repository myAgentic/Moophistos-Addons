-- Moophisto rolls the dice: he shakes them whenever an Orb of Lost Memories is spent, and throws them. When the new choice of three is there one sees on him how it went: he cheers when it has
-- an Echo for the build that you follow, and he's sad when it hasn't. That's a small window of its own, so the one on the pointer goes on leading you meanwhile.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, DICE = BN.UI, BN.DICE
local Echoes = BN.Echoes
local abs, floor, max, min, pi, sin = math.abs, math.floor, math.max, math.min, math.pi, math.sin
local format = string.format

local WIDE, HIGH = 286, 74
local UNIT, SIDE = 37, 23               -- pixels for one of his units, and how big a die is
local X, Y = 54, 24                     -- the middle of his pasture, from the lower left corner of the window
local HAND, LAND = { 26, 0 }, { 80, -7 }        -- where the dice leave his hand, and where the first one comes to rest, both from there
local NEXT = 28                         -- so far to the right of it lies the second one
local SHAKE, FLY = 0.55, 0.65           -- seconds that he shakes them, and that they fly
local STAY, SHORT = 3.5, 1.1            -- seconds that one sees how it went: the last time, and when the next orb is spent already
local COMES, GOES = 0.12, 0.6           -- seconds until all of it is there, and until it's gone
local LOST = 9                          -- so many without a new choice, and it ends without a word
local MOST = 3                          -- so many rolls wait for him at most. What had nothing for the build is left out first.
local FAST, FASTEST = 1.7, 7            -- with others waiting he's so many times as fast as there are rolls, never faster than that, and doesn't shake them before: so he keeps up with twenty orbs in a row
local LINE = 8                          -- and that's done already while he's still busy, when so many come in the meantime

local UP, DOWN, THROW, GLAD, GLADLOW, SAD, SHUT = 1, 2, 3, 4, 5, 6, 7     -- his pictures in Data/Dice.lua
local SIX, ONE = 9, 11                  -- the first of the two dice that show a six, and of those that show a one

local Dice = {}

BN.Dice = Dice

local window, him, bones
local rounds = {}                       -- { since = when the orb was spent, age = how long he's at it, good = nil until it's known, name, icon, fell = when one saw it }

-- Whoever has an arrow instead of Moophisto on the pointer doesn't want to see him here either
local function On()
  return BN.opt.dice and BN.Build() and BN.opt.guide ~= "horns" and BN.opt.guide ~= "arrow"
end

local function Him(index, hop, stretch, grow)
  local one, k = DICE.him[index], UNIT / DICE.unit * (grow or 1)

  him:SetTexCoord(one[2] / 512, (one[2] + one[4]) / 512, one[3] / 256, (one[3] + one[5]) / 256)
  him:SetWidth(one[4] * k)
  him:SetHeight(one[5] * k * (stretch or 1))
  him:ClearAllPoints()
  him:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", X + one[6] * k, Y - (one[7] + one[5]) * k + (hop or 0))
end

local function Bone(index, picture, x, y, grow)
  local one, bone, size = DICE.bones[picture], bones[index], SIDE * (grow or 1)

  bone:SetTexCoord(one[1] / 512, (one[1] + one[3]) / 512, one[2] / 256, (one[2] + one[4]) / 256)
  bone:SetWidth(size)
  bone:SetHeight(size)
  bone:ClearAllPoints()
  bone:SetPoint("CENTER", window, "BOTTOMLEFT", X + x, Y + y)
  bone:Show()
end

-- how high a die is above the ground. part: how much of its way is behind it. It bounces once.
local function Height(part)
  if part < 0.62 then
    return 96 * part / 0.62 * (1 - part / 0.62)
  end

  part = (part - 0.62) / 0.38

  return 36 * part * (1 - part)
end

local function Words(one)
  local orbs, hunt = Echoes.Orbs(), BN.Swap.Hunted()

  if one.good == nil or not one.fell then
    window.title:SetText(UI.GOLD .. BN.Tongue(hunt and (hunt.rope and "Throwing the lasso" or "Drawing for a better one") or "Rolling for your build") .. "|r")
    window.line:SetText("one orb for three new Echoes")
  elseif one.good then
    window.title:SetText(one.name)
    window.line:SetText(UI.GREEN .. BN.Tongue(one.says or hunt and hunt.rope and "Caught!" or "That's one for your build!") .. "|r")
  else
    local draws = hunt ~= nil

    window.title:SetText(draws and "Not this time" or "Nothing for your build")
    window.line:SetText(BN.Swap.On() and orbs > 0 and (not draws or BN.Swap.Again()) and "The next one will be better." or "Better luck next time.")
  end

  window.left:SetText(format("%s left", BN.Plural(orbs, "orb")))
  UI.Show(window.icon, one.fell and one.good and one.icon)

  if one.icon then
    window.icon:SetTexture(one.icon)
  end
end

-- one that he can leave out: never the last one, nobody knows yet how that goes
local function Older()
  for index = 1, #rounds - 1 do
    if not rounds[index].good then
      return index
    end
  end

  return 1
end

-- the next one, or nothing any more
local function Next()
  table.remove(rounds, 1)

  while #rounds > MOST do
    table.remove(rounds, Older())
  end

  if rounds[1] then
    -- it has waited for its turn, so he throws right away
    rounds[1].age = SHAKE
    Words(rounds[1])
  else
    window:Hide()
  end
end

-- the dice fly, and turn on the spot until it's known how it went. now: they turn by the clock, also when he's in a hurry.
local function Fly(age, now)
  for index = 1, 2 do
    local part = (age - SHAKE - (index - 1) * 0.05) / FLY

    if part <= 0 then
      bones[index]:Hide()
    elseif part < 1 then
      local way = 1 - (1 - part) * (1 - part)

      Bone(index, floor(now * 22 + index * 3) % 8 + 1, HAND[1] + (LAND[1] + (index - 1) * NEXT - HAND[1]) * way, HAND[2] + (LAND[2] - HAND[2]) * part + Height(part))
    else
      Bone(index, floor(now * 12 + index * 3) % 8 + 1, LAND[1] + (index - 1) * NEXT, LAND[2] + 3 * abs(sin(now * 9 + index)))
    end
  end
end

local function Show(one, past)
  local pop = 1 + (UI.Pop(past) - 1) * 0.4

  for index = 1, 2 do
    Bone(index, (one.good and SIX or ONE) + index - 1, LAND[1] + (index - 1) * NEXT, LAND[2] + (one.good and past < 1.2 and 5 * abs(sin(past * 8 + index)) or 0), pop)
  end

  if one.good and past < 1.6 then
    Him(floor(past * 6) % 2 == 0 and GLAD or GLADLOW, 10 * abs(sin(past * 6 * pi / 2)), 1, pop)
  elseif one.good then
    Him(GLADLOW, 0, 1 + 0.012 * sin(past * 3))
  else
    -- he sighs, and shuts his eyes now and then
    Him((past % 1.7 < 0.25) and SHUT or SAD, 0, 0.985 + 0.015 * sin(past * 2.4))
  end
end

local function Live(self, elapsed)
  local now, one = GetTime(), rounds[1]

  if not one then
    self:Hide()
    return
  end

  -- the more rolls wait, the faster he is
  local pace = rounds[2] and min(FASTEST, #rounds * FAST) or 1

  one.age = max(rounds[2] and SHAKE or 0, one.age) + elapsed * pace

  local age = one.age

  self:SetAlpha(min(1, max(0.05, (now - self.came) / COMES)))

  if one.good == nil and now - one.since > LOST then
    Next()
  elseif age < SHAKE then
    Him(floor(now * 11) % 2 == 0 and UP or DOWN, 0, 1)
    bones[1]:Hide()
    bones[2]:Hide()
  elseif one.good == nil or age < SHAKE + FLY + 0.05 then
    Him(THROW, 0, 1 + 0.012 * sin(age * 3))
    Fly(age, now)
  else
    if not one.fell then
      one.fell = 0
      Words(one)
    else
      one.fell = one.fell + elapsed * pace
    end

    local past = one.fell

    Show(one, past)

    if rounds[2] then
      if past >= SHORT then
        Next()
      end
    elseif MouseIsOver(self) then
      -- it's being read
      one.fell = min(past, STAY)
    elseif past >= STAY + GOES then
      Next()
    elseif past > STAY then
      self:SetAlpha(1 - (past - STAY) / GOES)
    end
  end
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesDice", UIParent)
  window:Hide()
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  -- a small one that comes by itself lies in front of all windows, and changes nothing about them
  window:SetFrameStrata("DIALOG")
  window:SetToplevel(true)
  UI.Sizable(window, "dice", false)
  UI.Place(window, "dice", 305, 172)
  UI.Drag(window, "dice")
  UI.Fill(window, 0.075, 0.057, 0.1, 0.94)
  UI.Edge(window, 0.9)
  window.title = UI.Line(window, "GameFontHighlight", 112, -10, WIDE - 156)
  window.line = UI.Line(window, "GameFontHighlightSmall", 112, -26, WIDE - 156)
  window.line:SetTextColor(0.8, 0.74, 0.8)
  window.left = UI.Line(window, "GameFontHighlightSmall", WIDE - 96, -HIGH + 21, 86, "RIGHT")
  window.left:SetTextColor(0.76, 0.7, 0.78)
  window.icon = UI.Icon(window, WIDE - 40, -9, 30)

  -- he and the dice are in a frame of their own, on top of the edge, because his horns look out of the window
  local top = CreateFrame("Frame", nil, window)

  top:SetAllPoints()
  top:SetFrameLevel(window:GetFrameLevel() + 2)
  him, bones = top:CreateTexture(nil, "ARTWORK"), { top:CreateTexture(nil, "OVERLAY"), top:CreateTexture(nil, "OVERLAY") }

  for _, art in ipairs({ him, bones[1], bones[2] }) do
    art:SetTexture(BN.ART .. "Dice")
  end

  window:SetScript("OnUpdate", Live)
  window:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(BN.Tongue("Moophisto rolls the dice"), 1, 0.83, 0.45)
    GameTooltip:AddLine(BN.Tongue("One orb is one new choice of three. He cheers when an Echo of your build is in it.\n\nClick: away with it. Drag: another place for it. The settings have a tick for this."), 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  window:SetScript("OnLeave", function() GameTooltip:Hide() end)
  window:HookScript("OnDragStart", function(self) self.pulled = true end)
  window:SetScript("OnMouseDown", function(self) self.pulled = nil end)
  window:SetScript("OnMouseUp", function(self)
    if not self.pulled then
      GameTooltip:Hide()

      for index = #rounds, 1, -1 do
        rounds[index] = nil
      end

      self:Hide()
    end
  end)
end

-- An orb is on its way to the server
function Dice.Roll()
  if not On() then
    return
  end

  if not window then
    Build()
  end

  local one = { since = GetTime(), age = 0 }

  for index = 2, #rounds > LINE and #rounds or 0 do
    if not rounds[index].good then
      table.remove(rounds, index)
      break
    end
  end

  rounds[#rounds + 1] = one

  if not window:IsShown() then
    -- what has been left from the last time is over
    while rounds[2] do
      table.remove(rounds, 1)
    end

    window.came = GetTime()
    Words(one)
    window:SetAlpha(0)
    window:Show()
  end

  return one
end

-- A new choice lies on the table. orb: it's one that an orb has paid for. Those that were spent in one of Ebonhold's own windows are seen here for the first time.
function Dice.Fell(cards, build, orb)
  local one = rounds[#rounds]

  if not one or one.good ~= nil or GetTime() - one.since > LOST then
    one = orb and Dice.Roll()
  end

  if not one then
    return
  end

  local own = BN.MyOwn.On()
  local card = own and BN.MyOwn.Lucky(cards) or not own and Echoes.Lucky(cards, build) or nil

  one.good = own or card ~= nil

  -- whoever makes his own build decides himself what's a good one
  if own then
    one.name, one.says = BN.Tongue("Three new ones"), card and "One of them fits what you have!" or "Have a look at them."
  end

  if card then
    local name, _, icon = GetSpellInfo(card.spellId)

    one.name, one.icon = Echoes.Color(name or "?", card.quality or 0), icon
  end
end

-- for the checks: what one sees
function Dice.State()
  return window, rounds
end
