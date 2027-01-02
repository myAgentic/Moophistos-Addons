-- What other addons can ask this panel for. One that has it as one of its parts can open this window in its own place, and the tab at the top left
-- leads back.

local _, TP = ...

local api = { version = TP.VERSION }

-- Shows the panel, on a page if you want ("sell", "buy", "tomes", ... like the words after /mtp). Without one, and for pages about auctions, the auction house opens
-- with it, for everybody who has the Toolbelt's one. x, y: where its middle should be, in the units of the screen.
function api.Open(page, x, y)
  if page == "artisan" then
    TP.ShowArtisan()
    page = "crafts"
  elseif page == "reagents" then
    TP.ShowReagents()
    page = "crafts"
  elseif page == "dailies" then
    TP.ShowDailies()
    page = "crafts"
  elseif page == "cooldowns" then
    TP.ShowCooldowns()
    page = "crafts"
  end

  local last = TP.LastPage()

  -- professions have a door of their own
  TP.OpenUp(TP.HasPage(page) and page or nil, function() TP.PlaceWindow(x, y) end, last == "crafts" and "home" or last)
end

-- What's for sale with an affix of rank V, by Ebonhold's number for its family. nil: all those that the build wants that you follow.
function api.BuyAffix(family)
  TP.BuyAffix(family and "V" .. tostring(family))
end

-- the cheapest thing with this affix at rank V when somebody last looked at the auction house, in copper, or nil
function api.AffixPrice(family)
  local one = TP.realm and TP.Price("V" .. tostring(family))

  return one and one.low or nil
end

-- opens the offer for all V affixes that this character knows
function api.SellVees()
  TP.OpenVees()
end

