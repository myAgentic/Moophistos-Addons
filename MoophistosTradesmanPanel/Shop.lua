-- What Ebonhold's website sells for Donation Points, read from the shop for the realm Fresh I on December 25, 2026. Everything in there can
-- be traded in the game until somebody uses it.

local _, TP = ...

local ceil, floor, max = math.ceil, math.floor, math.max
local format, gmatch, gsub, lower, match = string.format, string.gmatch, string.gsub, string.lower, string.match

local SHOP = "https://www.project-ebonhold.com/shop/fresh-1"
local MOST = 99                         -- pieces of one thing in an order

TP.SHOP_DATE = "December 25, 2026"
TP.GOODS_MOST = MOST
TP.GOODS_KINDS = { { "belt", "Toolbelt" }, { "mount", "Riding" }, { "job", "Professions" }, { "bag", "Bags and banks" },
  { "travel", "Travel" }, { "other", "Other" } }

local ACCOUNT, REALMS, ONE, GUILD = "your whole account", "your account, on all realms", "one character", "the guild of whoever uses it"
local ICONS = { belt = "INV_Misc_Book_09", mount = "Ability_Mount_RidingHorse", job = "INV_Scroll_03", bag = "INV_Misc_Bag_10",
  travel = "INV_Misc_Map_01", other = "INV_Potion_54" }

-- the number of its page in the shop, the item's number, name, price in DP, kind, who gets it, and what to know about it
local LIST = {
  { 27, 600629, "Book: Bank", 25, "belt", REALMS, "Opens your bank from anywhere." },
  { 28, 600630, "Book: Mailbox", 25, "belt", REALMS, "Opens your mailbox from anywhere." },
  { 62, 600655, "Book: Auction House", 25, "belt", REALMS, "Opens the auction house from anywhere." },
  { 29, 600631, "Book: Vendor", 25, "belt", REALMS, "Opens a vendor from anywhere." },
  { 41, 600647, "Book: Callboard", 50, "belt", REALMS, "Opens the call board from anywhere." },
  { 30, 600632, "Book: Guild Bank", 25, "belt", REALMS, "Opens the guild bank from anywhere." },
  { 31, 600633, "Book: Scavenger's Eye", 25, "belt", REALMS, "Loots the corpses around you." },
  { 63, 600656, "Book: Portable Affix-Anvil", 25, "belt", REALMS },
  { 64, 600657, "Book: Portable Forge", 25, "belt", REALMS },
  { 24, 600626, "Tome of Grandmaster Riding", 20, "mount", ACCOUNT, "Needs Master Riding and its place in the skill tree." },
  { 34, 600635, "Tome of Master Riding", 15, "mount", ACCOUNT, "Needs Artisan Riding and its place in the skill tree." },
  { 25, 600627, "Tome of Legendary Riding", 50, "mount", ACCOUNT, "Needs Grandmaster Riding and its place in the skill tree." },
  { 33, 33225, "Reins of the Swift Spectral Tiger", 50, "mount", REALMS },
  { 17, 600619, "Scroll of Leatherworking Mastery", 25, "job", ONE },
  { 16, 600618, "Scroll of Tailoring Mastery", 25, "job", ONE },
  { 15, 600617, "Scroll of Blacksmithing Mastery", 25, "job", ONE },
  { 19, 600621, "Scroll of Jewelcrafting Mastery", 25, "job", ONE },
  { 18, 600620, "Scroll of Enchanting Mastery", 25, "job", ONE },
  { 13, 600615, "Scroll of Engineering Mastery", 25, "job", ONE },
  { 23, 600625, "Scroll of Inscription Mastery", 25, "job", ONE },
  { 14, 600616, "Scroll of Alchemy Mastery", 25, "job", ONE },
  { 21, 600623, "Scroll of Mining Mastery", 25, "job", ONE },
  { 20, 600622, "Scroll of Herbalism Mastery", 25, "job", ONE },
  { 22, 600624, "Scroll of Skinning Mastery", 25, "job", ONE },
  { 26, 600628, "Scroll of Cooking Mastery", 25, "job", ONE },
  { 35, 600645, "Scroll of Fishing Mastery", 25, "job", ONE },
  { 36, 600646, "Scroll of First Aid Mastery", 25, "job", ONE },
  { 12, 600614, "Seismic Excavation Charge X3B4", 25, "job", ONE, "Mines all of the ore around you." },
  { 32, 600634, "Herbalism Scissor X344", 25, "job", ONE, "Picks all of the herbs around you." },
  { 4, 600604, "Reinforced Satchel", 1, "bag", ONE, "22 slots." },
  { 5, 600605, "Deep Storage Bag", 10, "bag", ONE, "28 slots." },
  { 6, 600606, "Bottomless Pack", 35, "bag", ONE, "32 slots." },
  { 7, 600607, "Titanium Storage Bag", 50, "bag", ONE, "36 slots." },
  { 11, 600611, "Personal Bank Voucher", 10, "bag", ONE },
  { 65, 600658, "Extended Bank Voucher", 100, "bag", ONE },
  { 66, 600659, "Warband Bank Voucher", 100, "bag", ACCOUNT },
  { 10, 600610, "Guild Bank Voucher", 100, "bag", GUILD },
  { 40, 600636, "Atlas of Eastern Kingdoms", 25, "travel", ACCOUNT },
  { 39, 600637, "Atlas of Kalimdor", 25, "travel", ACCOUNT },
  { 38, 600638, "Atlas of Outland", 25, "travel", ACCOUNT },
  { 37, 600639, "Atlas of Northrend", 25, "travel", ACCOUNT },
  { 61, 600648, "Atlas of Dungeons & Raids", 25, "travel", ACCOUNT },
  { 8, 600608, "Experience Potion", 1, "other", ONE },
  { 51, 190225, "Coin of Forgotten Appearances x5", 5, "other", REALMS, "Five coins. The looks count for all realms, the coins don't." },
  { 2, 600602, "Customization Change Potion", 5, "other", ONE },
  { 3, 600603, "Race Change Potion", 15, "other", ONE },
  { 1, 600601, "Faction Change Potion", 30, "other", ONE },
}

