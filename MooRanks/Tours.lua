-- What the walkthroughs of MooRanks show, step by step in the real window. The engine for it is Walk.lua, and the button for it is at the top of the window.

local ADDON, MR = ...

local function CanChange() return IsGuildLeader() end
local function CanMove() return CanGuildPromote() or CanGuildDemote() end
local function CanRemove() return CanGuildRemove() end

local TOURS = {
  { name = "ranks", title = "Ranks: add, remove, sort", page = "ranks", steps = {
    { at = { "rows" }, title = "Your guild's ranks", text = "From the guild master down to the lowest one, with how many members each of them has. The game itself can only add a rank at the very end." },
    { at = { "add" }, title = "A new rank, anywhere", skip = function() return not CanChange() end, done = function(now, before) return now.kind == "new" and before.kind ~= "new" end,
      text = "Click the rank above the new one. \"New rank below\" in its row puts one right there, and everybody keeps their rank, with its name and its rights. Click it: nothing happens to your guild yet." },
    { at = { "name", "form" }, title = "Its name", skip = function() return not CanChange() end, text = "Up to 15 letters. With ten ranks already it needs one that nobody is in: it takes that one from its old place." },
    { at = { "rights", "form" }, title = "Its rights", skip = function() return not CanChange() end, text = "It starts with the rights of the rank above or below it, bank tabs included. You can change them later in the game's Guild "
      .. "Control." },
    { at = { "tell", "form" }, title = "Tell the guild first", skip = function() return not CanChange() end, text = "Everybody online sees a line in the chat for each member who's moved. With this tick a message in the guild chat says "
      .. "why. Hold the mouse on it to read that." },
    { at = { "start", "form" }, title = "And go", skip = function() return not CanChange() end, text = "It shows how many members have to move and how long that takes. Hold the mouse on the number to see who goes where. After your click it works by itself, and you can go on playing." },
    { at = { "remove", "rows" }, title = "Remove a rank", text = "\"Remove\" stands in the row of the rank that you've picked. Its members go one rank up or down, whichever you choose, and all other ranks keep their names and rights." },
    { at = { "strip" }, title = "What's going on", text = "While it works you see here how far it is, with a button to stop. When all of it is done, the line is green and has a tick. \"Put it back\" takes all of it back, and after a crash or a reload \"Continue\" goes on." },
  } },
  { name = "people", title = "Members: promote and demote many", page = "people", steps = {
    { at = { "filters" }, title = "Find the right ones", text = "By rank, by level, by a name or a note, and by how many days somebody hasn't been online. All of them together work, too: \"Trial, offline for 30 days or more\"." },
    { at = { "heads" }, title = "Sort them", text = "Click Name, Level, Rank or Last online. A second click turns the order around." },
    { at = { "list" }, title = "Tick them", text = "One click on a line ticks somebody. You can only tick those whose rank is below yours." },
    { at = { "all" }, title = "Or all at once", text = "\"Tick all shown\" ticks everybody who fits the filters. Those with a tick stay ticked when you look for somebody else." },
    { at = { "moves" }, title = "Move them", text = "One rank up, one rank down, or straight to a certain one. It says who goes where and asks before it begins, and it does as many at a time as the server allows." },
    { at = { "out" }, title = "Those who don't come any more", skip = function() return not CanRemove() end, text = "Type a number at \"Offline for\", tick who shall go, and this button removes them from the guild. It says who that is and asks "
      .. "every time, because that can't be put back." },
    { at = { "strip" }, title = "Changed your mind?", text = "\"Put it back\" brings everybody back to the rank that they had before. Whoever was promoted by somebody else meanwhile stays there." },
  } },
}

-- window, ranks and people: the frames of Window.lua. low: the piece at the bottom where it says what's going on, go(page): opens one, form(): what the form at the right is for
function MR.Walkthroughs(own)
  local form = own.ranks.form

  local function All(list, what)
    local all = {}

    for _, one in ipairs(list) do
      if one:IsShown() then
        all[#all + 1] = what and one[what] or one
      end
    end

    return all
  end

  return MR.NewWalk({ name = ADDON, art = own.art, hand = "Point", top = own.top, tours = TOURS, window = function() return own.window end, shows = function(page)
    return own.window:IsVisible() and not own.window.folded and own.window.page == page
  end, go = function(page)
    own.window:Show()

    if own.window.folded then
      own.window:Fold(false)
    end

    own.go(page)
  end, title = function(page) return page == "ranks" and "the ranks" or "the members" end, parts = function(page)
    local kind = own.form()

    if page == "ranks" then
      return { page = own.ranks, line = own.window.tabs.ranks, rows = All(own.ranks.rows), add = own.ranks.Shown("add"), remove = own.ranks.Shown("remove"), form = form, name = kind == "new" and { form.nameLabel,
        form.name, form.place } or nil, rights = kind == "new" and All(form.choices) or nil, tell = kind and form.tell or nil, start = kind and form.start or nil, strip = own.low, kind = kind }
    end

    local people = own.people

    return { page = people, line = own.window.tabs.people, filters = { people, 18, 3, own.wide - 36, 26 }, heads = { people.heads.name, people.heads.level, people.heads.rank, people.heads.away }, list = All(people.rows),
      all = { people.all, people.clear }, moves = { people.up, people.down, people.go }, out = people.out, strip = own.low }
  end, seen = function()
    MR.db.walked = type(MR.db.walked) == "table" and MR.db.walked or {}

    return MR.db.walked
  end })
end
