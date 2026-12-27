-- Skills: which ones to press against a boss, and which against many at once. When whoever plays a build has shared that, it's what they really press, see
-- Feats.lua. For all other builds it's a suggestion: what the class usually does with these talents, and what its Echoes and glyphs make stronger goes
-- further up.

local _, BN = ...

local find, format, gmatch = string.find, string.format, string.gmatch

local SHOWN = 8                         -- skills in a list
local LIFT = 2                          -- so many places an Echo or a glyph for a skill moves it up
local MOST = 3                          -- and more than so many of them don't count

local Skills = {}

BN.Skills = Skills

-- class -> its three trees: against a boss, against many
local USUAL = {
  WARRIOR = { { "Rend;Mortal Strike;Overpower;Execute;Bladestorm;Slam;Heroic Strike", "Sweeping Strikes;Bladestorm;Cleave;Whirlwind;Thunder Clap;Rend;Mortal Strike" },
    { "Bloodthirst;Whirlwind;Slam;Execute;Death Wish;Recklessness;Heroic Strike", "Whirlwind;Cleave;Bloodthirst;Death Wish;Thunder Clap;Execute" },
    { "Shield Slam;Revenge;Devastate;Shockwave;Thunder Clap;Shield Block;Demoralizing Shout;Heroic Strike", "Thunder Clap;Shockwave;Cleave;Revenge;Shield Slam;Demoralizing Shout" } },
  PALADIN = { { "Holy Shock;Judgement of Light;Beacon of Light;Sacred Shield;Holy Light;Flash of Light;Divine Plea", "Consecration;Holy Wrath;Holy Shock;Exorcism;Judgement of Light" },
    { "Shield of Righteousness;Hammer of the Righteous;Holy Shield;Judgement of Wisdom;Consecration;Avenger's Shield;Divine Plea", "Avenger's Shield;Consecration;Hammer of the Righteous;Holy Shield;Holy Wrath;Shield of Righteousness" },
    { "Judgement of Wisdom;Crusader Strike;Divine Storm;Hammer of Wrath;Exorcism;Consecration;Avenging Wrath", "Divine Storm;Consecration;Holy Wrath;Crusader Strike;Judgement of Light;Exorcism" } },
  HUNTER = { { "Hunter's Mark;Serpent Sting;Kill Command;Bestial Wrath;Kill Shot;Arcane Shot;Steady Shot;Rapid Fire", "Volley;Multi-Shot;Explosive Trap;Bestial Wrath;Kill Command;Arcane Shot" },
    { "Hunter's Mark;Serpent Sting;Chimera Shot;Kill Shot;Aimed Shot;Arcane Shot;Steady Shot;Rapid Fire", "Volley;Multi-Shot;Explosive Trap;Aimed Shot;Chimera Shot" },
    { "Hunter's Mark;Explosive Shot;Black Arrow;Kill Shot;Serpent Sting;Aimed Shot;Steady Shot;Rapid Fire", "Explosive Trap;Volley;Multi-Shot;Explosive Shot;Serpent Sting" } },
  ROGUE = { { "Hunger For Blood;Slice and Dice;Mutilate;Envenom;Rupture;Cold Blood;Vanish", "Fan of Knives;Slice and Dice;Mutilate;Envenom" },
    { "Slice and Dice;Rupture;Sinister Strike;Eviscerate;Adrenaline Rush;Killing Spree;Blade Flurry", "Blade Flurry;Fan of Knives;Killing Spree;Slice and Dice;Sinister Strike;Adrenaline Rush" },
    { "Shadow Dance;Ambush;Slice and Dice;Hemorrhage;Rupture;Eviscerate;Premeditation", "Fan of Knives;Shadowstep;Hemorrhage;Slice and Dice;Eviscerate" } },
  PRIEST = { { "Power Word: Shield;Penance;Prayer of Mending;Power Infusion;Holy Fire;Smite;Flash Heal;Pain Suppression", "Holy Nova;Penance;Mind Sear;Shadow Word: Pain;Smite;Power Word: Shield" },
    { "Circle of Healing;Prayer of Mending;Renew;Guardian Spirit;Flash Heal;Greater Heal;Prayer of Healing", "Holy Nova;Holy Fire;Mind Sear;Shadow Word: Pain;Smite;Renew" },
    { "Vampiric Touch;Devouring Plague;Shadow Word: Pain;Mind Blast;Mind Flay;Shadow Word: Death;Shadowfiend", "Mind Sear;Shadow Word: Pain;Vampiric Touch;Devouring Plague;Shadow Word: Death" } },
  DEATHKNIGHT = { { "Icy Touch;Plague Strike;Death Strike;Heart Strike;Death Coil;Dancing Rune Weapon;Vampiric Blood", "Death and Decay;Icy Touch;Plague Strike;Pestilence;Heart Strike;Blood Boil;Death Strike" },
    { "Icy Touch;Plague Strike;Obliterate;Frost Strike;Howling Blast;Blood Strike;Unbreakable Armor", "Howling Blast;Death and Decay;Pestilence;Obliterate;Frost Strike;Blood Boil" },
    { "Icy Touch;Plague Strike;Scourge Strike;Blood Strike;Death Coil;Summon Gargoyle;Army of the Dead", "Death and Decay;Icy Touch;Plague Strike;Pestilence;Corpse Explosion;Blood Boil;Scourge Strike" } },
  SHAMAN = { { "Flame Shock;Lava Burst;Chain Lightning;Lightning Bolt;Elemental Mastery;Totem of Wrath;Fire Elemental Totem", "Chain Lightning;Fire Nova;Magma Totem;Thunderstorm;Flame Shock;Lava Burst" },
    { "Stormstrike;Flame Shock;Lightning Bolt;Earth Shock;Lava Lash;Fire Nova;Feral Spirit;Shamanistic Rage", "Magma Totem;Fire Nova;Chain Lightning;Stormstrike;Lava Lash;Feral Spirit" },
    { "Riptide;Earth Shield;Chain Heal;Healing Wave;Lesser Healing Wave;Nature's Swiftness;Mana Tide Totem", "Chain Lightning;Fire Nova;Magma Totem;Flame Shock;Lava Burst;Riptide" } },
  MAGE = { { "Arcane Blast;Arcane Missiles;Arcane Barrage;Arcane Power;Icy Veins;Presence of Mind;Mirror Image;Evocation", "Arcane Explosion;Flamestrike;Blizzard;Arcane Barrage;Cone of Cold" },
    { "Living Bomb;Scorch;Pyroblast;Fireball;Fire Blast;Combustion;Mirror Image", "Flamestrike;Living Bomb;Blast Wave;Dragon's Breath;Blizzard;Fire Blast" },
    { "Frostbolt;Deep Freeze;Ice Lance;Frostfire Bolt;Icy Veins;Summon Water Elemental;Cold Snap;Mirror Image", "Blizzard;Cone of Cold;Frost Nova;Ice Lance;Flamestrike;Ice Barrier" } },
  WARLOCK = { { "Haunt;Unstable Affliction;Corruption;Curse of Agony;Drain Soul;Shadow Bolt;Life Tap", "Seed of Corruption;Corruption;Curse of Agony;Haunt;Drain Life;Howl of Terror" },
    { "Metamorphosis;Immolate;Corruption;Curse of Doom;Soul Fire;Shadow Bolt;Incinerate;Life Tap", "Metamorphosis;Immolation Aura;Shadow Cleave;Seed of Corruption;Hellfire;Corruption" },
    { "Immolate;Conflagrate;Chaos Bolt;Incinerate;Curse of Doom;Soul Fire;Life Tap", "Rain of Fire;Shadowfury;Seed of Corruption;Shadowflame;Hellfire;Conflagrate" } },
  DRUID = { { "Faerie Fire;Moonfire;Insect Swarm;Starfall;Starfire;Wrath;Force of Nature", "Starfall;Hurricane;Typhoon;Moonfire;Insect Swarm" },
    { "Savage Roar;Mangle (Cat);Rake;Rip;Shred;Tiger's Fury;Berserk;Ferocious Bite", "Swipe (Cat);Swipe (Bear);Savage Roar;Berserk;Mangle (Bear);Lacerate" },
    { "Rejuvenation;Wild Growth;Swiftmend;Lifebloom;Nourish;Regrowth;Tranquility", "Hurricane;Moonfire;Insect Swarm;Rejuvenation;Wild Growth" } },
}
-- the tree that somebody with this role most likely has, as long as nothing is known about the talents
local LIKELY = { WARRIOR = { melee = 2, tank = 3 }, PALADIN = { melee = 3, tank = 2, healer = 1, caster = 1 }, HUNTER = { ranged = 2, melee = 3 }, ROGUE = { melee = 2 }, PRIEST = { caster = 3, healer = 2 },
  DEATHKNIGHT = { melee = 2, tank = 1 }, SHAMAN = { caster = 1, melee = 2, healer = 3 }, MAGE = { caster = 3 }, WARLOCK = { caster = 1 }, DRUID = { caster = 1, melee = 2, tank = 2, healer = 3 } }

