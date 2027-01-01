-- What a tooltip says about a thing of yours: is it protected, and why? Or is it only in the way? A player was tired of things that look like junk and that he might need later. So it says who asks for it: a
-- contract from the call board, something that's made out of it, a recipe, a quest, your build. And when nobody does, it says that, too.
--
-- What came by mail or from a vendor is there because somebody wants it, so no vendor gets it by itself, see Yours.lua. With Bull Necessities by Moophisto that addon puts it on Ebonhold's list of what's never sold.
-- Without it this one does.

local _, TP = ...

local max = math.max
local concat, sort = table.concat, table.sort
local format, gmatch, match = string.format, string.gmatch, string.match

local STEPS = 4                         -- so many steps from a material to what's worth making
local LINES = 4                         -- so many reasons at the most
local FRESH = 1                         -- seconds that an answer is good for, because a tooltip asks again and again

local CAME = { mail = "you've taken it out of your mail", vendor = "you've bought it from a vendor", back = "you've bought it back", trade = "you've got it in a trade" }
-- the reasons of Bull Necessities by Moophisto, see TP.Guard
local GUARDS = { better = "it's better than what you wear", affix = "it has an affix that you don't know yet", boe = "somebody else can still wear it, so you can sell it or give it away",
  dust = "it waits to be disenchanted", auction = "it brings a lot more at the auction house than a vendor pays", own = "it only exists on Ebonhold", protected = "you've protected it yourself" }

-- "Bolt of Linen Cloth", "Bolt of Linen Cloth and Lesser Wizard Oil", "Bolt of Linen Cloth and 3 more"
local function Names(names)
  return #names > 2 and format("%s and %d more", names[1], #names - 1) or concat(names, " and ")
end

-- What this character makes out of things: number of a material -> the names of the recipes that it's good for, over a few steps, too. Not those that are gray and lead to nothing.
local useful, usefulFrom

