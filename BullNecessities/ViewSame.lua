-- "For all characters": which settings count for every character, and which ones this one has for itself. What's behind it is in Same.lua. A button in the settings opens it, and /bull characters.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Same = BN.UI, BN.Same
local concat = table.concat

local WIDE, TOP, ROW = 520, 72, 48
local RIM = 2                           -- around the two halves of a switch

-- One of two, side by side on one ground: the one that's picked lies on top of it. The same things as UI.Choice.
function BN.Track(parent, x, y, options, get, set, height)
  local track = CreateFrame("Frame", nil, parent)
  local wide = 2 * RIM - 3

  for _, option in ipairs(options) do
    wide = wide + option[3] + 3
  end

  track:SetPoint("TOPLEFT", x, y)
  track:SetWidth(wide)
  track:SetHeight(height)

  local back = MooSkin.Fill(UI.Soft(track), "card")

  if rawget(back, "Bend") then
    back:Bend(height)
  end

  local choice = UI.Choice(track, RIM, -1, options, get, set, height - 2)

  choice.track = track

  function choice:Refresh()
    for _, button in ipairs(self.buttons) do
      button:Look(get() == button.value and "tabon" or "tab")
    end
  end

  function choice:Show(on)
    UI.Show(track, on)
  end

  return choice
end

Same.Account({ "off", "always", "lookup", "fightlog", "fightsend", "chatall", "allown" })

Same.Group({ key = "options", title = "All settings", options = true, short = "Every tick, number and list",
  tip = "Every tick, number and list in the settings and on the pages. Which modules are on, and what you share with others, always counts for all characters." })
Same.Group({ key = "board", title = "Call board contracts", lists = { "off" }, short = "What you've ticked in Moo's Routes",
  tip = "The contracts that you've ticked or unticked on the page Moo's Routes." })
Same.Group({ key = "mats", title = "Disenchant, mill, prospect", lists = { "dusting", "grind" }, care = true, short = "What may be taken apart",
  tip = "What may be taken apart and what stays, where you've decided that yourself for a single thing." })
Same.Group({ key = "screen", title = "MooUI and its layout", lists = { "set" }, own = true, short = "Where your bars and frames are",
  home = function(person, make)
    return make and BN.Under(person, "mooui") or type(person.mooui) == "table" and person.mooui or nil
  end,
  tip = "A layout fits a class, so each character has its own until you choose \"All characters\" on the one whose layout you like. New characters begin with that one then." })

local window
local part = {}

local function Done()
  PlaySound("igMainMenuOptionCheckBoxOn")
  BN.Changed()
end

-- asks first when the game has to load its interface again for it
local function Choose(group, level)
  local key = group.key

  if level == Same.Level(key) then
    return
  elseif Same.Again(key, level) then
    UI.Ask({ false, "Take the other settings?" }, level == "all" and "This character has settings of its own. They stay here, and they're back when you choose \"Only this one\" again.\n\nThe game loads its interface again for that."
      or "This character had settings of its own before. They come back now.\n\nThe game loads its interface again for that.", "Yes, load it", function()
      Same.Set(key, level)
      ReloadUI()
    end, "Cancel")
  elseif key == "screen" and (level == "me" or Same.Shared(key)) then
    -- which layout comes, and whether MooUI is on with it, is only known once it's done
    UI.Ask({ false, level == "all" and "Take the layout of the others?" or "A layout of its own?" }, level == "all"
      and "This character gets the layout that you've chosen for all. Its own one stays here. When MooUI has to go on or off for that, the game loads its interface again."
      or "From now on, what you move with this character stays with it. When it had a layout before, that one comes back, and the game may load its interface again.", "Yes", function()
      Same.Set(key, level)
      BN.MooUI.Other()
      Done()
    end, "Cancel")
  else
    Same.Set(key, level)
    Done()
  end
end

local function Push()
  UI.Ask({ false, "The same for all characters?" }, BN.Speak("What %s has counts for all of your characters from now on: all settings, the contracts, and what may be taken apart. MooUI isn't meant, it has its own line.\n\n"
    .. "What another character had for itself isn't lost: choose \"Only this one\" there, and it's back.", BN.name) .. "\n\n" .. BN.Tongue("Their own settings are replaced."), "Yes, for all", function()
    Same.Push()
    BN.Say("All of your characters have the same settings now.")
    Done()
  end, "Cancel")
end

local function Draw()
  if not window or not window:IsShown() then
    return
  end

  for _, row in ipairs(part.rows) do
    row:Refresh()
  end
end

local function Build()
  local high = TOP + #Same.groups * ROW + 116

  window = UI.Popup("BullNecessitiesSame", WIDE, high)
  UI.Line(window, "GameFontNormalLarge", 16, -14, WIDE - 60):SetText("For all characters")
  UI.Tip(UI.Button(window, "x", WIDE - 36, -12, 22, function() window:Hide() end, "quiet", 22), "Close")

  local words = UI.Label(window, "GameFontHighlightSmall", 16, -38, WIDE - 32)

  MooSkin.Ink(words, "soft")
  words:SetText("What you set up once counts for every character. Here you choose what this one has for itself.")
  part.rows = {}

  for index, group in ipairs(Same.groups) do
    local y = -TOP - (index - 1) * ROW
    local back = CreateFrame("Frame", nil, window)

    back:SetPoint("TOPLEFT", 8, y)
    back:SetWidth(WIDE - 16)
    back:SetHeight(ROW)
    back:EnableMouse(true)
    UI.Under(back)
    UI.Line(back, "GameFontHighlight", 8, -8, 226):SetText(group.title)
    MooSkin.Ink(UI.Line(back, "GameFontHighlightSmall", 8, -26, 226), "soft"):SetText(group.short)
    UI.Tip(back, group.title, group.tip)
    part.rows[index] = BN.Track(back, WIDE - 24 - 247, -11, { { "all", "All characters", 120 }, { "me", "Only this one", 120 } }, function() return Same.Level(group.key) end, function(level) Choose(group, level) end, 26)
  end

  local y = -TOP - #Same.groups * ROW - 12
  local rest = UI.Label(window, "GameFontHighlightSmall", 16, y, WIDE - 32)

  rest:SetText("What you're doing right now, builds, kept Echoes and how far you are always belong to one character. The padlock for your gear does, too.")
  MooSkin.Ink(rest, "soft")
  rest.airy = true
  -- it does something to all of them, so it stands apart
  part.push = UI.Button(window, "", 16, y - 58, WIDE - 32, Push, "plain", 28)
  part.push:Words(BN.Speak("Use what %s has on all characters", BN.name))
end

function BN.ShowSame()
  if not window then
    Build()
  end

  window:Show()
  window:Raise()
  Draw()
end

BN.View(Draw)

-- once after the update, and only to whoever has a character that's different
BN.Start(function()
  local apart = Same.Apart()

  if apart[1] and not BN.me.saidsame then
    BN.me.saidsame = true

    local names = {}

    for index, group in ipairs(apart) do
      names[index] = BN.Tongue(group.title)
    end

    BN.After(12, function()
      BN.Say("Your settings count for all characters now. This one was set up differently, so it keeps its own: %s. /bull characters changes that.", concat(names, ", "))
    end)
  end
end)
