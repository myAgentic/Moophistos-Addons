-- Players who have this addon, too: when your mouse is over one of them the game's tooltip says so. Who that is comes from the greetings in the hidden channel (Herd.lua), so it can take
-- a minute after the login until somebody shows up.

local _, BN = ...

local SIGN = "|T" .. BN.ART .. "Icon:14|t "

local function OnUnit(tooltip)
  local _, unit = tooltip:GetUnit()

  if not BN.ready or not BN.opt.meet or not unit or not UnitIsPlayer(unit) then
    return
  end

  local herd = _G.MooHerd
  local has = herd and herd.Uses and herd:Uses("B", (UnitName(unit)))

  if has then
    tooltip:AddLine(SIGN .. "Bull Necessities by Moophisto" .. (type(has) == "string" and " |cff9d8fa8" .. has .. "|r" or ""), 1, 0.82, 0.4)
  end
end

GameTooltip:HookScript("OnTooltipSetUnit", function(self) BN.Safe(OnUnit, self) end)
