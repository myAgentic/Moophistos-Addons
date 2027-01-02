-- The pages for Echo tomes. TomeSearch finds the ones you want. It starts with the wishlist: the builds of all your characters, how far each of
-- them is, and what the missing tomes cost. TomeRanks lists all tomes by price or by how many builds want them, and says which ones are a
-- bargain and which ones ask too much. Below each name it says where the tome drops and how often, so everybody knows that they pay for
-- convenience, and how much of it they get.

local ADDON, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local LOW, HIGH = 0.5, 2                -- below the first part of what it's worth it's a bargain, above the second one overpriced
local FRESH = 900                       -- seconds that a scan stays good enough
local TODAY = 3600                      -- seconds that a tome counts as for sale in the menu
local SIDE = 200                        -- the width of the list of characters and builds
local ALL = "*"                         -- instead of a name: all of your characters

local search, ranks = { show = "wish", words = "" }, { show = "all", ranks = true, sort = "low" }
local people, wishes, wishedAt, wishedFor = {}, {}, -9, nil
-- in front of the build that a character follows in Bull Necessities by Moophisto
local BULL = "|TInterface\\AddOns\\BullNecessities\\Art\\Icon:12|t "
local import = {}

-- Looks up all tomes at the auction house
local function Check(alone)
  if not TP.AtAuction() then
    return TP.OpenAuction()
  end

  local started, why = TP.CheckTomes(function(problem)
    if problem then
      return TP.Tell(problem, true)
    end

    local all, wanted = 0, 0

    for _, tome in ipairs(TP.Tomes()) do
      local price = TP.Price(tostring(tome.item))

      if price and price.count > 0 then
        all, wanted = all + 1, wanted + (wishes[tome.item] and 1 or 0)
      end
    end

    TP.Tell(format("%s for sale right now%s.", TP.Plural(all, "different tome"), wanted > 0
      and format(", %d of them on your wishlist", wanted) or ""))
  end, alone == true)

  if not started then
    TP.Tell(why, true)
  end
end

-- the wishlists of all characters, new ones every few seconds, because a build can change at any time
local function Wish()
  if GetTime() - wishedAt > 5 or wishedFor ~= TP.FollowedSign() then
    people, wishedAt = TP.People(), GetTime()
    wishes = people[1] and people[1].needs or {}

    -- you follow another build in Bull Necessities by Moophisto: its tomes are what you want to see now
    if wishedFor ~= TP.FollowedSign() then
      wishedFor, search.build, search.turn = TP.FollowedSign(), nil, nil
    end
  end
end

-- Who and which build is chosen on the wishlist. The second one is nil for everything that a character wishes for, both are nil for all of them.
local function Chosen()
  for _, one in ipairs(people) do
    if one.name == search.who then
      for _, build in ipairs(one.builds) do
        if build.id == search.build then
          return one, build
        end
      end

      return one
    end
  end

  if search.who ~= ALL then
    return people[1]
  end
end

local function SetWish(view, item, on, name)
  TP.Wish(item, on, name)
  wishedAt, view.turn = -9, nil
end

local BINDS = "It binds when it's picked up, so nobody can sell one. You only get it yourself."

-- What a tome asks for, compared to what it's worth: by how many builds want it, and by what it takes to get it yourself.
local function Verdict(one)
  local wanted, low, worth = one.wanted, one.sale and one.low or nil, one.worth

  if one.binds then
    return UI.ORANGE .. "Can't be sold|r" .. (wanted and wanted.count > 0 and ", " .. TP.Plural(wanted.count, "build") or "")
  elseif wanted and wanted.count == 0 then
    return low and low >= TP.LITTLE and UI.ORANGE .. "Overpriced, no build wants it|r" or UI.GREY .. "No build wants it|r"
  elseif not worth then
    return one.kind == "rare" and "A rare drop" or UI.GREY .. "From the open world|r"
  end

  local builds = wanted and ", " .. TP.Plural(wanted.count, "build") or ""

  if not low then
    return format("%sWorth %s%s|r", UI.GREY, TP.Coins(worth), builds)
  elseif low >= worth * HIGH then
    return UI.ORANGE .. "Overpriced|r" .. (one.kind == "soon" and ", wait for the raid" or one.kind == "easy" and ", get it yourself" or builds)
  end

  -- what you get for it: runs that you don't have to do
  return (low <= worth * LOW and UI.GREEN .. "Bargain|r" or "Fair") .. (one.kind == "soon" and ", its raid isn't open" or one.drop and ", saves "
    .. TP.Runs(one.drop) or builds)
end

-- what to do, in one sentence: cheap, go there yourself, or fine as it is
local function Advice(one)
  local wanted, low, worth = one.wanted, one.sale and one.low or nil, one.worth

  if wanted and wanted.count == 0 then
    return low and low >= TP.LITTLE and "Too much: no build wants it." or "No build wants it."
  elseif not worth then
    return "A rare drop, so nobody knows what it's worth."
  elseif not low then
    return format("Nobody sells one right now. Usually %s.", TP.Coins(worth))
  elseif low >= worth * HIGH then
    return one.kind == "easy" and format("Get it yourself: %s of %s.", TP.Runs(one.drop), one.drop.place) or one.kind == "soon" and "Too much: wait until the raid opens." or format("Too much: usually %s.", TP.Coins(worth))
  elseif low <= worth * LOW then
    return format("Cheap: usually %s.", TP.Coins(worth))
  end

  return "A fair price."
end

-- what to do, why, and where it drops
local function Story(one)
  local wanted = one.wanted
  local by = wanted and TP.WantedBy(wanted)

  if one.binds then
    -- nobody pays for it, so only the part about where it is
    return format("%s%s|r%s\n%s", UI.ORANGE, BINDS, wanted and wanted.count > 0 and format(" %d of %d builds want it.", wanted.count, wanted.of) or "", (string.gsub(one.text, "^You pay for [%a ]+: ", "")))
  end

  return format("%s%s\n%s%s|r", Advice(one), wanted and wanted.count > 0 and format("%s %d of %d builds %s it%s.|r", UI.GREY, wanted.count, wanted.of, wanted.count == 1 and "wants" or "want", by and ", " .. by or "") or "",
    UI.GREY, one.text)
end

-- The lists

