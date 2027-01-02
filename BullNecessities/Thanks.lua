-- The people behind this: whose addons gave ideas, who helped, and everybody who wrote in the addon threads. The names are the ones they go by in Ebonhold's Discord.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor = math.ceil, math.floor

local HIGH = 19                         -- a line of names

-- { name, what came of it }
local INSPIRED = {
  { "Siphelis", "Showed how much an addon for Ebonhold can do." },
  { "Toxiso", "The new way to use professions, and testing Frostveil Finder from its first day." },
}
local HELPED = {
  { "Alandessa", "Goals for the skill tree, and cooldowns and prisms in Moophisto's Tradesman Panel." },
  { "Nedaa", "Letters with everything of the same name in one click, and a lot of testing." },
  { "Redox", "The guide for after level 80." },
}
local INSTALL = "Tried the very first version, and showed me what made installing it hard."
local LAG = "Found the lag in the first Frostveil Finder."
local EMPTY = "Found windows that came up empty."
local KIND = "Kind words that keep me going."
local WROTE = {
  { "Alcapwn", "Shared 108 finds with everybody." },
  { "Amber", INSTALL },
  { "AnnaBolika", "Shift-click in the normal chat, and instances that reset themselves." },
  { "Anonymous Bird", "Went through every page with the eyes of a new player, and wrote all of it down. Would rather stay unnamed." },
  { "Aslorem", KIND },
  { "Baraldir", "Choosing which modules are on, and whose windows open." },
  { "blaneo", "Much faster rolls, and better Echoes that come along on the way." },
  { "celo1989", "Found out that looted Gifts came back on the map." },
  { "chinesefarmr", "Raid lockouts of the whole account." },
  { "CrossParasite", KIND },
  { "Farnese", LAG },
  { "Flavee", "Tests everything first, and brings a long list of ideas each time." },
  { "Frawmise", LAG },
  { "Grim5000", "Found out why the settings came up empty, and wished for Soul Essence in the tooltip of Soul Shards." },
  { "Hendrik", "Sent improvements for the code on GitHub." },
  { "Horde", "Asked what everybody wanted to know about updates." },
  { "Idle Hands", "The button for the AddOns folder in EbonForge." },
  { "Japão", "Stratholme's Service Entrance is at the main gate." },
  { "jokysha", INSTALL },
  { "JustATextBox", "Possible and confirmed Gifts, and help for everybody in the thread." },
  { "l3x", INSTALL },
  { "lazra", "Settings that count for all characters." },
  { "Naoline", "Found the vendor window that was empty in French." },
  { "Nathalie", "The same Echoes as in the last run, and using only the modules you like." },
  { "Pimparoò", "Putting Ebonhold's Torment window away." },
  { "Qoo", "Loves the cow that watches the mouse." },
  { "Quarkpott", "Found Gifts that were marked in the wrong place." },
  { "Raezius", EMPTY },
  { "Revenge", "Taking back what was skipped by accident." },
  { "RoiNeko", "Selling by itself when the bags are full." },
  { "Sarah", "Found out that the gold of other characters was missing." },
  { "StankyPete", INSTALL },
  { "Stella", "Helped test the MooNet system." },
  { "stern", "Ebonhold's own windows next to mine." },
  { "Velbloud", INSTALL },
  { "Velicor", EMPTY },
  { "Wanderer", "The right mooment for ten new dungeons." },
  { "Weleri", "Found the walk to the wrong Utgarde." },
  { "YIX", KIND },
  { "z0rken0", "The guild's list of members who are away for long." },
}

-- a name that says what came of it when the mouse is over it
local function Name(parent, one, x, y, width)
  local spot = CreateFrame("Frame", nil, parent)

  spot:SetPoint("TOPLEFT", x, y)
  spot:SetWidth(width)
  spot:SetHeight(HIGH)
  spot:EnableMouse(true)
  spot.text = UI.Line(spot, "GameFontHighlight", 0, -2, width - 6)
  BN.Verbatim(spot.text, one[1])
  UI.Tip(spot, one[1], one[2])
  spot:SetScript("OnEnter", function(self)
    MooSkin.Ink(self.text, "goldink")
    self:tipped()
  end)
  spot:SetScript("OnLeave", function(self)
    MooSkin.Ink(self.text, "ink")
    GameTooltip:Hide()
  end)

  return spot
end

-- a box with so many names next to each other
local function Group(parent, title, x, y, width, across, list)
  local box = UI.Box(parent, x, y, width, 34 + ceil(#list / across) * HIGH, 0.72)
  local wide = floor((width - 14) / across)

  UI.Line(box, "GameFontNormal", 10, -8, width - 20):SetText(title)

  for index, one in ipairs(list) do
    Name(box, one, 10 + ((index - 1) % across) * wide, -26 - floor((index - 1) / across) * HIGH, wide)
  end

  return box
end

-- everything on the tab, in the frame that the settings page has for it
function BN.BuildThanks(part)
  UI.Moo(part, 22, 4, 0, 74)
  UI.Line(part, "GameFontNormalLarge", 88, -8, 540):SetText("Thank you!")

  local words = UI.Label(part, "GameFontHighlightSmall", 88, -30, 540)

  MooSkin.Ink(words, "soft")
  words:SetText("Most of what's in here is there because somebody asked for it or told me what was broken. Point at a name to see what came of it.")

  Group(part, "Inspiration", 4, -84, 262, 2, INSPIRED)
  Group(part, "Contributors", 272, -84, 376, 3, HELPED)
  Group(part, "Ideas, bug reports and kind words in the addon threads", 4, -145, 644, 5, WROTE)
end
