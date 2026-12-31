-- Ebonhold's own small window with your Torment, how often you've been brought back, your ashes and shards. Whoever has all of that in the small bars here can put it away: into a frame that
-- nobody sees. So it stays the way it is, Ebonhold goes on writing into it, and without the tick it's back at its place. (A player's wish in the addon's thread.)

local _, BN = ...

local NAME = "ProjectEbonholdPlayerRunFrame"

local away = CreateFrame("Frame")
local home                              -- while it's put away: its parent, and the layer and level of each of its pieces

away:Hide()

-- A frame that gets another parent takes all of its pieces along into the layer of that one, so each of them needs its own one back.
local function Pieces(frame, list)
  list[#list + 1] = { frame, frame:GetFrameStrata(), frame:GetFrameLevel() }

  for _, piece in ipairs({ frame:GetChildren() }) do
    Pieces(piece, list)
  end

  return list
end

function BN.RunWindow()
  local frame, gone = _G[NAME], BN.opt.norun and true or false

  if type(frame) ~= "table" or not frame.GetParent or (frame:GetParent() == away) == gone or InCombatLockdown() then
    return
  end

  if gone then
    home = { parent = frame:GetParent() or UIParent, pieces = Pieces(frame, {}) }
    frame:SetParent(away)
  elseif home then
    frame:SetParent(home.parent)

    for _, piece in ipairs(home.pieces) do
      piece[1]:SetFrameStrata(piece[2])
      piece[1]:SetFrameLevel(piece[3])
    end

    home = nil
  end
end

-- the tick: what the window shows should stay in sight, so the small bar has the Torment, too
function BN.HideRunWindow(on)
  if on then
    BN.opt.pursetorment, BN.opt.purse = true, true
  end

  BN.RunWindow()
  BN.Changed()
end

-- Ebonhold makes it when the first numbers come from the server, and a fight can be in the way
BN.Start(function()
  BN.RunWindow()
  BN.Every(2, BN.RunWindow)
end)
