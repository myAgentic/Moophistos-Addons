-- The two gryphons at the ends of the game's action bar: gone by themselves, and a tick in the settings brings them back. When another addon has replaced the whole bar, there's nothing to do here.

local _, BN = ...

local NAMES = { "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap" }
local gone = false                      -- is it this addon that has hidden them?

function BN.Gryphons()
  local away = BN.opt.nogryphons and true or false

  -- somebody else can have hidden them, and that stays as it is
  if away == gone then
    return
  end

  gone = away

  for _, name in ipairs(NAMES) do
    local art = _G[name]

    if type(art) == "table" and art.Hide then
      if away then
        art:Hide()
      else
        art:Show()
      end
    end
  end
end

BN.Start(BN.Gryphons)
