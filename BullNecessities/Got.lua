-- A small popup for every Echo of your build that you get: what it is, how many of it you have now, and how far the whole build is. It goes away by itself, stays as long as the mouse is on it, with the
-- tooltip of the Echo, and can be dragged to another place. It goes by what the server says that you have, so it doesn't matter who has picked.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local Echoes = BN.Echoes
local format, match, max, min = string.format, string.match, math.max, math.min

local WIDE, HIGH, PIC = 286, 60, 42
local STAY, SHORT = 5, 1.8              -- seconds that it stays, and that it stays when the next one waits already
local COMES, GOES = 0.15, 0.6           -- seconds until it's all there, and until it's gone
local MANY = 3                          -- more than so many at once is a login or a new life, and no pick
local QUICK = 2.2                       -- seconds: the next one that comes so soon goes into the same popup, so that twenty orbs in a row don't make twenty of them
local ROW, SMALL = 9, 20                -- so many small pictures lie next to each other there, and pixels for each one

local Got = {}

BN.Got = Got

local popup, now                        -- the frame, and what it shows
local line = {}                         -- those that wait for their turn
local cameAt = -99                      -- when the last one came
local before                            -- { build, list, all, counts, ids } what you had at the last look

-- several of them in one: { all = { ... }, the best one gives the color and the big picture }
local function Best(list)
  local best = list[1]

  for _, one in ipairs(list) do
    if (one.quality or 0) >= (best.quality or 0) then
      best = one
    end
  end

  return best
end