-- Who puts this one onto gear for others, by Ebonhold's number for its family: { { who, gold = for each, 0: ask, away = true when he's offline }, ... }
function api.VeeSellers(family)
  local list = {}

  for _, post in ipairs(TP.realm and tonumber(family) and TP.WhoOffers(tonumber(family)) or {}) do
    list[#list + 1] = { who = post.who, gold = post.gold, away = post.away ~= nil }
  end

  return list
end

-- asks one of them for it: a whisper that's ready to go out
function api.AskVee(who, family)
  for _, post in pairs(TP.realm and TP.VeesOffers() or {}) do
    if post.who == who then
      TP.WhisperVees(post, tonumber(family))
    end
  end
end

-- the tomes that the build is missing that you follow
function api.BuyTomes()
  TP.BuyTomes()
end

-- does a tome bind to whoever picks it up, so that nobody can sell one? true, false, or nil when nobody knows yet. quiet: without asking the server for it.
function api.Binds(item, quiet)
  return TP.realm and TP.Tome(item) and TP.Binds(item, quiet) or nil
end

-- any item, by the name that the game has for it
function api.BuyNamed(name)
  if type(name) == "string" and name ~= "" then
    TP.BuyNamed(name)
  end
end

function api.Close()
  TP.Close()
end

-- the auto-sell list: what happens to an item: "sell", "dust" for disenchanting, or nil when it isn't on the list
function api.Auto(item)
  return TP.realm and TP.Auto(item) or nil
end

-- how many things are on it
function api.AutoCount()
  return TP.realm and #TP.AutoIds() or 0
end

-- what's in the bags and waits for a click to be disenchanted: { bag, slot, id, link, name, quality, level, count, texture }
function api.AutoDust()
  return TP.realm and TP.opt.autosell and select(2, TP.AutoFind()) or {}
end

-- a click for one of them has been made, see TP.DustMacro
function api.DustMacro()
  return TP.realm and TP.DustMacro() or nil
end

api.DustClicked = TP.DustClicked

-- the list with the walkthroughs. page: the one for this page is picked already.
function api.Walkthrough(page)
  page = TP.HasPage(page) and page or nil

  if not TP.Visible() then
    TP.OpenUp(page or "home")
  end

  TP.Walkthrough(page)
end

function api.Shown()
  return TP.Visible()
end

-- the page that shows right now, or nil. last: the one that would show, also while the window is closed.
function api.Page(last)
  return last and TP.LastPage() or TP.Current()
end

-- A page in a window of its own, next to whatever else is open: "mail", "piggy", "crafts", "market", "peers" or "services". "storage", "gold" and "bank" are views of
-- "piggy". on: true opens it, false closes it, nil does what it isn't right now. Returns whether it's open after that.
function api.Window(page, on)
  if on == false or on == nil and TP.IsOutOn(page) then
    TP.PutBack(page)
  else
    TP.PopOut(page)
  end

  return TP.IsOut(page)
end

-- a letter to somebody, in the window of the page Mail. subject: what it's about, if there's something already.
function api.Letter(name, subject)
  if not TP.IsOut("mail") then
    TP.PopOut("mail")
  end

  TP.Letter.Write(name, subject)
end

function api.AtMail()
  return TP.AtMail() and true or false
end

function api.HasWindow(page)
  return TP.IsOut(page)
end

-- The recipes of one profession, like "alchemy": in the panel when its page Professions is open there, or else in a window of their own. Asked for again they go away.
function api.Trade(name)
  if not TP.Trade(name) then
    return false
  elseif TP.ShowsTrade(name) then
    if TP.IsOut("crafts") then
      TP.PutBack("crafts")
    else
      TP.Close()
    end

    return false
  end

  TP.ShowRecipes(name)

  if TP.Shows("crafts") and not TP.IsOut("crafts") then
    TP.Go("crafts")
  else
    TP.PopOut("crafts")
  end

  return true
end

-- are the recipes of this profession on the screen?
function api.TradeShown(name)
  return TP.ShowsTrade(name)
end

-- The panel at the auction house: opens it, through the Toolbelt when no auctioneer is near, or closes it. Returns whether it's open or on its way.
function api.House(on)
  if on == false or on == nil and TP.Docked() then
    TP.LeaveHouse()
    TP.Close()

    return false
  end

  TP.GoHouse("sell")

  return true
end

function api.AtHouse()
  return TP.Docked()
end

-- Is the auction house only open in the background, behind the folded panel, and nothing goes up for sale right now? Then others may go on as if it was shut.
function api.HouseAway()
  return TP.HouseAway()
end

-- How many you have of an item, by its number: in this character's bags, and in all of your banks
function api.Have(id)
  if TP.realm then
    return TP.Have(id)
  end

  return 0, 0
end

-- What this character still needs: materials for the queue on the page Professions, reagents that you track, and tomes that you look for yourself. { { id,
-- name, need, from = "queue", "track" or "wish" }, ... }, need is all of it, with what you have already, or nil for as many as you like.
function api.Needs()
  local list = {}

  if TP.realm then
    for _, one in ipairs(TP.QueuePlan().buy) do
      local have, stored = TP.Have(one.id)

      list[#list + 1] = { id = one.id, name = one.name, need = one.count + have + stored, from = "queue" }
    end

    for _, one in ipairs(TP.TrackList()) do
      list[#list + 1] = { id = one.id, name = one.name, need = one.goal, from = "track" }
    end

    for item in pairs(TP.me.find) do
      list[#list + 1] = { id = item, name = TP.Tome(item) and TP.Tome(item).name, need = 1, from = "wish" }
    end
  end

  return list
end

-- does something need this material? nil when nobody can say that yet, see Why.lua
function api.Needed(id)
  return TP.IsNeeded(tonumber(id) or 0)
end

-- Do the call board's daily profession contracts ask for this item?
function api.Daily(id)
  return TP.IsDaily(id)
end

-- What the page Reagents says about one of Ebonhold's own materials: { words = where it comes from, use = what it's for, by = the profession, made = the
-- number of what it's made of }, or nil
function api.Reagent(id)
  return TP.ReagentWords(id)
end

-- one: { name, picture = the path of a square one, open = function(x, y) that shows the other window in the same place }
function api.Host(one)
  if type(one) == "table" and type(one.name) == "string" and type(one.open) == "function" then
    TP.SetHost(one)
  end
end

-- What one piece of something brings at the auction house, in copper, as far as the panel knows. nil: nobody has looked yet.
function api.Worth(link)
  local key = TP.realm and TP.Key(link)

  return key and (TP.Fair(key)) or nil
end

-- Does it bring so much more at the auction house that no vendor should get it by itself? count: how many of them there are
function api.Dear(link, count)
  return TP.realm and TP.Key(link) and TP.Dear(link, count) or false
end

-- The last things that were sold at the auction house, for Bull Necessities by Moophisto. It only asks when its owner has let testers look him up.
function api.LastSales(most)
  return TP.realm and TP.LastSales(most) or {}
end

-- Gold for something that costs this much copper. What's missing comes out of the Warband bank, if its owner lets this panel do that: at a bank, or with the
-- Toolbelt's one anywhere.

-- can it be paid, with the bank's help if need be?
function api.CanPay(copper)
  if TP.realm then
    return TP.CanPay(copper)
  end

  return GetMoney() >= copper
end

-- need: what has to be on hand. most: take out enough for this much, so that several things only need one trip. done(ok, why) comes when it's there.
function api.Draw(need, most, done)
  if TP.realm then
    return TP.Draw(need, most, done)
  end

  done(GetMoney() >= need, "You don't have enough gold.")
end

-- how much gold is in there, in copper, or nil as long as nobody has looked, and what to do when it's too little
function api.Bank()
  return TP.realm and TP.realm.warband.gold or nil
end

function api.Short(copper)
  return TP.realm and TP.Short(copper) or "You don't have enough gold."
end

-- Which of the panel's windows take the place of the game's: "house" at an auctioneer, "bag" at a bank and "mail" at a mailbox. For the page Modules of Bull Necessities by Moophisto.
local OWN = { house = "first", bag = "onebag", mail = "post" }

function api.Own(what)
  return TP.opt ~= nil and OWN[what] ~= nil and TP.opt[OWN[what]] and true or false
end

function api.SetOwn(what, on)
  if TP.opt and OWN[what] then
    TP.opt[OWN[what]] = on and true or false

    if what == "bag" then
      TP.HushBank()
    elseif what == "mail" then
      TP.HushMail()
    end

    TP.Turn()
  end
end

_G.MoophistosTradesmanPanel = api