local function Useful()
  local recipes = TP.Recipes()

  if usefulFrom == recipes then
    return useful
  end

  useful, usefulFrom = {}, recipes

  local function Mark(recipe, name, deep, path)
    for _, part in ipairs(recipe.parts) do
      local id = part[1]
      local list = useful[id] or {}

      useful[id] = list

      if not list[name] then
        list[name], list[#list + 1] = true, name

        for _, maker in ipairs(deep > 1 and not path[id] and TP.MakersOf(id) or {}) do
          path[id] = true
          Mark(maker, name, deep - 1, path)
          path[id] = nil
        end
      end
    end
  end

  for _, recipe in ipairs(recipes) do
    if recipe.kind ~= "trivial" or recipe.item and TP.IsDaily(recipe.item) then
      Mark(recipe, recipe.name, STEPS, {})
    end
  end

  return useful
end

-- the same for your other characters, but only one step: number -> { who, name of the recipe, how many }
local others

local function Others()
  if others then
    return others
  end

  others = {}

  for who, person in pairs(TP.realm.people) do
    for _, known in pairs(person ~= TP.me and type(person) == "table" and type(person.crafts) == "table" and person.crafts or {}) do
      for _, text in pairs(type(known) == "table" and type(known.list) == "table" and known.list or {}) do
        local kind, parts, name = match(tostring(text), "^%d+|%d+|%d+|([^|]*)|([^|]*)|(.*)$")

        for id in gmatch(kind and kind ~= "trivial" and parts or "", "(%d+)%*") do
          local one = others[tonumber(id)]

          if not one then
            others[tonumber(id)] = { who = who, name = name, count = 1 }
          elseif one.who == who then
            one.count = one.count + 1
          end
        end
      end
    end
  end

  return others
end

local asked, askedFrom = {}, nil        -- name of a thing -> what your contracts and quests want of it right now

local function Asked(name, list)
  if askedFrom ~= TP.turn then
    asked, askedFrom = {}, TP.turn

    for _, item in ipairs((TP.QuestItems(true))) do
      asked[item.name] = item
    end
  end

  local item = asked[name]

  if item then
    list[#list + 1] = format("%s \"%s\" wants %d, you have %d", item.contract and "the contract" or "your quest", item.quests[1] and item.quests[1].title or "?", item.need, item.have + (item.coming or 0)
      + (item.stored or 0))
  end
end

-- Who asks for a thing, the most important first, as the end of a sentence: "the call board asks for it". Only what really needs it, not how it came here.
function TP.NeededFor(id, name)
  local list, uses = {}, TP.BoardUses(id)

  if not name then
    return list
  end

  Asked(name, list)

  if TP.IsDaily(id) then
    list[#list + 1] = "the call board's daily profession contracts ask for it"
  elseif TP.Amount(name, id) then
    list[#list + 1] = "contracts on the call board have asked for it"
  end

  if uses then
    local names = {}

    for index, item in ipairs(uses) do
      names[index] = TP.DailyName(item)
    end

    list[#list + 1] = format("%s %s made out of it, for the call board", Names(names), #names > 1 and "are" or "is")
  end

  local count = TP.QueueUses()[id]

  if count then
    list[#list + 1] = format("your queue on the page Professions needs %d", count)
  end

  if TP.Tracked(id) then
    list[#list + 1] = "you're farming it"
  end

  local mine, other = Useful()[id], Others()[id]

  if mine then
    list[#list + 1] = format("you make %s out of it", Names(mine))
  end

  if other then
    list[#list + 1] = format("%s makes %s out of it", other.who, other.count > 1 and format("%s and %d more", other.name, other.count - 1) or other.name)
  end

  return list
end

local kinds                             -- what the game calls weapons, armor and trade goods here

local function Kind(id)
  if not kinds then
    local weapon, armor, _, _, _, goods = GetAuctionItemClasses()

    kinds = { [weapon or "Weapon"] = "gear", [armor or "Armor"] = "gear", [goods or "Trade Goods"] = "goods" }
  end

  return kinds[select(6, GetItemInfo(id)) or ""]
end

local needed, neededFrom = {}, nil

-- Does something need this material? nil when nobody can say that yet, because the recipes of this character haven't been read. For Bull Necessities by Moophisto, which can let the others go.
local function IsNeeded(id)
  local name = GetItemInfo(id)

  if not name or not TP.realm then
    return nil
  elseif TP.NeededFor(id, name)[1] or TP.IsWished(id) then
    return true
  end

  for _, trade in ipairs(TP.Trades()) do
    if not trade.seen then
      return nil
    end
  end

  return false
end

function TP.IsNeeded(id)
  if neededFrom ~= TP.turn then
    needed, neededFrom = {}, TP.turn
  end

  if needed[id] == nil then
    needed[id] = { IsNeeded(id) }
  end

  return needed[id][1]
end

-- Does Ebonhold's own vendor take it with the junk? "auto" when that happens by itself, "click" when it waits for one.
local sells, sellsAt = {}, -99

local function Sells(id)
  local scrap, suite = _G.ScrapService, _G.BullNecessities

  if GetTime() - sellsAt > FRESH then
    sells, sellsAt = {}, GetTime()

    local ok, list = pcall(type(scrap) == "table" and scrap.GetSellableItems or function() end)

    for _, one in ipairs(ok and type(list) == "table" and list or {}) do
      sells[TP.Id(TP.Key(one.link)) or 0] = true
    end
  end

  return sells[id] and (type(suite) == "table" and type(suite.SellsItself) == "function" and suite.SellsItself() and "auto" or "click") or nil
end

-- What becomes of a thing: { state = "protected", "good" (something needs it, but nothing keeps it from the vendor), "junk" or nil, lines = why, sells }. bag: it's one of yours.
function TP.Fate(link)
  local key = TP.Key(link)
  local id = key and TP.Id(key)
  local name, _, quality = GetItemInfo(link)

  if not id or not name then
    return nil
  end

  local mine = (GetItemCount(id) or 0) > 0
  local guard, choice = TP.Guard(id), TP.Choice(key)
  local how = MooYours.Of(id)
  local fate = { lines = {}, sells = mine and Sells(id) or nil }
  local lines = fate.lines

  local function Say(words)
    if words and #lines < LINES then
      lines[#lines + 1] = words
    end
  end

  if choice == "keep" then
    Say("you've said that you keep it")
  elseif guard == "protected" or guard == "better" or guard == "affix" then
    Say(GUARDS[guard])
  end

  for _, words in ipairs(TP.NeededFor(id, name)) do
    Say(words)
  end

  if TP.IsWished(id) then
    Say("it's on your wishlist")
  end

  if guard ~= "affix" and TP.BuildWants(key) == "new" then
    Say("your build wants its affix")
  end

  if mine and TP.InSet(id) then
    Say("it's in one of your equipment sets")
  end

  if how then
    Say(CAME[how])
  end

  if guard ~= "protected" and guard ~= "better" and guard ~= "affix" then
    Say(GUARDS[guard or ""])
  end

  local kind = Kind(id)
  local better                          -- nil when it's nothing to wear, or when somebody else has said it already

  if kind == "gear" and mine and guard ~= "better" and not IsEquippedItem(id) then
    better = TP.IsBetter(link)
  end

  if better then
    Say(GUARDS.better)
  end

  if guard and guard ~= "new" or choice == "keep" then
    fate.state = "protected"

    if not lines[1] then
      Say(kind == "goods" and "it's a material, and those stay for contracts" or "Ebonhold's list of what's never sold has it")

      -- That's what somebody wants to know who has a bag full of it. The choice is his.
      if kind == "goods" and TP.IsNeeded(id) == false then
        Say("but no contract and no recipe of yours is known to need it, so it can go")
      end
    end
  elseif lines[1] then
    fate.state = "good"
  elseif mine and quality == 0 then
    fate.state = "junk"
    Say("gray, only good for a vendor")
  elseif mine and kind == "goods" and TP.IsNeeded(id) == false then
    fate.state = "junk"
    Say("no contract and no recipe of yours is known to need it")
  elseif better == false and quality < 5 then
    fate.state = "junk"
    Say("it isn't better than what you wear, or not for you")
  end

  return fate
end

local fates, fatesFrom = {}, nil

-- the same for tooltips, which ask several times a second
function TP.FateOf(link)
  local from = format("%d/%d", TP.turn, GetTime() / FRESH)

  if fatesFrom ~= from then
    fates, fatesFrom = {}, from
  end

  if fates[link] == nil then
    fates[link] = TP.Fate(link) or false
  end

  return fates[link] or nil
end

-- Without Bull Necessities by Moophisto nobody tells Ebonhold's own vendor what came by mail, so this does. mark: number of an item -> true, those that have come onto the list here.

local function Never()
  local db = _G.ProjectEbonholdDB
  local list = type(db) == "table" and type(db.scrap) == "table" and db.scrap.neverSell

  return type(list) == "table" and list or nil
end

local function Suite()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.Saves) == "function"
end

function TP.GuardYours()
  local never = TP.me and not Suite() and Never()

  if not never then
    return
  end

  TP.me.marks = type(TP.me.marks) == "table" and TP.me.marks or {}

  local marks = TP.me.marks

  for id in pairs(marks) do
    if not never[id] then
      -- your alt-click has taken it off
      marks[id] = nil
      MooYours.LetGo(id)
    elseif not TP.opt.yours or not MooYours.Of(id) and (GetItemCount(id) or 0) == 0 then
      marks[id], never[id] = nil, nil
    end
  end

  for id in pairs(TP.opt.yours and TP.me.yours or {}) do
    if MooYours.Of(id) and not never[id] then
      marks[id], never[id] = true, true
    end
  end
end

local soon = false

TP.On("BAG_UPDATE", function()
  if not soon then
    soon = true
    TP.After(0.5, function()
      soon = false
      TP.Safe(TP.GuardYours)
    end)
  end
end)

TP.OnStart(function()
  TP.me.yours = type(TP.me.yours) == "table" and TP.me.yours or {}
  MooYours.Keep(TP.me.yours)
  MooYours.Listen(function() TP.Safe(TP.GuardYours) end)

  -- what comes back from the auction house to go to a vendor right away isn't meant, see Returns.lua
  function MooYours.Not(mail)
    local _, _, sender, subject, _, cod = GetInboxHeaderInfo(mail)
    local kind = GetInboxInvoiceInfo(mail)
    local sorted, word = TP.SortMail(sender or "", subject or "", cod or 0, nil, kind)

    return sorted == "back" and TP.opt.returns and TP.Returns.Meant(word) and true or false
  end

  TP.After(3, function() TP.Safe(TP.GuardYours) end)
end)
