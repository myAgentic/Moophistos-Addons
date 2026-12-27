-- What other addons can ask this panel for. One that has it as one of its parts can open this window in its own place, and the tab at the top left
-- leads back.

local _, TP = ...

local api = { version = TP.VERSION }

-- Shows the panel, on a page if you want ("sell", "buy", "tomes", ... like the words after /mtp). x, y: where its middle should be, in the units
-- of the screen.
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

  TP.Go(TP.HasPage(page) and page or TP.LastPage())
  TP.PlaceWindow(x, y)
end

function api.Close()
  TP.Close()
end

function api.Shown()
  return TP.Visible()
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

function api.HasWindow(page)
  return TP.IsOut(page)
end

-- The panel at the auction house: opens it, through the Toolbelt when no auctioneer is near, or closes it. Returns whether it's open or on its way.
function api.House(on)
  if on == false or on == nil and TP.Docked() then
    if TP.Docked() and AuctionFrame then
      HideUIPanel(AuctionFrame)
    end

    TP.Close()

    return false
  elseif TP.AtAuction() or not TP.Owns("auction") then
    TP.Go("sell")

    return true
  end

  return TP.OpenPart("auction") and true or false
end

function api.AtHouse()
  return TP.Docked()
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
    for _, one in ipairs(TP.QueueNeeds()) do
      if one.missing > 0 and not one.make then
        list[#list + 1] = { id = one.id, name = one.name, need = one.missing + one.have + one.stored, from = "queue" }
      end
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

_G.MoophistosTradesmanPanel = api
