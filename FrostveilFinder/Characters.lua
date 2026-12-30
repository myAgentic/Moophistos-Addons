-- All of your characters together: who has opened which Gift and Present, how far your account is, and where some are left.
--
-- Each one opens once per account, and the bonus counts for the whole account, so what one character has opened is off the list for all of them. Whether
-- that goes for both realms of Ebonhold, too, nobody has said. Whoever plays on two finds a button for it, and it changes by itself when somebody opens a
-- Gift that a character on the other realm has opened before.

local _, FF = ...
local CreateFrame = MooSize.Frame

local floor, max, min = math.floor, math.max, math.min
local format = string.format

local ALL = { g = 605, p = 485 }        -- how many there are, says Ebonhold's changelog
local PEOPLE, ZONES = 6, 8              -- lines on the page
local GREY, GOLD = "|cff8a8a8a", "|cffffd200"
local REMIND = 25                       -- finds that aren't on the disk yet, then a line in chat
local KEPT = { account = "all realms", realm = "this realm" }
local NEXT = { account = "realm", realm = "account" }

local db
local me, realm                         -- "Mooderous-Rogue-Lite (Live)", and the realm
local mine                              -- what this character has opened: key -> when
local owner = {}                        -- key -> who has opened it first
local unsaved = 0                       -- finds since the game has last written down anything
local page

local function Name(id)
  local one = db.own[id]

  return one and one.name or id
end

-- Has your account opened it? 0 means that it's off the list, because nothing is there.
function FF.Done(key)
  local done = db.done[key]

  if not done or done == 0 or db.kept == "account" then
    return done
  end

  -- nobody knows who opened the ones from before 2.1, so they count for all
  if not owner[key] or mine[key] then
    return done
  end

  for _, one in pairs(db.own) do
    if one.realm == realm and one.keys[key] then
      return done
    end
  end

  return nil
end

-- who has opened it, or nil when that was before anybody wrote it down
function FF.OpenedBy(key)
  return owner[key] and Name(owner[key]) or nil
end

-- This character has just opened one. sure: the game itself has said so.
function FF.Note(spot, sure)
  local first, key = owner[spot.key], spot.key

  -- already opened on the other realm: then each realm counts for itself. Presents lie close together, so only a Gift proves anything.
  if sure and spot.kind == "g" and first and db.kept == "account" and db.own[first] and db.own[first].realm ~= realm then
    db.kept = "realm"
    FF.Say("%s had opened this one on the other realm, so each realm counts for itself. The arrow and the map now show what's left here.", Name(first))
  end

  unsaved = unsaved + (mine[key] and 0 or 1)

  if sure and not mine[key] and unsaved % REMIND == 0 then
    FF.Say("%d finds of yours aren't saved yet, a crash would take them. The game only saves when you log out or reload. |cffffd200/fv save|r does it now.", unsaved)
  end

  mine[key] = mine[key] or time()
  owner[key] = first or me
end

-- The game writes down what an addon knows when you log out, and when the interface is loaded again. Not when it crashes.
function FF.Save()
  if InCombatLockdown() then
    FF.Say("not during a fight, it takes some seconds.")
  else
    ReloadUI()
  end
end

-- a mark by hand that was taken back
function FF.Unnote(key)
  mine[key] = nil

  if owner[key] == me then
    owner[key] = nil

    for id, one in pairs(db.own) do
      owner[key] = owner[key] or one.keys[key] and id or nil
    end
  end
end

-- one spot has taken the place of another, see Put in Core.lua
function FF.Rekey(old, new)
  for _, one in pairs(db.own) do
    one.keys[new], one.keys[old] = one.keys[old] or one.keys[new], nil
  end

  owner[new], owner[old] = owner[old] or owner[new], nil
end

-- How far you are: { g, p } opened by the whole account, and how many there are of each
function FF.Progress()
  local opened = FF.CountOpened()
  local game = FF.Gifts()

  -- the game's own count is right even for those from before this addon, but it stops at 100
  return { g = max(opened.g, game or 0), p = opened.p }, ALL
end

