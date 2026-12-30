-- Relics: every raid boss of Ebonhold drops fragments, 40 of them form a relic, and with the Molten one jewelcrafters have made a legendary ring. What drops where is from Ebonhold's own journal, the way
-- to the ring is what players say who have it. Shown in the tooltips of the fragments, and as a tip on the page Professions.

local _, TP = ...

local UI = TP.UI
local format, max, min = string.format, math.max, math.min

local MOLTEN, NEED = 705100, 40
local EPIC = { 42642, 42643, 42644, 43582 }     -- the epic titanium rings of jewelcrafters
local MARKED = 1000000                          -- the stronger copies of an item have its number plus so many millions

-- fragment: the raids whose bosses drop it
local FROM = {
  [705100] = { "Molten Core" },
  [705102] = { "Naxxramas", "The Eye of Eternity", "The Obsidian Sanctum" },
  [705105] = { "Hyjal Summit", "Black Temple" },
  [705106] = { "Sunwell Plateau" },
  [705107] = { "Ulduar" },
  [705109] = { "Icecrown Citadel" },
  [705117] = { "Onyxia's Lair", "Zul'Aman" },
  [705118] = { "Zul'Gurub" },
  [705119] = { "Molten Core" },
}
local CHANCE = "40% on Normal, 60% from Torment I, 80% from IV, 90% from VIII, 100% from X"

local card

-- What's worth knowing about a fragment: where it drops, the chance, and how many you have in bags and bank. nil for everything else.
function TP.Fragment(id)
  local from = FROM[id]

  return from and { from = from, chance = CHANCE, have = GetItemCount(id, true) or 0, need = NEED, ring = id == MOLTEN } or nil
end

-- the epic ring that it takes, when you have one: its name
local function Ring()
  for _, id in ipairs(EPIC) do
    for step = 0, 4 do
      if (GetItemCount(id + step * MARKED, true) or 0) > 0 or IsEquippedItem(id + step * MARKED) then
        return GetItemInfo(id + step * MARKED) or "an epic titanium ring"
      end
    end
  end
end

-- { done, title, note }
local function Steps()
  local have, ring = GetItemCount(MOLTEN, true) or 0, Ring()

  return {
    { ring ~= nil, ring and format("You have it: %s", ring) or "Craft an epic titanium ring",
      "With Jewelcrafting: the Titanium Impact Band, Earthguard Ring, Spellshock Ring or Frostguard Ring. Or have somebody make you one." },
    { have >= NEED, format("Loot %d Molten Relic Fragments, you have %d", NEED, have),
      format("Every boss in Molten Core: %s. Once a week for each character.", CHANCE) },
    { false, "Form the Molten Relic", format("%d fragments make one.", NEED) },
    { false, "Upgrade the ring on the affix anvil", "The one that affixes are taken out and put on with. Pick the ring there, and the relic turns it into a legendary one." },
  }
end

local function Refresh()
  local have = min(NEED, GetItemCount(MOLTEN, true) or 0)

  for index, step in ipairs(Steps()) do
    local row = card.rows[index]

    row.tick:SetTexture(step[1] and "Interface\\RaidFrame\\ReadyCheck-Ready" or nil)
    row.number:SetText(step[1] and "" or index)
    row.title:SetText((step[1] and UI.GREEN or "|cffffd200") .. step[2] .. "|r")
    row.note:SetText(step[3])
  end

  card.bar:SetWidth(max(1, card.wide * have / NEED))
  UI.Show(card.bar, have > 0)
  card.count:SetText(format("%d of %d fragments", have, NEED))
end

function TP.ShowRing()
  if not card then
    card = UI.Popup("TradesmanPanelRing", 440, 326, "Tip: a legendary ring", nil, true)
    card.rows, card.wide = {}, 398
    UI.Label(card, "GameFontHighlightSmall", 20, -40, 400):SetText("Players have done it already, and this is how they say it goes:")

    for index = 1, 4 do
      local row, y = {}, -64 - (index - 1) * 50

      row.tick = UI.Icon(card, 20, y - 1, 14)
      row.number = UI.Label(card, "GameFontNormal", 20, y - 1, 16, "CENTER")
      row.title = UI.Label(card, "GameFontHighlight", 44, y, 376)
      row.title:SetHeight(14)
      row.note = UI.Label(card, "GameFontHighlightSmall", 44, y - 15, 376)
      row.note:SetHeight(30)
      row.note:SetJustifyV("TOP")
      row.note:SetTextColor(0.72, 0.68, 0.74)
      card.rows[index] = row
    end

    local back = card:CreateTexture(nil, "BORDER")

    back:SetTexture(0.2, 0.17, 0.22, 1)
    back:SetPoint("TOPLEFT", 20, -276)
    back:SetWidth(400)
    back:SetHeight(20)
    card.bar = card:CreateTexture(nil, "ARTWORK")
    card.bar:SetTexture(0.86, 0.36, 0.1, 1)
    card.bar:SetPoint("TOPLEFT", 21, -277)
    card.bar:SetHeight(18)
    card.count = UI.Label(card, "GameFontHighlightSmall", 20, -280, 400, "CENTER")
    card.count:SetHeight(12)
  end

  Refresh()
  card:Show()
end

TP.On("BAG_UPDATE", function()
  if card and card:IsShown() then
    Refresh()
  end
end)
