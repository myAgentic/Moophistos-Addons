-- What you've put in front on the bar with the modules: your favorites, which have a star, and the quick functions. A quick function starts one of the activities of Activity.lua: that one wakes the
-- modules that belong to it and lets the others rest. So nothing is switched on or off in here. Both can also be on a small bar of their own, which is the favorites bar.

local _, BN = ...

local UI = BN.UI
local sub = string.sub

local Stars = {}

BN.Stars = Stars
UI.STAR = BN.ART .. "Star"              -- white, it gets its gold where it's used

-- the page that belongs to an activity, and the word in the simple looks when it has none
local PAGES = { level = "level", dungeon = "raids", board = "routes", portal = "portal", farm = "farm", craft = "crafts", collect = "stable" }
local SHORT = { dungeon = "Dungeons", board = "Call board", farm = "Farm", craft = "Professions" }   -- the others are short already
local DICE = "Interface\\Icons\\INV_Misc_Dice_01"

-- the names of them, in the order in which they've been chosen: "routes", or "do:portal"
local function List()
  return BN.Under(BN.db, "barstars")
end

function Stars.Has(key)
  for index, one in ipairs(List()) do
    if one == key then
      return index
    end
  end
end

function Stars.Quick(key)
  return sub(key, 1, 3) == "do:"
end

function Stars.Set(key, on)
  local at = Stars.Has(key)

  if on and not at then
    table.insert(List(), key)
  elseif at and not on then
    table.remove(List(), at)
  end

  BN.Modules.Fill()
  BN.Changed()
end

function Stars.Toggle(key)
  Stars.Set(key, not Stars.Has(key))
end

-- it isn't switched off, and only has nothing to do in the activity that's on
function Stars.Rests(name)
  return BN.Activity ~= nil and BN.Activity.Rests ~= nil and BN.Activity.Rests(name) and true or false
end

-- the favorite modules, without those that are switched off or that somebody hasn't heard of yet
function Stars.Pages()
  local there, list = {}, {}

  for _, page in ipairs(BN.AllPages()) do
    there[page.name] = (BN.Switch.On(page.name) or Stars.Rests(page.name)) and not BN.School.Holds(page.name) and page or nil
  end

  for _, key in ipairs(List()) do
    list[#list + 1] = there[key]
  end

  return list
end

-- Quick functions

-- the page that one of them opens
local function Page(key)
  local name = PAGES[key]

  -- without the Tradesman Panel the page with the professions only says where to get it
  if name == "crafts" and not BN.Switch.There("crafts") then
    name = "path"
  end

  return name and BN.HasPage(name) and name or nil
end

function Stars.All()
  return BN.Activity and BN.Activity.LIST or {}
end

-- those on the bar. While one of them is on, the way back is there, too.
function Stars.Doing()
  local list, back = {}, nil

  for _, key in ipairs(List()) do
    for _, one in ipairs(Stars.All()) do
      if key == "do:" .. one.key then
        list[#list + 1] = one
      end
    end
  end

  for _, one in ipairs(Stars.All()) do
    back = one.key == "everything" and one or back
  end

  if list[1] and back and Stars.Now() ~= "everything" and not Stars.Has("do:everything") then
    list[#list + 1] = back
  end

  return list
end

-- is a favorite there already, as one of these quick functions? It opens the same window.
function Stars.DoneBy(name, quick)
  for _, one in ipairs(quick) do
    if Page(one.key) == name and one.key ~= "everything" then
      return true
    end
  end

  return false
end

-- does a quick function have the star of its module?
function Stars.Starred(one)
  local name = Page(one.key)

  return name and Stars.Has(name) and true or false
end

-- the one that's on, and the one that waits for the end of a fight
function Stars.Now()
  if BN.Activity then
    return BN.Activity.Now()
  end

  return "everything"
end

-- what the tabs depend on, as one word
function Stars.State()
  local names = { (Stars.Now()), BN.opt.favbar and "+" or "-" }

  for _, page in ipairs(BN.Pages()) do
    names[#names + 1] = page.name
  end

  return table.concat(names, " ")
end

-- A click on one: it starts, and its window opens. When it's on already the click opens its window or closes it. In a fight it waits, and then no window opens.
function Stars.Do(key)
  local name, open = Page(key), true
  local now, waits = Stars.Now()

  if now ~= key or waits then
    open = BN.Activity.Do(key) == "now"
  elseif name and BN.PageOpen(name) then
    BN.ClosePage(name)
    open = false
  end

  if open and name then
    BN.OpenPage(name)
  end

  BN.Modules.Fill()
  BN.Changed()
end

-- its look on the bars: like the module that it opens, with an arrow in front of its word
function Stars.Sign(one)
  local like = BN.BARSIGNS[PAGES[one.key]] or { one.key == "everything" and 15 or nil, 0.22, 0.24, 0.285, icon = one.key ~= "everything" and DICE or nil }

  return { like[1], like[2], like[3], like[4], SHORT[one.key] or one.name, icon = like.icon, before = true }
end

-- The lists to choose from. They come back after each click, so that one can choose several.

local proxy

local function Show(owner, get, first)
  proxy = proxy or MooSize.Frame("Frame", nil, UIParent)
  proxy:SetParent(owner)
  proxy:ClearAllPoints()
  proxy:SetAllPoints(owner)

  function proxy.set(key)
    local at = proxy.menu.first

    Stars.Toggle(key)
    Show(owner, get, at)
  end

  proxy.menu = UI.Menu(proxy, get(), nil, 170)

  if proxy.menu and first then
    proxy.menu:Draw(first)
  end
end

-- the modules with a tick at the favorites
function Stars.Pick(owner)
  Show(owner, function()
    local list = {}

    for _, page in ipairs(BN.Pages()) do
      list[#list + 1] = { page.name, page.title .. (page.second and " " .. page.second or ""), page.tip, Stars.Has(page.name) and true or false }
    end

    return list
  end)
end

function Stars.PickQuick(owner)
  Show(owner, function()
    local list = {}

    for _, one in ipairs(Stars.All()) do
      list[#list + 1] = { "do:" .. one.key, one.name, one.tip, Stars.Has("do:" .. one.key) and true or false }
    end

    return list
  end)
end

-- what the right-click on the end of a bar has about them. own: on the favorites bar
function Stars.Lines(own)
  local list = { { "pick", "Pick your favorites", "Modules that you use most. They get a star and stand in front." } }

  if Stars.All()[1] then
    list[2] = { "quick", "Add quick functions", "One click brings the modules for what you want to do, pauses the others, and opens the right window." }
  end

  if not own then
    list[#list + 1] = { "favbar", BN.opt.favbar and "Hide the favorites bar" or "Show the favorites bar", "A small bar of its own with only your favorites and quick functions. Fold this one up, or hide it." }
  end

  return list
end

function Stars.Chosen(value, head)
  if value == "pick" then
    Stars.Pick(head)
  elseif value == "quick" then
    Stars.PickQuick(head)
  elseif value == "favbar" then
    Stars.SetBar(not BN.opt.favbar)
  end
end

function Stars.SetBar(on)
  BN.opt.favbar = on and true or false
  BN.Modules.Fill()
  BN.Changed()
end