-- Your characters: { name, class, g, p, last, here = is it this one }, the one with the most first, and how many are from before anybody wrote it down
function FF.People()
  local list, old = {}, { g = 0, p = 0 }

  for id, one in pairs(db.own) do
    local count = { g = 0, p = 0 }
    local last = 0

    for key, at in pairs(one.keys) do
      local spot = FF.SpotOf(key)

      if spot then
        count[spot.kind] = count[spot.kind] + 1
        last = max(last, at)
      end
    end

    list[#list + 1] = { name = one.name .. (one.realm ~= realm and " (other realm)" or ""), class = one.class, g = count.g, p = count.p, last = last, here = id == me }
  end

  for key, at in pairs(db.done) do
    local spot = at > 0 and not owner[key] and FF.SpotOf(key)

    if spot and not spot.radius then
      old[spot.kind] = old[spot.kind] + 1
    end
  end

  table.sort(list, function(a, b)
    if a.g + a.p ~= b.g + b.p then
      return a.g + a.p > b.g + b.p
    end

    return a.name < b.name
  end)

  return list, old
end

-- Where some are left: { zone, g, p, spot = the first of them }, the zone with the most Gifts first
function FF.LeftByZone()
  local byZone, list = {}, {}

  for _, spots in pairs(FF.spots) do
    for _, spot in ipairs(spots) do
      if not spot.radius and FF.Left(spot) then
        local one = byZone[spot.zone]

        if not one then
          one = { zone = spot.zone, g = 0, p = 0 }
          byZone[spot.zone], list[#list + 1] = one, one
        end

        one[spot.kind] = one[spot.kind] + 1

        -- a Gift is worth more to somebody who's looking than one of many Presents
        if not one.spot or one.spot.kind == "p" and spot.kind == "g" then
          one.spot = spot
        end
      end
    end
  end

  table.sort(list, function(a, b)
    if a.g ~= b.g then
      return a.g > b.g
    elseif a.p ~= b.p then
      return a.p > b.p
    end

    return a.zone[2] < b.zone[2]
  end)

  return list
end

-- those from before 2.1 belong to this character
function FF.ClaimOld()
  local count = 0

  for key, at in pairs(db.done) do
    if at > 0 and not owner[key] then
      mine[key], owner[key], count = at, me, count + 1
    end
  end

  FF.changed = FF.changed + 1
  FF.Say("%d finds now belong to %s.", count, UnitName("player"))
end

function FF.TwoRealms()
  for _, one in pairs(db.own) do
    if one.realm ~= realm then
      return true
    end
  end

  return false
end

function FF.SetKept(kept)
  db.kept = KEPT[kept] and kept or "account"
  FF.changed = FF.changed + 1
  FF.SetTarget(nil)
  FF.Tick()
end

-- "/fv finds": the page, and the same in chat, where it can be copied
function FF.FindsCommand()
  local opened, all = FF.Progress()
  local people, old = FF.People()

  FF.Say("all of your characters together: %d of %d Gifts, %d of %d Presents.", opened.g, all.g, opened.p, all.p)

  for _, one in ipairs(people) do
    if one.g + one.p > 0 then
      FF.Say("%s: %d Gifts, %d Presents.", one.name, one.g, one.p)
    end
  end

  if old.g + old.p > 0 then
    FF.Say("%d Gifts and %d Presents are from before 2.1, nobody wrote down who that was.", old.g, old.p)
  end

  FF.OpenPage("mine")
end

function FF.StartCharacters()
  db = FF.db
  db.own = type(db.own) == "table" and db.own or {}
  db.kept = KEPT[db.kept] and db.kept or "account"
  realm = GetRealmName() or "?"
  me = UnitName("player") .. "-" .. realm

  for id, one in pairs(db.own) do
    if type(one) ~= "table" or type(one.keys) ~= "table" or type(one.name) ~= "string" then
      db.own[id] = nil
    end
  end

  db.own[me] = db.own[me] or { name = UnitName("player"), realm = realm, keys = {} }
  db.own[me].class = select(2, UnitClass("player"))
  mine = db.own[me].keys

  local first = {}

  for id, one in pairs(db.own) do
    for key, at in pairs(one.keys) do
      if not first[key] or at < first[key] then
        first[key], owner[key] = at, id
      end
    end
  end
end

-- The page My finds

local function Bar(parent, y, width, r, g, b)
  local bar = CreateFrame("Frame", nil, parent)

  bar:SetPoint("TOPLEFT", FF.ui.PAD, y)
  bar:SetWidth(width)
  bar:SetHeight(7)
  bar.back = bar:CreateTexture(nil, "BACKGROUND")
  bar.back:SetTexture(0, 0, 0, 0.7)
  bar.back:SetAllPoints()
  bar.part = bar:CreateTexture(nil, "ARTWORK")
  bar.part:SetTexture(r, g, b, 0.95)
  bar.part:SetPoint("TOPLEFT", 1, -1)
  bar.part:SetHeight(5)
  bar.wide = width - 2

  function bar:Set(part)
    if part > 0 then
      self.part:SetWidth(max(1, self.wide * min(1, part)))
      self.part:Show()
    else
      self.part:Hide()
    end
  end

  return bar
end

-- a line with a name and three columns
local function Line(parent, y, onClick)
  local ui = FF.ui
  local line = CreateFrame("Button", nil, parent)

  line:SetPoint("TOPLEFT", ui.PAD, y)
  line:SetWidth(ui.INNER)
  line:SetHeight(ui.ROW)
  line.name = ui.Text(line, "GameFontHighlightSmall", 0, -1, 150)
  line.gifts = ui.Text(line, "GameFontHighlightSmall", 152, -1, 46, "RIGHT")
  line.presents = ui.Text(line, "GameFontHighlightSmall", 204, -1, 56, "RIGHT")
  line.last = ui.Text(line, "GameFontHighlightSmall", 266, -1, 74, "RIGHT")

  if onClick then
    local glow = line:CreateTexture(nil, "HIGHLIGHT")

    glow:SetTexture(0.45, 0.78, 0.95, 0.15)
    glow:SetAllPoints()
    line:SetScript("OnClick", function(self) onClick(self) end)
  end

  function line:Write(name, gifts, presents, last)
    self.name:SetText(name or "")
    self.gifts:SetText(gifts or "")
    self.presents:SetText(presents or "")
    self.last:SetText(last or "")
  end

  return line
end

local function Tip(frame, title, text)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(type(title) == "function" and title() or title)
    GameTooltip:AddLine(type(text) == "function" and text() or text, 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function FF.BuildMine(parent, y)
  local ui = FF.ui

  page = { people = {}, zones = {} }
  ui.Text(parent, "GameFontDisableSmall", ui.PAD, y, ui.INNER):SetText("All of your characters together")
  page.gifts = ui.Text(parent, "GameFontHighlightSmall", ui.PAD, y - 15, ui.INNER)
  page.giftBar = Bar(parent, y - 29, ui.INNER, 1, 0.33, 0.27)
  page.presents = ui.Text(parent, "GameFontHighlightSmall", ui.PAD, y - 42, ui.INNER)
  page.presentBar = Bar(parent, y - 56, ui.INNER, 0.27, 0.88, 0.4)
  page.bonus = ui.Text(parent, "GameFontDisableSmall", ui.PAD, y - 68, ui.INNER)

  y = y - 90
  page.head = Line(parent, y)
  page.head:Write(GREY .. "WHO FOUND WHAT|r", GREY .. "Gifts|r", GREY .. "Presents|r", GREY .. "Last one|r")

  for index = 1, PEOPLE do
    page.people[index] = Line(parent, y - 2 - index * ui.ROW)
  end

  y = y - 2 - (PEOPLE + 1) * ui.ROW - 8
  page.left = Line(parent, y)
  page.left:Write(GREY .. "WHERE SOME ARE LEFT|r", GREY .. "Gifts|r", GREY .. "Presents|r")

  for index = 1, ZONES do
    page.zones[index] = Line(parent, y - 2 - index * ui.ROW, function(self)
      if self.spot then
        FF.Choose(self.spot)
        FF.Refresh()
      elseif self.empty then
        FF.Reset()
        FF.Say("the places where nothing opened for you are back on your list.")
        FF.Tick()
        FF.Refresh()
      end
    end)
    Tip(page.zones[index], function()
      return page.zones[index].empty and "Show them again" or "Go there"
    end, function()
      return page.zones[index].empty and "You've been there, and nothing opened. Most likely your account had opened them before you had this addon. The arrow and the map leave them out.\n\nA click puts all of "
        .. "them back on your list." or "A click points the arrow at one of them. The ones that nobody has found yet aren't counted here."
    end)
  end

  y = y - 2 - (ZONES + 1) * ui.ROW - 10

  local HALF = (ui.INNER - 6) / 2

  page.low, page.half = y - 25, HALF
  page.claim = ui.Button("", ui.PAD, y, FF.ClaimOld, ui.INNER, parent)
  page.save = ui.Button("", ui.PAD, y - 25, FF.Save, ui.INNER, parent)
  page.kept = ui.Button("", ui.PAD, y - 25, function() FF.SetKept(NEXT[db.kept]) end, HALF, parent)
  Tip(page.save, "Save now", "The game only writes down what you've opened when you log out or reload. If it crashes, everything since then is gone.\n\nThis reloads the interface. It "
    .. "takes some seconds, and nothing else happens.")
  Tip(page.kept, "What counts as opened", "Each one opens once per account. You have characters on two realms, and nobody has said yet whether that goes for both of them together.")
  Tip(page.claim, "Finds from before 2.1", "Up to version 2.0 nobody wrote down which character it was. A click says that it was this one.")
  -- what the walkthrough points at
  parent.pieces = { bars = { parent, ui.PAD - 4, -58, ui.INNER + 8, 86 }, people = { page.head, unpack(page.people) }, zones = { page.left, unpack(page.zones) }, low = { page.save, page.kept, page.claim } }
end

function FF.RefreshMine()
  if not page then
    return
  end

  local opened, all = FF.Progress()
  local people, old = FF.People()
  local ends = FF.Bonus()

  page.gifts:SetText(format("%s%d|r of %d Gifts%s", GOLD, opened.g, all.g, opened.g < 100 and format(", %d more for the title", 100 - opened.g) or ""))
  page.presents:SetText(format("%s%d|r of %d Presents", GOLD, opened.p, all.p))
  page.giftBar:Set(opened.g / all.g)
  page.presentBar:Set(opened.p / all.p)
  page.bonus:SetText(ends and format("Each one adds 10%% Soul Ashes for all of them. It lasts %s more.", ends >= 86400 and format("%d days", floor(ends / 86400)) or format("%d hours", floor(ends
    / 3600))) or "Each one adds 10% Soul Ashes for all of them, for 7 days.")

  -- the ones without a name are a line of their own
  if old.g + old.p > 0 then
    people[min(#people + 1, PEOPLE)] = { name = "before 2.1", g = old.g, p = old.p, last = 0, old = true }
  end

  for index, line in ipairs(page.people) do
    local one = people[index]
    local color = one and RAID_CLASS_COLORS[one.class or ""]

    if one then
      line:Write((color and format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255) or GREY) .. one.name .. "|r", one.g, one.p, one.last > 0 and date("%b %d", one.last) or "")
    else
      line:Write()
    end
  end

  local zones = FF.LeftByZone()
  local gifts, presents = FF.Empty()
  -- the places where nothing opened for you have the line after the last zone
  local room = gifts + presents > 0 and ZONES - 1 or ZONES
  local last = room < ZONES and min(#zones, room) + 1 or 0

  for index, line in ipairs(page.zones) do
    local one = index <= room and zones[index] or nil

    line.spot, line.empty = one and one.spot or nil, index == last

    if one then
      line:Write(one.zone[2], one.g > 0 and one.g or GREY .. "0|r", one.p > 0 and one.p or GREY .. "0|r", index == room and #zones > room and GREY .. format("and %d more|r", #zones - room) or "")
    elseif index == last then
      line:Write(GREY .. "nothing opened for you|r", gifts > 0 and gifts or GREY .. "0|r", presents > 0 and presents or GREY .. "0|r", GOLD .. "show again|r")
    else
      line:Write(index == 1 and GREY .. "nothing left that anybody has found|r" or nil)
    end
  end

  local two = FF.TwoRealms()

  page.kept:SetText("Counts for: " .. KEPT[db.kept])
  page.save:SetText(unsaved == 0 and "Everything is saved" or format("Save %d %s now", unsaved, unsaved == 1 and "find" or "finds"))
  page.save:SetWidth(two and page.half or FF.ui.INNER)
  page.save:ClearAllPoints()
  page.save:SetPoint("TOPLEFT", two and FF.ui.PAD + FF.ui.INNER - page.half or FF.ui.PAD, page.low)

  if two then
    page.kept:Show()
  else
    page.kept:Hide()
  end

  if unsaved > 0 then
    page.save:Enable()
  else
    page.save:Disable()
  end

  if old.g + old.p > 0 then
    page.claim:SetText(format("The %d from before 2.1 were %s's", old.g + old.p, UnitName("player")))
    page.claim:Show()
  else
    page.claim:Hide()
  end
end