local function PaintMany(one)
  local list = one.many

  for index = 1, ROW do
    local icon = popup.row[index]
    -- the newest ones when there isn't room for all of them
    local this = list[max(0, #list - ROW) + index]

    UI.Show(icon, this)

    if this then
      icon:SetTexture(this.icon or select(3, GetSpellInfo(this.id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    end
  end

  popup.what:SetText(BN.Speak("For your build: %d Echoes", #list))
  popup.name:SetText("")
  popup.count:SetText("")
end

local function Paint(one)
  local red, green, blue = match(one.medal and UI.GOLD or Echoes.Color("", one.quality), "^|cff(%x%x)(%x%x)(%x%x)")

  red, green, blue = tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255

  for _, edge in ipairs(popup.edge) do
    edge:SetTexture(red, green, blue, 0.9)
  end

  popup.icon:SetTexture(one.icon or select(3, GetSpellInfo(one.id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
  popup.what:SetText(one.what or one.many and "" or format("For your build, %s", one.place or ""))
  popup.name:SetText(one.medal and UI.WHITE .. one.name .. "|r" or Echoes.Color(one.name, one.quality))
  popup.count:SetText(one.most > 1 and format("%d of %d", min(one.have, one.most), one.most) or "")
  popup.bar:Set(one.done / max(1, one.want))
  popup.all:SetText(one.all or format("%d of %d", one.done, one.want))

  for _, icon in ipairs(popup.row) do
    icon:Hide()
  end

  if one.many then
    PaintMany(one)
  end
end

-- One more for the popup that's up already. The bar goes on with it.
local function Join(one)
  local list = now.many or { now }

  list[#list + 1] = one

  local best = Best(list)

  now = { many = list, id = best.id, name = best.name, quality = best.quality, icon = best.icon, have = 1, most = 1, done = one.done, want = one.want, at = GetTime() - COMES }
  Paint(now)
  popup:SetAlpha(1)
end

local function Next()
  now = table.remove(line, 1)

  if now then
    now.at = GetTime()
    Paint(now)
    popup:SetAlpha(0)
    popup:Show()
  else
    popup:Hide()
  end
end

local function Live(self)
  local age = GetTime() - now.at
  local stay = line[1] and SHORT or STAY

  if MouseIsOver(self) then
    -- it's being read
    now.at = GetTime() - max(COMES, min(age, stay))
    self:SetAlpha(min(1, max(self:GetAlpha(), age / COMES)))
  elseif age < COMES then
    self:SetAlpha(age / COMES)
  elseif age < stay then
    self:SetAlpha(1)
  elseif age < stay + GOES then
    self:SetAlpha(1 - (age - stay) / GOES)
  else
    Next()
  end
end

local function Build()
  popup = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesGot", UIParent))
  popup:Hide()
  popup:SetWidth(WIDE)
  popup:SetHeight(HIGH)
  -- a small one that comes by itself lies in front of all windows, and changes nothing about them
  popup:SetFrameStrata("DIALOG")
  popup:SetToplevel(true)
  UI.Sizable(popup, "got", false)
  UI.Place(popup, "got", 305, 100)
  UI.Drag(popup, "got")
  MooSkin.Fill(UI.Soft(popup, nil, 8), "ground", 0.94)
  popup.edge = UI.Edge(popup, 0.9)
  popup.icon = UI.Icon(popup, 9, -9, PIC)
  popup.what = UI.Line(popup, "GameFontNormalSmall", PIC + 18, -9, WIDE - PIC - 28)
  popup.name = UI.Line(popup, "GameFontHighlight", PIC + 18, -23, WIDE - PIC - 82)
  popup.count = UI.Line(popup, "GameFontHighlight", WIDE - 66, -23, 56, "RIGHT")
  popup.bar = UI.Thin(popup, PIC + 18, -44, WIDE - PIC - 88, 6)
  popup.row = {}

  for index = 1, ROW do
    popup.row[index] = UI.Icon(popup, PIC + 18 + (index - 1) * (SMALL + 3), -21, SMALL)
    popup.row[index]:Hide()
  end

  popup.all = UI.Line(popup, "GameFontHighlightSmall", WIDE - 66, -41, 56, "RIGHT")
  popup.all:SetTextColor(0.76, 0.7, 0.78)
  popup:SetScript("OnUpdate", Live)
  popup:SetScript("OnEnter", function(self)
    if now and now.many then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(BN.Speak("For your build: %d Echoes", #now.many), 1, 0.83, 0.45)

      for _, one in ipairs(now.many) do
        GameTooltip:AddDoubleLine(Echoes.Color(one.name, one.quality), one.place, 1, 1, 1, 0.76, 0.7, 0.78)
      end

      GameTooltip:AddLine(BN.Tongue("Click: away with it. Drag: another place for it. The settings have a tick for these."), 0.8, 0.74, 0.8, true)
      GameTooltip:Show()
    elseif now and now.medal then
      BN.Medals.Tip(self, now.medal, "Click: away with it. Drag: another place for it. The page Moo's Medals has a tick for these.")
    else
      UI.SpellTip(self, now and now.id, "Click: away with it. Drag: another place for it. The settings have a tick for these.")
    end
  end)
  popup:SetScript("OnLeave", function() GameTooltip:Hide() end)
  popup:HookScript("OnDragStart", function(self) self.pulled = true end)
  popup:SetScript("OnMouseDown", function(self) self.pulled = nil end)
  popup:SetScript("OnMouseUp", function(self)
    if not self.pulled then
      GameTooltip:Hide()
      Next()
    end
  end)
end

-- one: { id = the spell, name, quality, place = "1st on your list", have, most, done, want = how far the build is }. For an achievement also { icon, all = the words at the bar, medal = itself }, see Medals.lua.
function Got.Show(one)
  if not popup then
    Build()
  end

  local soon = GetTime() - cameAt < QUICK

  cameAt = GetTime()

  if soon and popup:IsShown() and now and not line[1] and not now.what and not one.what and not now.medal and not one.medal then
    Join(one)
    return
  end

  line[#line + 1] = one

  if not popup:IsShown() then
    Next()
  end
end

-- a stack has gone up to a better quality for so many orbs, see Grades.lua
function Got.Better(id, name, quality, orbs)
  local run = BN.Grades.State()

  if BN.opt.got then
    Got.Show({ id = id, name = name, quality = quality, what = BN.Speak("Better now, for %d orbs", orbs), have = 1, most = 1, done = run and run.at or 1, want = run and #run.list or 1 })
  end
end

-- one that was on the rope, see Lasso.lua
function Got.Caught(id, name, quality, have, most)
  if BN.opt.got then
    Got.Show({ id = id, name = name, quality = quality, what = "Caught with your lasso", have = have, most = most, done = have, want = most })
  end
end

-- which of its spells is new: the same Echo is another one for each quality
local function Fresh(ids, was)
  for id, count in pairs(ids or {}) do
    if count > (was and was[id] or 0) then
      return id
    end
  end
end

local function Look()
  local build, list = BN.Build(), (BN.Call(BN.Part("PerkService", "GetGrantedPerks")))

  -- what you've just picked yourself isn't news
  if not build or type(list) ~= "table" or BN.MyOwn.On() then
    before = nil
    return
  end

  local same = before and before.build == build and before

  if same and same.list == list and same.wishes == #build.echoes then
    return
  end

  local mine, all = Echoes.Mine()
  local counts, ids, fresh = {}, {}, {}

  for index, wish in ipairs(build.echoes) do
    local echo, one = Echoes.Echo(wish.g, build.class), mine[wish.g]
    local have, most = Echoes.Have(mine, wish), Echoes.Asked(wish, build.class)
    local was = same and same.counts[wish.g]

    counts[wish.g], ids[wish.g] = have, one and BN.Copy(one.ids) or nil

    if echo and was and have > was and was < most then
      local id = Fresh(one.ids, same.ids[wish.g])

      fresh[#fresh + 1] = { id = id, name = echo.name, quality = Echoes.Quality(id), place = format("%s on your list", Echoes.Place(index)), have = have, most = most }
    end
  end

  -- what comes with a login or a new life isn't news
  if BN.opt.got and same and all > same.all and #fresh > 0 and #fresh <= MANY then
    local progress = Echoes.Progress(build)

    for _, one in ipairs(fresh) do
      one.done, one.want = progress.have, progress.want
      Got.Show(one)
    end
  end

  before = { build = build, list = list, all = all, counts = counts, ids = ids, wishes = #build.echoes }
end

BN.Start(function()
  BN.Every(0.2, function() BN.Safe(Look) end)
end)
