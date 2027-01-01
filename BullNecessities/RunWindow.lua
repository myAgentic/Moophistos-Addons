-- Ebonhold's own small window with your Torment, how often you've been brought back, your ashes and shards. Whoever has all of that in the small bars of this addon can put it away: it hangs at a frame that
-- nobody sees. So it stays the way it is, Ebonhold goes on writing into it, and without the tick it's back at its place. (A player's wish in the addon's thread.) The same goes for Ebonhold's list of objectives, as long as
-- there's one of this addon, see QuestBar.lua.

local _, BN = ...

local NAME = "ProjectEbonholdPlayerRunFrame"

local away = CreateFrame("Frame")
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

function BN.RunWindow()
  BN.PutAway(_G[NAME], BN.opt.norun)
end

-- the tick: what the window shows should stay in sight, so the small bar has the Torment, too
function BN.HideRunWindow(on)
  if on then
    BN.opt.pursetorment, BN.opt.purse = true, true
  end

  BN.RunWindow()
  BN.Changed()
end

-- Ebonhold's yellow bubble "You have points to spend! Open your Skill Tree." comes with every change of the ashes. It's closed as soon as it opens, and the button under it goes on flashing. The same
-- bubble also says that a class has reached a new level. Ebonhold marks that one as pinned, and it stays.
function BN.PointsBubble()
  local bubble = _G.SkillTreeMicroButtonAlert

  if BN.opt.nopoints and type(bubble) == "table" and bubble.IsShown and bubble:IsShown() and not bubble.pinned then
    bubble:Hide()
  end
end

BN.Start(function()
  local bubble = _G.SkillTreeMicroButtonAlert

  if type(bubble) == "table" and bubble.Show then
    hooksecurefunc(bubble, "Show", BN.PointsBubble)
    BN.PointsBubble()
  end
end)

-- Ebonhold makes it when the first numbers come from the server, and a fight can be in the way
BN.Start(function()
  BN.RunWindow()
  BN.Every(2, BN.RunWindow)
end)