-- a tome for a list. person: whose list it is, nil for the character that you're on
local function Row(tome, person)
  local key = tostring(tome.item)
  local price = TP.Price(key)
  local one = { tome = tome, key = key, name = tome.name, link = TP.Link(key), price = price, low = price and price.low,
    sale = price and price.count > 0 or false, lasso = TP.Lasso(tome.item), person = person }

  if person and not person.me then
    one.wish, one.knows = person.needs[tome.item], TP.PersonKnows(person.data, tome.item)
  else
    one.wish, one.knows = wishes[tome.item], TP.Knows(tome.item)

    if one.knows == nil and TP.Has(tome.item) then
      one.knows = true
    end
  end

  -- the server is only asked about what's on the wishlist here, and about what one sees in Paint
  one.binds = not one.sale and TP.Binds(tome.item, one.knows or not one.wish) or false
  one.kind, one.drop, one.text = TP.Worth(tome.item)
  one.source = TP.Source(tome.item)
  one.worth, one.wanted = TP.TomeWorth(tome.item)

  -- nobody has counted the builds yet: what a boss drops nearly every time is worth going there, and no more
  if not one.wanted and (one.kind == "easy" or one.kind == "soon") then
    one.worth = select(2, TP.Effort(one.drop))
  end

  return one
end

local function Listed(view, one)
  if view.show == "wish" then
    return one.wish
  elseif view.show == "new" then
    return one.knows == false and TP.Suits(one.tome, TP.me.class)
  elseif view.show == "sale" then
    return one.sale
  end

  return true
end

