-- The modules under headings. In the overview the menu shows the headings from the seventh module on, and one of them is unfolded; "All in one list" below it brings the long list back. The small bar
-- keeps a tab for each module, because a heading would cost it one more click. Whoever wants that anyway gets it with a right-click on the bar: then there's one tab for each heading, and a click on it
-- lists its modules. The two don't belong together, and the settings have a tick for each.

local _, BN = ...

local Heads = {}

BN.Heads = Heads

-- { key, title, his picture, its modules in their order, words, the one whose sign it has in the simple looks }
local LIST = {
  { "way", "What to do", 27, { "goals", "level", "routes", "mooquest", "portal", "raids", "bossmods", "school" }, "The way from level 1 up to the highest Torment, and what pays the most today.", "goals" },
  { "hero", "Your character", 3, { "tomes", "tree", "web", "meter", "maker", "mooui", "elv" }, "Your build, your skill tree, your Echoes, how much damage all of that does, and how your screen looks.", "tomes" },
  { "gold", "Gold and things", 7, { "panel", "crafts", "path", "fishing", "money", "farm", "herdbook", "belt" }, "Buying, selling, crafting, and where to get things.", "panel" },
  { "extra", "Fun and people", 13, { "chat", "ranks", "casino", "frost" }, "Your chats, your guild, the Cowsino, and what an event brings.", "chat" },
  { "long", "Collecting", 22, { "medals", "stable", "moodex", "zoo" }, "What takes a while: achievements, mounts and companions.", "medals" },
}

local MANY = 7                          -- so many modules have to be on
local of = {}                           -- name of a page -> its heading

for _, head in ipairs(LIST) do
  for _, name in ipairs(head[4]) do
    of[name] = head
  end
end

Heads.LIST = LIST

-- the menu of the overview. Nobody needs headings for a few modules.
function Heads.On()
  return BN.opt.headings and #BN.Pages() >= MANY or false
end

-- the small bar
function Heads.OnBar()
  return BN.opt.barheads and true or false
end

-- the heading of a page. What doesn't have one is optional.
function Heads.Of(name)
  return of[name] or LIST[4]
end

-- the modules under a heading that are on, in their order
function Heads.Pages(head)
  local list, there = {}, {}

  for _, page in ipairs(BN.Pages()) do
    if Heads.Of(page.name) == head then
      there[page.name] = page
    end
  end

  for _, name in ipairs(head[4]) do
    list[#list + 1], there[name] = there[name], nil
  end

  for _, page in ipairs(BN.Pages()) do
    list[#list + 1] = there[page.name]
  end

  return list
end

-- the one that's unfolded in the overview
function Heads.Open()
  for _, head in ipairs(LIST) do
    if head[1] == BN.opt.head then
      return head
    end
  end
end

-- a click on a heading there: unfolds it, or folds it up again
function Heads.Unfold(head, on)
  BN.opt.head = (on or Heads.Open() ~= head) and head[1] or ""
  BN.LayoutDoors()
  BN.Changed()
end

function Heads.Set(on)
  BN.opt.headings = on and true or false
  BN.LayoutDoors()
  BN.Changed()
end

function Heads.SetBar(on)
  BN.opt.barheads = on and true or false
  BN.Modules.Fill()
  BN.Changed()
end