local goods, byPage, byItem, byName = {}, {}, {}, {}

for index, one in ipairs(LIST) do
  local good = { page = one[1], item = one[2], name = one[3], dp = one[4], kind = one[5], whose = one[6], note = one[7], place = index,
    pieces = one[1] == 51 and 5 or 1 }

  good.jobs = one[5] == "job" and match(one[3], "^Scroll") and "Skill up to 450 for this profession. Recipes aren't included."
  good.tip = format("%s\n\n%d DP, for %s.%s%s", good.name, good.dp, good.whose, good.note and "\n" .. good.note or "", good.jobs and "\n"
    .. good.jobs or "")
  good.title = gsub(good.name, " x5$", "")
  goods[index], byPage[good.page], byItem[good.item], byName[lower(good.title)] = good, good, good, good
end

function TP.Good(page)
  return byPage[page]
end

-- By the link of an item. Its number is the one that the shop has, but should it be another one in the game, the name will do.
function TP.GoodFor(link)
  local id, name = match(link or "", "item:(%d+)"), match(link or "", "%[(.-)%]")

  return byItem[tonumber(id)] or name and byName[lower(name)] or nil
end

function TP.GoodIcon(good)
  return TP.Icon(good.item) or "Interface\\Icons\\" .. ICONS[good.kind]
end

