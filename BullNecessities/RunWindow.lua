-- Ebonhold's own small window with your Torment, how often you've been brought back, your ashes and shards. Whoever has all of that in the small bars of this addon can put it away: it hangs at a frame that
-- nobody sees. So it stays the way it is, Ebonhold goes on writing into it, and without the tick it's back at its place. (A player's wish in the addon's thread.) The same goes for Ebonhold's list of objectives, as long as
-- there's one of this addon, see QuestBar.lua.

local _, BN = ...

local NAME = "ProjectEbonholdPlayerRunFrame"

local away = CreateFrame("Frame")
local hidden = false                    -- is Ebonhold's small window hidden, too?
local homes = {}                        -- while one is put away: its parent, and the layer and level of each of its pieces

away:Hide()

-- A frame that gets another parent takes all of its pieces along into the layer of that one, so each of them needs its own one back.
local function Pieces(frame, list)
  list[#list + 1] = { frame, frame:GetFrameStrata(), frame:GetFrameLevel() }

  for _, piece in ipairs({ frame:GetChildren() }) do
    Pieces(piece, list)
  end

  return list
end

-- Puts a frame of somebody else away, or back again. Not during a fight: some have buttons on them that the game holds then. Returns whether it's where it should be.
function BN.PutAway(frame, gone)
  if type(frame) ~= "table" or not frame.GetParent then
    return false
  elseif (frame:GetParent() == away) == (gone and true or false) then
    return true
  elseif InCombatLockdown() then
    return false
  end

  if gone then
    homes[frame] = { parent = frame:GetParent() or UIParent, pieces = Pieces(frame, {}) }
    frame:SetParent(away)
  elseif homes[frame] then
    frame:SetParent(homes[frame].parent)

    for _, piece in ipairs(homes[frame].pieces) do
      piece[1]:SetFrameStrata(piece[2])
      piece[1]:SetFrameLevel(piece[3])
    end

    homes[frame] = nil
  end

  return true
end

-- Away with the tick, and as long as this addon's own panel is in its place, see RunPanel.lua. Returns false when it isn't where it should be yet.
function BN.RunWindow()
  local frame = _G[NAME]
  local gone = BN.opt.norun or BN.RunPanel.Wanted()

  if type(frame) ~= "table" then
    return true
  elseif not BN.PutAway(frame, gone) then
    return false
  elseif gone and not hidden then
    -- Ebonhold's small tips point at it as long as it says that it's shown. They'd wait in a window that nobody sees, and all its other tips behind them.
    hidden = true
    BN.Call(BN.Part("PauseHudTips"))
    frame:Hide()
  elseif not gone and hidden then
    hidden = false
    frame:Show()
  end

  return true
end

-- the tick: what the window shows should stay in sight, so the small bar has the Torment, too
function BN.HideRunWindow(on)
  if on then
    BN.opt.pursetorment, BN.opt.purse = true, true
  end

  BN.RunWindow()
  BN.Changed()
end

-- Ebonhold's yellow boxes with an arrow at the game's small buttons: talent points, a new Echo, tome or orb, a class with a new level, dungeons from level 15 on. None of them comes up. What they have to say is
-- a small gold mark at the corner of the button instead: a number for talent points, a dot for the rest, and the button's tooltip has the words. "You have points to spend!" gets no mark: the button flashes anyway.
-- The marks hang at the screen and not at the buttons. MooUI fades those out while the mouse is somewhere else, and a mark should still be seen then.
local marks = {}                        -- the name of a button -> its mark: { dot, count, words = what the tooltip says, number }

local function Free()
  local group = GetActiveTalentGroup and GetActiveTalentGroup(false, false) or 1

  return GetUnspentTalentPoints and tonumber((GetUnspentTalentPoints(false, false, group))) or 0
end

local function Mark(name)
  local button = _G[name]

  if marks[name] or type(button) ~= "table" or not button.HookScript then
    return marks[name]
  end

  local mark = MooSkin.Dress(MooSkin.Night(CreateFrame("Frame", nil, UIParent)))
  mark:Hide()
  mark.dot = BN.UI.Art(mark, "Dot", 0, 0, 16, 16, "ARTWORK")
  mark.dot:ClearAllPoints()
  mark.dot:SetAllPoints(mark)
  MooSkin.Fill(mark.dot, "gold")
  mark.count = mark:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  mark.count:SetPoint("CENTER", mark, "CENTER", 0, 0)
  MooSkin.Ink(mark.count, "ongold")
  mark.count:SetShadowOffset(0, 0)
  marks[name] = mark

  button:HookScript("OnEnter", function(self)
    if mark:IsShown() and mark.words and GameTooltip:IsOwned(self) then
      GameTooltip:AddLine(mark.words, 1, 0.82, 0.4, true)
      GameTooltip:Show()
    end
  end)

  return mark
end

-- what a mark says, or nil when there's nothing to say any more
local function Say(name, words, number)
  local mark = words and Mark(name) or marks[name]

  if mark then
    mark.words, mark.number = words, number
  end
end

local function Draw()
  for name, mark in pairs(marks) do
    local button = _G[name]
    local shown = BN.opt.nopoints and mark.words and button:IsVisible() and true or false

    if shown then
      local size = mark.number and 18 or 9

      if mark.size ~= size then
        mark.size = size
        mark:SetWidth(size)
        mark:SetHeight(size)
        mark:ClearAllPoints()
        -- the upper third of the game's own buttons is empty, 58 high. Other layouts cut that off.
        mark:SetPoint("CENTER", button, "TOPRIGHT", -5, button:GetHeight() > 50 and -20 or -4)
      end

      if mark:GetFrameStrata() ~= button:GetFrameStrata() then
        mark:SetFrameStrata(button:GetFrameStrata())
      end

      if mark:GetFrameLevel() <= button:GetFrameLevel() then
        mark:SetFrameLevel(button:GetFrameLevel() + 5)
      end

      mark.count:SetText(mark.number or "")
    end

    if shown ~= (mark:IsShown() and true or false) then
      if shown then mark:Show() else mark:Hide() end
    end
  end
end

local function Talents()
  local free = Free()

  Say("TalentMicroButton", free > 0 and BN.Tongue(BN.Plural(free, "talent point to spend", "talent points to spend")) or nil, free > 0 and free or nil)
  Draw()
end

-- once somebody has looked at what a dot is about, it goes
local function Seen(name)
  Say(name)
  Draw()
end

local function Look()
  if marks.EchoJournalMicroButton and (BN.PageOpen("echoes") or BN.PageOpen("ash")) then
    Say("EchoJournalMicroButton")
  end

  Draw()
end

-- each box -> the button that it points at. Talents count for themselves.
local BOXES = { EbonholdTalentPointsAlert = false, EchoJournalMicroButtonAlert = "EchoJournalMicroButton", SkillTreeMicroButtonAlert = "EchoJournalMicroButton", EbonholdDungeonAlert = "LFDMicroButton" }

local function Close(name)
  local box, button = _G[name], BOXES[name]

  if not BN.opt.nopoints or type(box) ~= "table" or not box.IsShown or not box:IsShown() then
    return
  end

  -- the box of the skill tree only has news when a class has a new level. Ebonhold marks that one as pinned.
  if button and (name ~= "SkillTreeMicroButtonAlert" or box.pinned) then
    local words = type(box.Text) == "table" and box.Text.GetText and box.Text:GetText()

    Say(button, words and words ~= "" and words or nil)
  end

  -- never by its own X: Ebonhold remembers that one for good, and the box wouldn't come back without the tick
  if name == "SkillTreeMicroButtonAlert" and type(_G.SkillTreeMicroButton_HideAlert) == "function" then
    BN.Call(_G.SkillTreeMicroButton_HideAlert)
  end

  if box:IsShown() then
    box:Hide()
  end

  Draw()
end

-- the tick in the settings
function BN.PointsBubble()
  for name in pairs(BOXES) do
    Close(name)
  end

  Talents()
end

BN.Start(function()
  for name in pairs(BOXES) do
    local box = _G[name]

    if type(box) == "table" and box.Show then
      hooksecurefunc(box, "Show", function() Close(name) end)
    end
  end

  for name, windows in pairs({ EchoJournalMicroButton = "CollectionsJournal", LFDMicroButton = "LFDParentFrame" }) do
    for _, frame in ipairs({ { _G[name], "OnClick" }, { _G[windows], "OnShow" } }) do
      if type(frame[1]) == "table" and frame[1].HookScript then
        frame[1]:HookScript(frame[2], function() Seen(name) end)
      end
    end
  end

  BN.PointsBubble()
  BN.Every(2, Look)
end)

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_LEVEL_UP", "ACTIVE_TALENT_GROUP_CHANGED" }) do
  BN.On(event, function()
    if BN.opt then
      Talents()
    end
  end)
end

-- Ebonhold makes it when the first numbers come from the server, and a fight can be in the way
BN.Start(function()
  BN.RunWindow()
  BN.Every(2, BN.RunWindow)
end)
