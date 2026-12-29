-- Item levels: which gear that binds when it's equipped is kept (Belt.lua), and which gear becomes dust instead of being sold. The game only lets you disenchant with a click of your own, one
-- piece with each. So the ones that are meant wait on the list "Disenchant", never go to a vendor, and after a fight the pointer has a button for the next one.
-- Scavenger's Eye can disenchant while it loots, but it only knows qualities and no item levels.

local _, BN = ...

local format, match = string.format, string.match

local SPELL = 13262                     -- Disenchant
local LOW, HIGH = 2, 4                  -- green and purple
local REST = 600                        -- seconds of quiet after a No
local LAZY = 3600                       -- the button at the pointer lets everything else go first
-- worn, but nothing that becomes dust
local NOT = { [""] = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_AMMO = true }
local WORDS = { [2] = "green", [3] = "up to blue", [4] = "up to purple" }

local Dust = {}

BN.Dust = Dust

local refused = {}                      -- the number of an item that can't be disenchanted, until you log out
local tried                             -- what the last click was for: { id, name, at = when you've clicked }
local clickedAt = -9999
local BEGINS = 1                        -- seconds until one can see that the server has begun with it
local quiet = -9999                     -- no button before that

-- is the item level of this thing in a range? high 0: without an end
function BN.InLevels(link, low, high)
  local level = select(4, GetItemInfo(link)) or 0

  return level >= (low or 0) and ((high or 0) == 0 or level <= high)
end

-- What the auto-sell list in Moophisto's Tradesman Panel says about an item: "sell", "dust" or nil. That's a wish of yours for just this one, so it goes before all ranges and rules here.
function BN.AutoOf(id)
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.Auto) == "function" and panel.Auto(id) or nil
end

-- what of that list waits in your bags for a click, the panel has sorted out what stays
local function Theirs()
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.AutoDust) == "function" and type(panel.DustMacro) == "function" and panel.AutoDust() or {}
end

-- do you have the skill for it?
function Dust.Can()
  local name = GetSpellInfo(SPELL)

  return name ~= nil and GetSpellInfo(name) ~= nil
end

function Dust.On()
  return BN.Does("dust") and Dust.Can()
end

-- how good it can be at most: green, blue or purple
function Dust.Quality()
  return WORDS[BN.opt.dustmost]
end

function Dust.NextQuality()
  BN.opt.dustmost = BN.opt.dustmost >= HIGH and LOW or BN.opt.dustmost + 1
  BN.Belt.KeepSaved()
  BN.Changed()
end

-- is it one of those? What's saved for something else has been sorted out before (Belt.lua).
function Dust.Wants(id, link)
  if refused[id] or not Dust.Can() then
    return false
  end

  local auto = BN.AutoOf(id)

  if auto or not BN.Does("dust") then
    return auto == "dust"
  end

  local _, _, quality, _, _, _, _, _, place = GetItemInfo(link)

  return quality ~= nil and quality >= LOW and quality <= BN.opt.dustmost and not NOT[place or ""] and BN.InLevels(link, BN.opt.dustlow, BN.opt.dusthigh)
end

-- All of them in your bags: first those from the auto-sell list, then the others, the lowest item level first: { bag, slot, id, link, name, icon, quality, count, level, theirs }
function Dust.List()
  local list = {}

  for bag = 0, Dust.On() and 4 or -1 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local id = tonumber(match(link or "", "item:(%d+)"))

      if id and BN.Belt.ReasonOf(id) == "dust" and not BN.AutoOf(id) and Dust.Wants(id, link) then
        local name, _, quality, level, _, _, _, _, _, icon = GetItemInfo(link)

        list[#list + 1] = { bag = bag, slot = slot, id = id, link = link, name = name, icon = icon, quality = quality, count = 1, level = level or 0 }
      end
    end
  end

  table.sort(list, function(a, b)
    if a.level ~= b.level then
      return a.level < b.level
    elseif a.bag ~= b.bag then
      return a.bag < b.bag
    end

    return a.slot < b.slot
  end)

  for index, one in ipairs(Theirs()) do
    table.insert(list, index, { bag = one.bag, slot = one.slot, id = one.id, link = one.link, name = one.name, icon = one.texture, quality = one.quality, count = 1, level = one.level or 0, theirs = true })
  end

  return list
end

-- the macro for your click on the button: the next one of them, or nil while the last one is still going on
function Dust.Macro()
  if UnitCastingInfo("player") or LootFrame and LootFrame:IsShown() or UnitAffectingCombat("player") or GetTime() - clickedAt < BEGINS then
    return nil
  end

  local one = Dust.List()[1]

  if not one then
    return nil
  elseif one.theirs then
    -- the panel also knows what to do when it can't be disenchanted
    tried = nil

    return _G.MoophistosTradesmanPanel.DustMacro()
  end

  tried = { id = one.id, name = one.name }

  return format("/cast %s\n/use %d %d", GetSpellInfo(SPELL), one.bag, one.slot)
end

-- You've clicked. The button can stay under the mouse, so when the mouse came is no measure for when the click was.
function Dust.Clicked()
  local panel = _G.MoophistosTradesmanPanel

  clickedAt = GetTime()

  if tried then
    tried.at = GetTime()
  elseif type(panel) == "table" and type(panel.DustClicked) == "function" then
    panel.DustClicked()
  end
end

local LATER = { "Ask later", "It comes back in ten minutes. What waits to be disenchanted is on the page Toolbelt, under Vendor." }

function Dust.No()
  quiet = GetTime() + REST
  BN.Say("I ask again in ten minutes. The list is on the page Toolbelt, under Vendor.")
end

-- the popup never comes again, until somebody ticks it on the page Toolbelt or in the settings
function Dust.Never()
  BN.opt.dustask = false
  BN.StopSoon("dust")
  BN.Say("That popup won't come any more. What waits to be disenchanted is on the page Toolbelt under Vendor, and there you can switch the popup on again.")
  BN.Changed()
end

-- the popup at the pointer: "Disenchant 3 things?"
local function Offer()
  local list = quiet <= GetTime() and BN.opt.dustask and BN.opt.strip and not UnitAffectingCombat("player") and Dust.List() or {}

  if not list[1] then
    BN.StopSoon("dust")
    return
  end

  local text = format("Disenchant %s?", BN.Plural(#list, "thing"))
  local why = format("%s, item level %d", list[1].name, list[1].level)

  if BN.HasSoon("dust") then
    BN.SoonText("dust", text, why)
  else
    BN.Soon({ key = "dust", click = true, lazy = LAZY, text = text, why = why, macro = Dust.Macro, clicked = Dust.Clicked, run = function() end, stop = Dust.No, later = LATER, never = Dust.Never })
  end
end

BN.On("UI_ERROR_MESSAGE", function(text)
  if tried and tried.at and GetTime() - tried.at < 4 and (text == SPELL_FAILED_CANT_BE_DISENCHANTED or text == SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL) then
    refused[tried.id] = true
    BN.Say(text == SPELL_FAILED_CANT_BE_DISENCHANTED and "%s can't be disenchanted, so your vendor rules count for it." or "Your Enchanting isn't high enough for %s, so your vendor rules count for it.",
      tried.name)
    tried = nil
    BN.Belt.KeepSaved()
    BN.Changed()
  end
end)

BN.Start(function()
  BN.Every(1.5, Offer)
end)