-- kind: only those, nil: all. words: that are in the name.
function TP.Goods(kind, words)
  local list = {}

  for _, good in ipairs(goods) do
    if (not kind or good.kind == kind) and TP.HasWord(good.name, words) then
      list[#list + 1] = good
    end
  end

  return list
end

-- the shop, or the page of one thing in it
function TP.ShopLink(good)
  return good and format("%s/%d", SHOP, good.page) or SHOP
end

-- Some of these things as a short text: "31x1,29x2" is the page and how many. The other way round it's a table: page -> how many.

function TP.WriteGoods(items)
  local list = {}

  for _, good in ipairs(goods) do
    if (items[good.page] or 0) > 0 then
      list[#list + 1] = format("%dx%d", good.page, items[good.page])
    end
  end

  return table.concat(list, ",")
end

-- Returns the table, the DP it all costs and how many pieces it is. The last one is true when there's something that isn't in this list.
function TP.ReadGoods(text)
  local items, dp, pieces, strange = {}, 0, 0, false

  for page, count in gmatch(type(text) == "string" and text or "", "(%d+)x(%d+)") do
    local good = byPage[tonumber(page)]

    count = tonumber(count)

    if not good or count < 1 or count > MOST or items[good.page] then
      strange = true
    else
      items[good.page] = count
      dp, pieces = dp + good.dp * count, pieces + count
    end
  end

  return items, dp, pieces, strange
end

-- the first thing on a list of goods, or nil
function TP.FirstGood(items)
  for _, good in ipairs(goods) do
    if (items[good.page] or 0) > 0 then
      return good
    end
  end
end

-- All of it in words: "Book: Bank, Book: Mailbox x2". most: how many different things are named, the others are only counted. pictures: with
-- the picture of each thing, only for texts in a window, because chat and mail don't take them.
function TP.NameGoods(items, most, pictures)
  local list, more = {}, 0

  for _, good in ipairs(goods) do
    local count = items[good.page] or 0

    if count > 0 then
      if most and #list >= most then
        more = more + 1
      else
        list[#list + 1] = (pictures and format("|T%s:14|t ", TP.GoodIcon(good)) or "") .. good.name .. (count > 1 and " x" .. count or "")
      end
    end
  end

  return table.concat(list, ", ") .. (more > 0 and format(" and %d more", more) or "")
end

-- The same for the narrow columns of a list: as many names as there's room for, and how many more there are. "Book:" goes without saying there,
-- the picture shows it. room: in letters, a picture takes three. The first one is always named.
function TP.ShortGoods(items, room)
  local list, used, more = {}, 0, 0

  for _, good in ipairs(goods) do
    local count = items[good.page] or 0

    if count > 0 then
      local name = gsub(gsub(good.name, "^Book: ", ""), "^Scroll of ", "") .. (count > 1 and " x" .. count or "")

      used = used + #name + 3

      if #list > 0 and used > room then
        more = more + 1
      else
        list[#list + 1] = format("|T%s:14|t %s", TP.GoodIcon(good), name)
      end
    end
  end

  return table.concat(list, " ") .. (more > 0 and format(" +%d", more) or "")
end

-- What stays with somebody who uses it, by its page: bags that one can wear, and two tools. Only those can be bound. Everything else is used up, so
-- as long as it's in the bags it can be given away. Its tooltip may say something else, because these things belong to a whole account later on.
local STAYS = { [4] = true, [5] = true, [6] = true, [7] = true, [12] = true, [32] = true }

function TP.IsFree(good, bag, slot)
  return not STAYS[good.page] or not TP.Look(bag, slot).bound
end

-- How many of one thing are in the bags and can still be given away. The coins are sold five at a time.
local there, thereAt = {}, nil

function TP.InBags(good)
  if thereAt ~= TP.turn then
    there, thereAt = {}, TP.turn

    TP.EachItem(function(bag, slot, link, count)
      local one = TP.GoodFor(link)

      if one and TP.IsFree(one, bag, slot) then
        there[one.page] = (there[one.page] or 0) + count
      end
    end)
  end

  return floor((there[good.page] or 0) / good.pieces)
end

-- how many places in the trade window these things take. As long as the game hasn't told how many go into one stack, each one takes a place.
function TP.Places(items)
  local places = 0

  for _, good in ipairs(goods) do
    local count = (items[good.page] or 0) * good.pieces

    if count > 0 then
      places = places + ceil(count / max(1, select(8, GetItemInfo(good.item)) or 1))
    end
  end

  return places
end