-- the wishlist: what's missing first, the cheapest at the top, and what is known already at the end
local function WishRows()
  local person, build = Chosen()
  local list, seen, names = {}, {}, {}

  local function Add(item, who)
    local tome = TP.Tome(item)

    if tome and not seen[item] then
      seen[item] = Row(tome, who)
      list[#list + 1] = seen[item]
    end
  end

  if build then
    for _, item in ipairs(build.items) do
      if TP.PersonKnows(person.data, item) or not (person.data.unwished or {})[item] then
        Add(item, person)
        seen[item].build = build
      end
    end
  elseif person then
    for item in pairs(person.needs) do
      Add(item, person)
    end

    for _, one in ipairs(person.builds) do
      for _, item in ipairs(one.on and one.items or {}) do
        if TP.PersonKnows(person.data, item) then
          Add(item, person)
        end
      end
    end
  else
    -- everybody: who needs what
    for _, one in ipairs(people) do
      for item in pairs(one.needs) do
        Add(item, one)
        names[item] = names[item] and names[item] .. ", " .. one.name or one.name

        if seen[item] then
          seen[item].names = names[item]
        end
      end
    end
  end

  table.sort(list, function(a, b)
    local one, two = a.knows and 3 or a.sale and 1 or 2, b.knows and 3 or b.sale and 1 or 2

    if one ~= two then
      return one < two
    elseif one == 1 and a.low ~= b.low then
      return a.low < b.low
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return list
end

-- the tomes that a page shows
local function Rows(view)
  local list = {}

  if view == search and view.show == "wish" then
    return WishRows()
  end

  for _, tome in ipairs(TP.Tomes()) do
    if TP.HasWord(tome.name, view.words) then
      local one = Row(tome)

      if Listed(view, one) then
        list[#list + 1] = one
      end
    end
  end

  if view.ranks and view.sort == "wanted" then
    table.sort(list, function(a, b)
      local one, two = a.wanted and a.wanted.count or 0, b.wanted and b.wanted.count or 0

      if one ~= two then
        return one > two
      end

      return a.name < b.name
    end)

    for index, one in ipairs(list) do
      one.rank = one.wanted and one.wanted.count > 0 and index
    end
  elseif view.ranks then
    -- what's for sale first, then what was, then the ones without a price
    table.sort(list, function(a, b)
      if (a.sale and 1 or a.low and 2 or 3) ~= (b.sale and 1 or b.low and 2 or 3) then
        return (a.sale and 1 or a.low and 2 or 3) < (b.sale and 1 or b.low and 2 or 3)
      elseif a.low ~= b.low then
        return (a.low or 0) > (b.low or 0)
      end

      return a.name < b.name
    end)

    for index, one in ipairs(list) do
      one.rank = one.low and index
    end
  end

  return list
end

local function Price(one)
  if one.binds then
    return UI.GREY .. "never|r"
  elseif one.sale then
    return TP.Money(one.low)
  elseif one.low then
    return UI.GREY .. TP.Number(floor(one.low / 10000 + 0.5)) .. "g before|r"
  end

  return one.price and UI.GREY .. "none|r" or UI.GREY .. "-|r"
end

local function Buy(view)
  local one = view.chosen
  local ok, why = TP.Purchase({
    key = one.key, name = GetItemInfo(one.tome.item) or one.name, title = "Buy this tome?", note = one.text,
    done = function(bought, problem, _, row)
      if bought then
        TP.Tell(format("Bought %s for %s. It comes by mail.%s", row.link, TP.Money(row.buyout), one.person and not one.person.me
          and format(" Send it on to %s.", one.person.name) or ""))
      elseif problem and problem ~= "" then
        TP.Tell(problem, true)
      end

      view.turn = nil
    end,
  })

  if not ok then
    TP.Tell(why, true)
  end
end

-- Lasso Tome

local typed = {}                        -- item -> the most copper that somebody has typed for it

-- the most to pay for a tome: what somebody has typed, what its lasso has, or what's recommended
local function Most(one)
  return typed[one.tome.item] or one.lasso or TP.LassoPrice(one.tome.item) or 0
end

-- Most rare tomes never get to the auction house, so other players may see that you want one. Only when that isn't known yet, and there's room for a post.
local function AskPlayers(item, name, quality, copper)
  if not TP.opt.peerask or TP.MyPeer(tostring(item), true) or TP.PeerCount() >= TP.PEER_PLACES then
    return
  end

  UI.Ask({ "requests", "Ask other players for it, too?", offer = true }, format("%s%s\n\nRare tomes often never get to the auction house. A request on the player market shows everybody with this panel that you'd pay %s for it, "
    .. "and whoever has one gets told.\n\nIt shows while you're online, and goes when you have your tome. The settings have a tick for this question.", TP.Picture(item, 18), TP.Colored(name, quality),
    TP.Coins(copper)), "Post the request", function()
    local place, why = TP.PutPeer(nil, true, tostring(item), 1, math.floor(copper / 10000), "", name, true)

    TP.Tell(place and format("Everybody with this panel can see that you want %s.", name) or why, not place)
  end, "Only the lasso", "peer" .. item)
end

local function Throw(view, one)
  local item, copper = one.tome.item, Most(one)

  if one.binds then
    return TP.Tell(format("%s: %s", one.name, BINDS), true)
  elseif one.lasso then
    TP.SetLasso(item, nil, true)
    view.turn = nil
    return TP.Tell(format("The lasso for %s is off.", one.name))
  elseif copper < 1 then
    return TP.Tell("Type the most gold that you want to pay for it into Max price.", true)
  end

  local now = one.sale and one.low and one.low <= copper

  UI.Ask("Lasso this tome?", format("%s%s\n\nWhen one costs %s or less, it rings and holds it ready for you. One click, and it's yours.%s\n\nIt's one "
    .. "tome, then the lasso is off. It looks as long as this panel is open at the auction house.", TP.Picture(item, 18), TP.Colored(one.name, one.tome.quality),
    TP.Money(copper), now and format(" There is one for %s right now, so that can be in a moment.", TP.Money(one.low)) or ""),
    "Lasso it", function()
      TP.SetLasso(item, copper, one.wish or one.person and not one.person.me or one.names ~= nil)
      typed[item], wishedAt, view.turn = nil, -9, nil
      TP.Tell(format("Lasso is out for %s, up to %s.", one.name, TP.Money(copper)))
      AskPlayers(item, one.name, one.tome.quality, copper)
    end)
end

-- The box in a row, or the one below the list. While somebody writes, it belongs to the tome that was there at the start, whatever happens
-- to the list.
local function Typed(box, gold)
  if box.whose then
    typed[box.whose] = gold * 10000
  end
end

local function Done(view, box)
  local item = box.whose
  local copper, lasso = item and typed[item], item and TP.Lasso(item)

  if copper == 0 then
    typed[item] = nil                   -- empty: the recommended price comes back
  elseif copper and lasso then
    -- a lasso that's out gets the new price right away
    typed[item] = nil

    if copper ~= lasso then
      TP.SetLasso(item, copper, true)
      view.turn = nil
      TP.Tell(format("The lasso for %s now goes up to %s.", TP.Tome(item).name, TP.Money(copper)))
    end
  end
end

local function FillBox(box, one)
  local item = one.tome.item

  if box.whose ~= item then
    box:ClearFocus()
    box.whose = item
  end

  local shade = (one.lasso or typed[item]) and 1 or 0.55

  box:Write(floor(Most(one) / 10000))
  box:SetTextColor(shade, shade, shade)
end

local ONE = "This one is for a tome: one catch, then it's off."

local function LassoWords(one)
  local on, at = TP.Lassos()

  if one.binds then
    return UI.ORANGE .. "It binds when it's picked up, so there's never one for sale.|r"
  elseif one.lasso and TP.Caught() == one.key then
    return UI.GREEN .. "Caught one! It's waiting for your click.|r"
  elseif one.lasso then
    local no = TP.LassoNo(one.tome.item)

    return UI.GREEN .. (no and format("Below %s, you've said no to that. ", TP.Coins(no)) or format("Up to %s. ", TP.Coins(one.lasso))) .. (on and (at and format("Looking, last time %s ago.|r", UI.Time(GetTime()
      - at)) or "Looking...|r")
      or TP.AtAuction() and "Looks again in a moment.|r" or "Waits for the auction house.|r")
  end

  local copper, why = TP.LassoPrice(one.tome.item)

  return copper and format("%sRecommended: %s, %s.|r", UI.GREY, TP.Coins(copper), why)
    or UI.GREY .. "I've never seen a price for it, so you say how much.|r"
end

-- A build from the Echo Builder

local function ReadImport()
  import.build = TP.ReadBuild(import.note:GetText())
  import.missing, import.known, import.who, import.fits = {}, 0, TP.name, true

  if import.build then
    import.who, import.fits = TP.Fitting(import.build)
    import.missing, import.known = TP.BuildTomes(import.build, import.who)
  end
end

local function CloseImport()
  import.open = false
  import.note:ClearFocus()
end

local function TakeImport()
  local build, count, known, who = import.build, #import.missing, import.known, import.who
  local id = TP.Import(build, who)

  import.note:Write("")
  ReadImport()
  CloseImport()
  wishedAt, search.turn, search.show, search.who, search.build, search.fresh = -9, nil, "wish", who, id, true
  TP.Tell(format("%s is on %s wishlist now: %s missing, %d known.", build.name, who == TP.name and "your" or who .. "'s", TP.Plural(count, "tome"),
    known))
end

local function BuildImport(page)
  local box = UI.Box(page, 0, -30, TP.WIDE, 224, 0.92)

  import.box = box
  UI.Label(box, "GameFontNormal", 16, -12, 640):SetText("Import a build")
  UI.Label(box, "GameFontHighlightSmall", 16, -32, 644):SetText("For a build from the website. Make it with the Echo Builder on "
    .. "project-ebonhold.com, under Tools, and press \"Copy in-game code\" there. Then click into the box and press Ctrl+V. The Echo "
    .. "Builder's link works, too, and codes from the Echo journal.")
  import.note = UI.Note(box, 14, -76, 648, 78, 8000, ReadImport, true)
  import.words = UI.Label(box, "GameFontHighlightSmall", 16, -162, 644)
  import.take = UI.Push(box, "", 14, -192, 240, TakeImport)
  UI.Quiet(UI.Push(box, "Cancel", 260, -192, 110, CloseImport))
end

local function ImportWords()
  local build, count = import.build, #(import.missing or {})

  if strtrim(import.note:GetText()) == "" then
    return UI.GREY .. "Nothing in there yet.|r"
  elseif #TP.Tomes() == 0 then
    return UI.ORANGE .. "Ebonhold's own addon isn't loaded, so I don't know any tomes.|r"
  elseif not build then
    return UI.ORANGE .. "I can't find a build in there. A code starts with EBH1, and a link has echo-builder in it.|r"
  end

  local you = import.who == TP.name and "You know" or import.who .. " knows"
  local other = not import.fits and UI.ORANGE .. " It's a build for another class.|r" or import.who ~= TP.name
    and format(" It's for %s's class, so it goes onto that wishlist.", import.who) or ""

  if count + import.known == 0 then
    return format("%s: %s, and none of them needs a tome.", build.name, TP.Plural(#build.echoes, "Echo", "Echoes")) .. other
  end

  return format("%s: %s, %s. %s", build.name, TP.Plural(#build.echoes, "Echo", "Echoes"), TP.Plural(count + import.known, "of "
    .. "them needs a tome", "of them need a tome"), count == 0 and you .. " all of these already."
    or import.known > 0 and format("%s %d already, %d are missing.", you, import.known, count) or "None of these is known yet.") .. other
end

local function RefreshImport()
  UI.Show(import.box, import.open)

  if not import.open then
    return
  end

  local count = #(import.missing or {})

  import.words:SetText(ImportWords())
  import.take:SetText(import.who and import.who ~= TP.name and format("Add it to %s's wishlist", import.who) or "Add it to my wishlist")
  UI.Enable(import.take, count + (import.known or 0) > 0)
end

-- The characters and their builds, left of the wishlist. Each line shows how far it is.

local function BuildSide(page)
  local side = UI.Box(page, 0, -30, SIDE, 224)

  search.side = side

  search.lines = UI.List(side, 1, -2, SIDE - 2, 11, 20, { { 23, 118 }, { 142, 38, "RIGHT" } }, function(row, one)
    if not row.tick then
      row.tick = CreateFrame("Button", nil, row)
      row.tick:SetPoint("TOPLEFT", 4, -2)
      row.tick:SetWidth(16)
      row.tick:SetHeight(16)
      UI.Mark(row.tick, 0, 0)
      row.tick.mark = row.tick.tick
      row.tick:SetScript("OnClick", function()
        TP.Follow(row.item.person.name, row.item.build.id, not row.item.build.on)
        wishedAt, search.turn = -9, nil
        TP.Changed()
      end)
      UI.Tip(row.tick, function() return row.item.build.on and "Counts" or "Doesn't count" end, "With a tick the tomes of this build are on the "
        .. "wishlist. Without one you only see how far it is.")
      row.bar = row:CreateTexture(nil, "ARTWORK")
      row.bar:SetPoint("BOTTOMLEFT", 23, 1)
      row.bar:SetHeight(2)
    end

    local build, all, known = one.build, one.all, one.known
    local color = one.person and RAID_CLASS_COLORS[one.person.class or ""]
    local part = all > 0 and known / all or 0

    UI.Show(row.tick, build)

    if build then
      UI.Show(row.tick.mark, build.on)
    end

    row.icon:SetTexture(nil)
    row.text[1]:SetText(build and (build.on and "" or UI.GREY) .. (build.bull and BULL or "") .. build.name or color and format("|cff%02x%02x%02x%s|r", color.r * 255,
      color.g * 255, color.b * 255, one.title) or one.title)
    row.text[2]:SetText(all == 0 and "" or one.unsure and format("%s?/%d|r", UI.GREY, all) or format("%s%d/%d|r", known == all and UI.GREEN
      or "|cffffffff", known, all))
    MooSkin.Fill(row.bar, part >= 1 and "good" or "soft", build and not build.on and 0.3 or 0.7)
    row.bar:SetWidth(max(1, 157 * part))
    UI.Show(row.bar, part > 0 and not one.unsure)
  end, function(one)
    search.who, search.build, search.turn, search.fresh = one.person and one.person.name or ALL, one.build and one.build.id or nil, nil, true
  end)
  search.lines.bare = true
end

local function SideRows()
  local list = {}

  if #people > 1 then
    list[1] = { title = "All characters", known = 0, all = 0 }

    for _, one in ipairs(people) do
      list[1].known, list[1].all = list[1].known + one.known, list[1].all + one.all
    end
  end

  for _, one in ipairs(people) do
    list[#list + 1] = { title = one.name, person = one, known = one.known, all = one.all, unsure = one.unsure }

    for _, build in ipairs(one.builds) do
      list[#list + 1] = { person = one, build = build, known = build.known, all = build.all, unsure = build.unsure }
    end
  end

  return list
end

-- the progress of what's chosen, above its tomes
local function RefreshSide()
  local list, person, build = SideRows(), Chosen()
  local known, all = 0, 0

  search.lines.selected = nil

  for _, one in ipairs(list) do
    if one.person == person and one.build == build then
      search.lines.selected, known, all = one, one.known, one.all
    end
  end

  search.lines:Set(list)

  local missing, sale, sum, binds = 0, 0, 0, 0

  for _, one in ipairs(search.rows or {}) do
    if not one.knows then
      missing, sale, sum, binds = missing + 1, sale + (one.sale and 1 or 0), sum + (one.sale and one.low or 0), binds + (one.binds and 1 or 0)
    end
  end

  local unsure = build and build.unsure or not build and person and person.unsure
  local title = build and build.name or person and person.name or "All characters"
  local from = build and build.from or person and (person.unsure and "From another addon" or format("Knows %d of %d tomes for its class",
    TP.Collected(person))) or "Who needs what"

  search.title:SetText(format("%s  %s%s|r", title, UI.GREY, from))
  search.count:SetText(all == 0 and "" or unsure and UI.GREY .. "?" or format("%d of %d known", known, all))
  search.bar:SetValue(all > 0 and not unsure and known / all or 0)
  search.sum:SetText(unsure and person and format("%sLog in with %s once, then I know which ones are there already.|r", UI.ORANGE, person.name)
    or missing == 0 and (all > 0 and UI.GREEN .. "Nothing is missing.|r" or build and build.bull and "No Echo in it needs a tome." or "")
    or format("%d missing. %s%s", missing, sale > 0 and format("%d for sale, %s together.", sale, TP.Money(sum)) or not TP.realm.tomesAt and "Scan all at the auction house shows which ones are for sale."
    or "None of them is for sale.", binds > 0 and format(" %d can't be sold.", binds) or ""))
  UI.Show(search.drop, build and build.import)
end

-- The pages

-- a few names, and how many more there are
local function Names(list)
  local text = table.concat(list, ", ", 1, min(#list, 4))

  return #list > 4 and format("%s and %d more", text, #list - 4) or text
end

local WORTH = "Whoever buys a tome pays for convenience, because every tome drops somewhere. Below each name you see where, and how often.\n\nWhat it's worth: I "
  .. "count how many of the builds that players have published in the Echo journal want it. The more builds, the more it's worth, and this realm's own prices "
  .. "are the measure. But it's never worth more than going there yourself. I count an hour for a raid boss, 20 minutes for a dungeon, and 1,500 gold for an "
  .. "hour of farming.\n\n|cff60e070Bargain|r: less than half of that.\n|cffff9040Overpriced|r: more than twice as much, or no build wants it."
local FIND = "Shows who drops this tome, how often, and about how many runs that is. It can stay in view with your tries."
local ART = "Interface\\AddOns\\" .. ADDON .. "\\"

-- Rows with two lines: the second one says where a tome drops. x, width and justify of the columns, and one more for that line.
local function TwoLines(width, columns, high)
  for _, column in ipairs(columns) do
    column[5] = high and -4 or -3
  end

  columns[#columns + 1] = { 29, width, nil, nil, high and -17 or -15 }

  return columns
end

-- the sign for the wishlist, the box and the lasso in a row. at: where they stand, { box, unit, lasso, sign }
local function AddParts(view, row, at)
  local button = CreateFrame("Button", nil, row)

  -- who knows it already has a tick in front of its name
  row.known = CreateFrame("Button", nil, row)
  row.known:SetPoint("TOPLEFT", 28, -3)
  row.known:SetWidth(13)
  row.known:SetHeight(13)
  UI.Art(row.known, "Tick", 1, -1, 11, 11, "ARTWORK", "good")
  UI.Tip(row.known, function() return format("%s knows it", row.item.person and row.item.person.name or TP.name) end)

  row.icon:ClearAllPoints()
  row.icon:SetPoint("TOPLEFT", 3, -(row:GetHeight() - 21) / 2)
  row.icon:SetWidth(21)
  row.icon:SetHeight(21)
  button:SetPoint("TOPLEFT", at[4], -(row:GetHeight() - 14) / 2)
  button:SetWidth(14)
  button:SetHeight(14)
  button.sign = UI.Art(button, "Plus", 2, -2, 10, 10, "ARTWORK", "soft")
  button:SetScript("OnClick", function()
    SetWish(view, row.item.tome.item, not row.item.wish, row.item.person and row.item.person.name)
    TP.Changed()
  end)
  UI.Tip(button, function() return row.item.wish and "Remove from wishlist" or "Add to wishlist" end)
  row.wish = button

  if not at[1] then
    return
  end

  local y = -(row:GetHeight() - 16) / 2

  row.most = UI.Cell(row, at[1], y, at[5], 6, function(gold, box) Typed(box, gold) end, function(box) Done(view, box) end)
  row.most:SetScript("OnEditFocusGained", function(self)
    self:HighlightText()
    view.chosen = row.item              -- who writes into a line means that line
    TP.Changed()
  end)
  row.unit = UI.Label(row, "GameFontNormalSmall", at[2], y - 2, 10)
  row.unit:SetText("g")
  UI.Tip(row.most, "Max price", "The most gold that you'd pay for this tome. A lasso never goes above it.")
  row.never = UI.Label(row, "GameFontHighlightSmall", at[1] - 4, y - 3, 112)
  row.never:SetHeight(12)
  row.never:SetText(UI.GREY .. "Binds when picked up|r")
  row.lasso = UI.Flat(row, at[3], y, at[6], function()
    view.chosen = row.item
    Throw(view, row.item)
  end)
  UI.Tip(row.lasso, function() return row.item.lasso and "Cancel this lasso" or "Lasso Tome" end, TP.LASSO .. ONE)
end

local function Paint(view, row, one, at)
  if not row.wish then
    AddParts(view, row, at)
  end

  if not one.sale and not one.binds and not one.knows and TP.Binds(one.tome.item) then
    one.binds = true
    TP.Turn()
  end

  -- what is known needs no lasso and no sign
  if row.most then
    FillBox(row.most, one)
    row.lasso:Paint(one.lasso and "On" or "Lasso", one.lasso)
    UI.Show(row.most, not one.knows and not one.binds)
    UI.Show(row.unit, not one.knows and not one.binds)
    UI.Show(row.lasso, not one.knows and not one.binds)
    UI.Show(row.never, not one.knows and one.binds)
  end

  UI.Show(row.wish, not one.names and (one.wish or not one.knows))
  row.wish.sign:SetTexture(ART .. (one.wish and "Minus" or "Plus"))
  row.icon:SetTexture(TP.Icon(one.tome.item) or select(3, GetSpellInfo(one.tome.echo)) or "Interface\\Icons\\INV_Misc_Book_09")
  UI.Show(row.known, not view.ranks and one.knows)

  -- TomeSearch: its name with a tick when it's known, where it drops, and what the cheapest one costs
  if not view.ranks then
    local far = one.knows and 44 or 29

    if row.far ~= far then
      row.far = far
      row.text[1]:SetPoint("TOPLEFT", far, -4)
    end

    one.note = one.price and (one.sale and format("%s for sale.", TP.Plural(one.price.count, "auction")) or "None for sale.") or nil
    row.text[1]:SetText(TP.Colored(one.name, one.tome.quality))
    row.text[2]:SetText(Price(one))
    row.text[3]:SetText(UI.GREY .. (one.names and format("For %s. ", one.names) or "") .. one.source .. "|r")
    return
  end

  row.text[1]:SetText((one.rank and format("%s%d|r  ", UI.GREY, one.rank) or "") .. TP.Colored(one.name, one.tome.quality))
  row.text[2]:SetText(one.price and (one.sale and tostring(one.price.count) or UI.GREY .. "0|r") or "")
  row.text[3]:SetText(Price(one))
  row.text[4]:SetText(one.names or one.knows and UI.GREEN .. "Known|r" or one.knows == false and "Not yet" or UI.GREY .. "-|r")

  row.text[#row.text]:SetText(UI.GREY .. one.source .. "|r")

  if row.text[6] then
    row.text[5]:SetText(Verdict(one))
  end

  if row.text[8] then
    row.text[6]:SetText(one.price and one.price.sure and TP.Money(one.price.usual) or "")
    row.text[7]:SetText(one.wanted and (one.wanted.count > 0 and tostring(one.wanted.count) or UI.GREY .. "0|r") or UI.GREY .. (TP.Counting() and "..." or "-") .. "|r")
  end
end

local function Heads(box, y, heads)
  local labels = {}

  for index, one in ipairs(heads) do
    labels[index] = UI.Head(box, one[2], y, one[3], one[4])
    labels[index]:SetText(one[1])
  end

  return labels
end

-- the wishlist: the progress at the top, and the tomes below it
local function BuildWishes(page)
  local box = UI.Box(page, SIDE + 6, -30, TP.WIDE - SIDE - 6, 224)

  search.wishes = box
  search.title = UI.Label(box, "GameFontNormal", 10, -6, 340)
  search.title:SetHeight(13)
  search.count = UI.Label(box, "GameFontHighlightSmall", 330, -8, 130, "RIGHT")
  search.bar = UI.Progress(box, 10, -22, 450)
  search.sum = UI.Label(box, "GameFontHighlightSmall", 10, -34, 380)
  search.sum:SetHeight(12)
  search.drop = UI.Flat(box, 388, -32, 72, function()
    local person, build = Chosen()

    TP.DropImport(person.name, build.id)
    search.build, search.turn, wishedAt = nil, nil, -9
    TP.Tell(format("%s is off the wishlist.", build.name))
  end)
  search.drop:Paint("Remove it")
  UI.Tip(search.drop, "Remove this build", "Takes the build that came in with a code off the wishlist again.")
  Heads(box, -49, { { "Tome", 29, 140 }, { "Lowest", 220, 86, "RIGHT" }, { "Max price", 322, 60 }, { "Lasso", 394, 40 } })
  UI.Hint(box, 376, -49, "Max price", "The most gold that you'd pay for a tome. The gray numbers are my suggestions: a fifth below what it "
    .. "usually costs. Click one and type your own.")
  UI.Hint(box, 428, -49, "What does a lasso do?", TP.LASSO .. "For tomes it's one catch, then it's off.")
  search.wanted = UI.List(box, 1, -62, TP.WIDE - SIDE - 8, 5, 32, TwoLines(290, { { 29, 190 }, { 219, 86, "RIGHT" } }, true),
    function(row, one) Paint(search, row, one, { 326, 375, 387, 434, 46, 42 }) end, function(one) search.chosen = one end)
  search.empty = UI.Label(box, "GameFontHighlightSmall", 40, -96, 390, "CENTER")
end

local function Build(view, page)
  local options = { { "all", "All", 40 }, { "new", "Not known yet", 94 }, { "sale", "For sale", 62 } }

  if view.ranks then
    table.insert(options, 2, { "wish", "Wishlist", 64 })
  else
    table.insert(options, 1, { "wish", "Wishlist", 64 })
    view.input = UI.Input(page, 8, -2, 160, 40, "Name of an Echo", function(text)
      if text ~= view.words then
        view.words, view.turn = text, nil

        -- the wishlist is short, a search is for all of them
        if text ~= "" and view.show == "wish" then
          view.show, view.fresh, import.open = "all", true, false
        end
      end
    end)
    view.import = UI.Push(page, "Import build", 466, -1, 98, function()
      import.open = not import.open

      if import.open then
        import.note:SetFocus()
      end
    end)
    UI.Quiet(view.import)
    UI.Tip(view.import, "Import build", "Takes the code of a build from the Echo Builder on project-ebonhold.com, and puts its tomes on your "
      .. "wishlist. The build that you follow in Bull Necessities by Moophisto comes in by itself, and builds in other addons do, too.")
  end

  view.choice = UI.Choice(page, view.ranks and 0 or 178, -2, options, function() return view.show end, function(show)
    view.show, view.turn, view.fresh = show, nil, true
    import.open = false
  end, true)
  view.check = UI.Quiet(UI.Push(page, "", 568, -1, 108, Check))
  UI.Tip(view.check, "Scan all", "Asks the auction house for every Echo tome. That takes a few seconds.")
  view.far = UI.Label(page, "GameFontHighlightSmall", 400, -8, 160, "RIGHT")
  view.far:SetText(UI.GREY .. "at any auctioneer|r")

  local box = UI.Box(page, 0, -30, TP.WIDE, 224)

  view.box = box

  -- TomeSearch has boxes in its rows, so its columns are a bit narrower
  if view.ranks then
    view.heads = Heads(box, -7, { { "", 10, 190 }, { "#", 194, 26, "CENTER" }, { "", 222, 76, "RIGHT" },
      { "You", 312, 44 }, { "Is it worth it?", 402, 156 }, { "Usually", 560, 68, "RIGHT" } })
    view.sorts = { low = UI.Sorter(box, 222, -5, 76, "Lowest", "RIGHT", function() view.sort, view.turn, view.fresh = "low", nil, true end),
      wanted = UI.Sorter(box, 356, -5, 40, "Builds", "RIGHT", function() view.sort, view.turn, view.fresh = "wanted", nil, true end) }
    UI.Tip(view.sorts.low, "Lowest", "A click sorts by price, the most expensive ones first.")
    UI.Tip(view.sorts.wanted, "Builds", "How many of the builds that players have published in the Echo journal want this tome. A click sorts by it, the most "
      .. "wanted ones first.")
    UI.Hint(box, 480, -6, "Is it worth it?", WORTH)
    view.list = UI.List(box, 1, -23, TP.WIDE - 2, 7, 28, TwoLines(590, { { 29, 163 }, { 193, 26, "CENTER" }, { 221, 76, "RIGHT" }, { 311, 46 },
      { 401, 156 }, { 559, 68, "RIGHT" }, { 357, 32, "RIGHT" } }), function(row, one) Paint(view, row, one, { nil, nil, nil, 636 }) end,
      function(one) view.chosen = one end)
  else
    Heads(box, -7, { { "Tome", 29, 160 }, { "Lowest", 392, 90, "RIGHT" }, { "Max price", 505, 60 }, { "Lasso", 582, 40 } })
    UI.Hint(box, 562, -6, "Max price", "The most gold that you'd pay for a tome. The gray numbers are my suggestions: a fifth below what it "
      .. "usually costs. Click one and type your own.")
    UI.Hint(box, 618, -6, "What does a lasso do?", TP.LASSO .. "For tomes it's one catch, then it's off.")
    view.wide = UI.List(box, 1, -23, TP.WIDE - 2, 6, 32, TwoLines(470, { { 29, 350 }, { 391, 90, "RIGHT" } }, true), function(row, one) Paint(view, row, one, { 506, 561, 576, 637, 52, 52 }) end, function(one) view.chosen = one end)
    BuildSide(page)
    BuildWishes(page)
  end

  view.none = UI.Label(box, "GameFontHighlightSmall", 80, -90, TP.WIDE - 160, "CENTER")

  local foot = UI.Box(page, 0, -260, TP.WIDE, 112)

  view.foot = foot
  view.square = UI.Square(foot, 10, -10, 40)
  view.name = UI.Label(foot, "GameFontNormal", 62, -8, 600)
  view.name:SetHeight(14)
  view.where = UI.Label(foot, "GameFontHighlightSmall", 62, -25, 604)
  view.words2 = MooSkin.Ink(UI.Label(foot, "GameFontHighlightSmall", view.ranks and 62 or 290, view.ranks and -67 or -89, view.ranks and 604 or 274), "soft")
  view.words2:SetHeight(12)

  -- what nobody can sell has the way there in the place of the price
  view.buy = UI.Push(foot, "", 8, -84, 140, function()
    if view.chosen.binds then
      TP.ShowFind(view.chosen.tome.item)
    else
      Buy(view)
    end
  end)
  UI.Tip(view.buy, function() return view.chosen.binds and "Find it yourself" or "Buy the cheapest one" end, function()
    return view.chosen.binds and FIND or not view.chosen.sale and "None that I know of is for sale." or not TP.AtAuction() and "At an auction house this buys it. You see the price once more before." or "You see the price once more before."
  end)
  view.throw = UI.Push(foot, "", 154, -84, 126, function() Throw(view, view.chosen) end)
  UI.Tip(view.throw, "Lasso Tome", TP.LASSO .. ONE)

  -- TomeRanks has no boxes in its rows, so here is one
  if view.ranks then
    UI.Label(foot, "GameFontHighlightSmall", 288, -89, 34):SetText("up to")
    view.most = UI.Cell(foot, 322, -87, 52, 6, function(gold, box) Typed(box, gold) end, function(box) Done(view, box) end)
    UI.Label(foot, "GameFontHighlightSmall", 379, -89, 28):SetText("gold")
  end

  view.more = UI.Drop(foot, TP.WIDE - 98, -84, 90, function()
    local one, there = view.chosen, TP.AtAuction()
    local list = {}

    if not one.binds then
      list[1] = { "find", "Find it yourself", tip = FIND }
      list[2] = { "ask", "Whisper seller", tip = there and one.sale and TP.WHISPER or "Only at the auction house, and when somebody sells one.", off = not (there and one.sale) }
      list[3] = { "all", "Show all auctions", tip = there and "On the page Buy, with each price." or "Only at the auction house.", off = not there }
    end

    list[#list + 1] = { "wish", one.wish and "Remove from wishlist" or "Add to wishlist", off = one.names or not one.wish and one.knows, tip = one.names and "Pick one of your characters at the left first."
      or not one.wish and one.knows and "It's known already." or "Tomes come onto the wishlist by themselves from the build that you follow in Bull Necessities by Moophisto. Without one it's your builds in other addons and the Echo "
      .. "journal. What you remove here stays off, and nothing changes in your builds." }

    return list
  end, nil, function(what)
    local one = view.chosen

    if what == "find" then
      TP.ShowFind(one.tome.item)
    elseif what == "ask" or what == "all" then
      TP.BuyThis(GetItemInfo(one.tome.item) or one.name, what == "ask")
    else
      SetWish(view, one.tome.item, not one.wish, one.person and one.person.name)
    end
  end, "More")

  if not view.ranks then
    BuildImport(page)
  end
end

local EMPTY = "This wishlist is empty.\n\nFollow a build in Bull Necessities by Moophisto, and its tomes come in by themselves. A wish in another addon and a wishlist in the "
  .. "Echo journal work, too. Import build takes a code from the Echo Builder. Or look for a tome and press the plus sign."

local function RefreshFoot(view)
  local one, there = view.chosen, TP.AtAuction()

  UI.Show(view.foot, one)

  if not one then
    return
  end

  local yes, no = TP.WhoKnows(one.tome.item)
  local whose = one.person and not one.person.me and one.person.name .. "'s" or "your"

  view.square.link = one.link
  view.square.icon:SetTexture(TP.Icon(one.tome.item) or select(3, GetSpellInfo(one.tome.echo)) or "Interface\\Icons\\INV_Misc_Book_09")
  view.name:SetText(TP.Colored(one.name, one.tome.quality) .. (one.price and format("  %s%s %s|r", UI.GREY, one.sale and "seen"
    or "checked", TP.Ago(one.price.when)) or ""))
  view.where:SetText(Story(one) .. "\n" .. (one.wish and not one.names and format("On %s wishlist, %s. ", whose, one.wish) or "") .. (#yes > 0 and "Known by "
    .. Names(yes) .. ". " or "") .. (#no > 0 and "Can still learn it: " .. Names(no) .. "." or ""))

  if view.most then
    FillBox(view.most, one)
  end

  local cheap = there and one.sale and one.low <= Most(one)

  UI.Look(view.throw, (one.lasso or cheap) and "quiet" or "main")
  UI.Show(view.throw, not one.binds)
  UI.Look(view.buy, (cheap or one.binds) and "main" or "quiet")
  view.throw:SetText(one.lasso and "Cancel this lasso" or "Lasso Tome")
  view.words2:SetText(one.binds and "" or LassoWords(one))
  view.buy:SetText(one.binds and "Find it yourself" or one.sale and format("Buy for %s", TP.Money(one.low)) or "Buy")
  UI.Enable(view.buy, one.binds or there and one.sale)
end

local function Refresh(view)
  local before = people

  Wish()

  if view.turn ~= TP.turn or before ~= people then
    local item = view.chosen and view.chosen.tome.item
    local place

    view.turn, view.chosen = TP.turn, nil
    view.rows = Rows(view)

    for index, one in ipairs(view.rows) do
      if one.tome.item == item then
        view.chosen, place = one, index
      end
    end

    -- the chosen one is gone, for example off the wishlist: the next one takes its place
    view.chosen = view.chosen or view.rows[min(view.place or 1, #view.rows)]
    view.place = place or view.place or 1
    view.dirty = true
  end

  local usual = false

  for index, one in ipairs(view.rows) do
    view.place = one == view.chosen and index or view.place
    usual = usual or one.price and one.price.sure
  end

  -- nobody knows what's usual before the third day
  if view.ranks then
    UI.Show(view.heads[6], usual)
    view.heads[1]:SetText(view.sort == "wanted" and "Most wanted first" or "Most expensive first")

    for name, head in pairs(view.sorts) do
      head:Paint(view.sort == name)
    end
  end

  local open = import.open and not view.ranks
  local wish = view == search and view.show == "wish"
  local list = view.list
  local text, on = TP.ScanButton(true)

  if view == search then
    list = wish and view.wanted or view.wide
    UI.Show(view.side, wish and not open)
    UI.Show(view.wishes, wish and not open)
  end

  view.choice:Refresh()
  view.check:SetText(text)
  UI.Enable(view.check, on)
  UI.Show(view.far, view.ranks and not TP.AtAuction() and not TP.Owns("auction"))
  list.selected = view.chosen

  if view.dirty then
    list:Set(view.rows, view.fresh)
    view.dirty, view.fresh = false, false
  else
    list:Redraw()
  end

  if wish then
    RefreshSide()
    view.empty:SetText(#view.rows > 0 and "" or #TP.Tomes() == 0 and "Ebonhold's own addon isn't loaded, so I don't know any tomes." or EMPTY)
  end

  view.none:SetText(#view.rows > 0 and "" or #TP.Tomes() == 0 and "Ebonhold's own addon isn't loaded, so I don't know any tomes."
    or view.show == "wish" and EMPTY
    or view.show == "sale" and "None that I know of. Press Scan all at the auction house." or "No tome fits.")
  UI.Show(view.box, not open and not wish)

  if not view.ranks then
    RefreshImport()
  end

  RefreshFoot(view)
end

-- opening the page at the auction house is enough to get the prices
local function Show(view)
  wishedAt, view.turn, import.open = -9, nil, false
  Wish()

  -- the wishlist first, if there is something on it
  if not view.seen and not view.ranks and not next(wishes) and #people < 2 then
    view.show = "all"
  end

  view.seen = true

  if TP.AtAuction() and not TP.ScanBusy() and time() - (TP.realm.tomesAt or 0) > FRESH then
    Check(true)
  end
end

-- a column of boxes or buttons in the rows of the list that shows, from the first one to the last
local function Column(name)
  local top, low

  for _, row in ipairs((search.wishes:IsVisible() and search.wanted or search.wide).rows) do
    if row[name] and row[name]:IsVisible() then
      top, low = top or row[name], row[name]
    end
  end

  return top and { top, low } or nil
end

for _, one in ipairs({
  { "tomes", "TomeSearch", "INV_Misc_Book_09", 5, search, "The Echo tomes that your builds still need, and what they cost. A lasso waits for a good price." },
  { "ranks", "TomeRanks", "INV_Misc_Book_11", 6, ranks, "All tomes by price, or by how many builds want them. It says where each one drops, and whether it's worth its price." },
}) do
  local view = one[5]

  TP.Page({
    name = one[1], title = one[2], icon = one[3], place = one[4], about = one[6],
    build = function(page) Build(view, page) end,
    refresh = function() Refresh(view) end,
    show = function() Show(view) end,
    parts = view.ranks and function() return { list = view.box, foot = view.foot } end or function()
      return { side = view.side, list = view.wishes:IsVisible() and view.wishes or view.box, import = view.import, scan = view.check,
        foot = view.foot, most = Column("most"), lasso = Column("lasso"), ways = { view.choice.buttons[1], view.choice.buttons[4] },
        lassos = TP.CountLassos(), show = view.show }
    end,

    -- how many tomes of the wishlist are for sale, as far as somebody has looked in the last hour
    news = not view.ranks and function()
      local count = 0

      Wish()

      for item in pairs(wishes) do
        local price = TP.Price(tostring(item))

        if price and price.count > 0 and time() - price.when < TODAY then
          count = count + 1
        end
      end

      return count > 0 and UI.GREEN .. count .. "|r" or ""
    end or nil,
  })
end

-- the wishlist in numbers: how many tomes are missing, how many of those are for sale, and the lowest price
function TP.WishNews()
  local missing, sale, low = 0, 0, nil

  Wish()

  for item in pairs(wishes) do
    local price = TP.Price(tostring(item))

    missing = missing + 1

    if price and price.count > 0 and time() - price.when < TODAY then
      sale, low = sale + 1, math.min(low or price.low, price.low)
    end
  end

  return missing, sale, low
end

TP.Lines.tomes = function()
  local missing, sale = TP.WishNews()
  local out = 0

  for _ in pairs(TP.me.lasso) do
    out = out + 1
  end

  return out > 0 and format("%s%s out|r", UI.GREEN, TP.Plural(out, "lasso")) or missing == 0 and "Your wishlist" or sale > 0 and format("%s%d|r of %d for sale", UI.GREEN, sale, missing) or format("%d missing", missing)
end

-- Straight to the tomes that the build that you follow is missing, from another addon
function TP.BuyTomes()
  TP.GoHouse("tomes", function()
    TP.ShowWishes()
    wishedAt = -9
    Wish()
    search.who, search.build = TP.name, nil

    for _, one in ipairs(people) do
      for _, build in ipairs(one.me and one.builds or {}) do
        search.build = build.bull and build.id or search.build
      end
    end

    if not TP.AtAuction() then
      TP.Tell("Go to an auctioneer to buy them. With the Toolbelt's auction house from Ebonhold's shop it opens from here.", true)
    end
  end)
end

-- the wishlist, for the walkthrough
function TP.ShowWishes()
  search.show, search.turn, search.fresh, import.open = "wish", nil, true, false
  TP.Changed()
end