-- which of the three trees a build is about, and whether that's from its talents
local function TreeOf(build)
  local points, best = {}, nil

  for number in gmatch(build.talents and BN.Talents.Short(build.talents) or "", "%d+") do
    points[#points + 1] = tonumber(number)
  end

  for tree = 1, #points do
    best = points[tree] > 0 and (not best or points[tree] > points[best]) and tree or best
  end

  return best or (LIKELY[build.class] or {})[build.role or ""] or 1, best ~= nil
end

-- The skills of the tree that people with this role usually play, and those that only the other two trees have
function Skills.Words(class, role)
  local lists, tree = USUAL[class] or {}, (LIKELY[class] or {})[role or ""] or 1
  local mine, others, has = {}, {}, {}

  for round = 1, 2 do
    for number, both in ipairs(lists) do
      if (number == tree) == (round == 1) then
        for name in gmatch(both[1] .. ";" .. both[2], "[^;]+") do
          if not has[name] then
            has[name] = true
            table.insert(round == 1 and mine or others, name)
          end
        end
      end
    end
  end

  return mine, others
end

-- name -> how many of the build's Echoes and glyphs are about this skill
local function Boosts(build, names)
  local boosts, texts = {}, {}

  for _, wish in ipairs(build.echoes) do
    local echo = BN.Echoes.Echo(wish.g, build.class)

    texts[#texts + 1] = echo and (echo.text or BN.SpellText(echo.ids[echo.best])) or nil
  end

  for _, spell in ipairs(build.glyphs or {}) do
    texts[#texts + 1] = spell > 0 and BN.Glyphs.Name(spell) or nil
  end

  for _, name in ipairs(names) do
    for _, text in ipairs(texts) do
      if find(text, name, 1, true) then
        boosts[name] = (boosts[name] or 0) + 1
      end
    end
  end

  return boosts
end

-- how: 1 against a boss, 2 against many. Returns { { name, icon, id, known = you have it, boosts }, ... } and the number of the tree.
function Skills.Suggest(build, how)
  local tree, sure = TreeOf(build)
  local lists = USUAL[build.class]
  local names, list = {}, {}

  if not lists then
    return list, tree, sure
  end

  for name in gmatch(lists[tree][how], "[^;]+") do
    names[#names + 1] = name
  end

  local boosts = Boosts(build, names)

  for place, name in ipairs(names) do
    local known, _, icon = GetSpellInfo(name)
    local count = math.min(MOST, boosts[name] or 0)

    list[place] = { name = name, icon = icon, known = build.class == BN.class and known ~= nil, boosts = boosts[name] or 0, order = place - count * LIFT }
  end

  table.sort(list, function(a, b)
    if a.order ~= b.order then
      return a.order < b.order
    end

    return a.name < b.name
  end)

  return list, tree, sure
end

-- What somebody really presses, out of what they've shared: { { id, name, icon, part = how much of all casts, in percent }, ... }, or nil
function Skills.Real(casts)
  local list, all = {}, 0

  for _, one in ipairs(casts or {}) do
    all = all + one[2]
  end

  for _, one in ipairs(casts or {}) do
    local name, _, icon = GetSpellInfo(one[1])

    if name and #list < SHOWN then
      list[#list + 1] = { id = one[1], name = name, icon = icon, part = math.floor(one[2] / all * 100 + 0.5) }
    end
  end

  return list[1] and list or nil
end

-- the words above a list
function Skills.Tree(build)
  local tree, sure = TreeOf(build)

  return build.class == BN.class and (BN.Talents.Trees()[tree] or {}).name or nil, sure
end
