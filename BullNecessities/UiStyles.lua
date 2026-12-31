-- The layouts that MooUI comes with: one for melee, one for casters and one for ranged classes. Where something stands is counted from a side, a corner or the middle of the screen, as if every screen were
-- 768 high, so it looks the same on all of them, and a wider one only has more room at its sides.
--
-- What they have in common: whatever you look at in a fight is around the middle, below your character, and it's at the same place in all three, so nobody has to look for it again on another character. The
-- bars are in the middle at the bottom. The left corner stays free for the chat. What nobody needs all the time, like the game's menu and the two bars at the right, hides until the mouse is there.
--
-- Ebonhold's window for the run is at the upper right (250 x 150, 90 from the side and 200 from the top), and its list for a dungeon below that. So the bosses and the effects on your target stay left of them.

local _, BN = ...

local My = BN.MooUI
local TOPLEFT, TOP, TOPRIGHT, LEFT, CENTER, RIGHT, BOTTOMLEFT, BOTTOM, BOTTOMRIGHT = 1, 2, 3, 4, 5, 6, 7, 8, 9
local TWO, ONE = 1, 5                   -- in how many rows: two times six, and all of them below each other

-- each piece: { from where, how far to the right, how far up, its size in percent }

local function With(at)
  local all = {
    player = { CENTER, -244, -176 }, target = { CENTER, 244, -176 }, targetcast = { CENTER, 244, -214 }, effects = { CENTER, 226, -25 }, procs = { CENTER, -207, -90 },
    focus = { CENTER, -441, -106 }, focuscast = { CENTER, -441, -129 }, pet = { CENTER, -441, -183 }, tot = { CENTER, 441, -183, off = true },
    line = { BOTTOM, 0, 3 }, xp = { BOTTOM, 0, 27 }, bar1 = { BOTTOM, 0, 38 }, bar2 = { BOTTOM, 0, 75 }, bar3 = { BOTTOM, 340, 38, rows = TWO },
    bar4 = { RIGHT, -4, -20, rows = ONE, fade = true }, bar5 = { RIGHT, -41, -20, rows = ONE, fade = true },
    petbar = { BOTTOM, -77, 114 }, stance = { BOTTOM, 374, 114 }, menu = { BOTTOMRIGHT, -4, 4, 70, fade = true },
    party = { LEFT, 14, 96 }, boss = { RIGHT, -350, 130 },
  }

  for id, one in pairs(at) do
    all[id] = one
  end

  return all
end

My.STYLE = {
  -- close to your character: you look at your points, the next swing and what your target casts
  melee = { title = "Melee", health = "class", texts = "short", line = "tbaolf",
    tip = "For warriors, rogues, death knights, paladins, and shamans and druids who fight with a weapon. Combo points or runes and your next swing are right below your character, and what your target casts is big enough to stop it in time.",
    at = With({ points = { CENTER, 0, -141 }, swing = { CENTER, 0, -154 }, cast = { CENTER, 0, -176, 85 } }) },
  -- a bigger cast bar in the middle
  caster = { title = "Caster", health = "class", texts = "short", line = "tbaolf",
    tip = "For mages, priests, warlocks, and shamans and druids who cast. A big cast bar in the middle says when you can press the next spell, and next to it you see how long everything that you have going on your target still lasts.",
    at = With({ cast = { CENTER, 0, -126, 115 }, points = { CENTER, 0, -182 }, swing = { CENTER, 0, -200, off = true } }) },
  -- the next shot in the middle, and a pet's frame that one can see
  ranged = { title = "Ranged", health = "class", texts = "short", line = "tbaolf",
    tip = "For hunters, and for everybody else who shoots. The next automatic shot is in the middle, your pet has a bigger frame right below yours, and your short buffs are close to your character.",
    at = With({ cast = { CENTER, 0, -126 }, swing = { CENTER, 0, -150, 120 }, pet = { CENTER, -287, -216, 125 }, points = { CENTER, 0, -200, off = true } }) },
}
