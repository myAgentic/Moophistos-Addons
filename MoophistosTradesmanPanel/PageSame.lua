-- "For all characters": which settings and lists count for every character, and which ones this realm or this character has for itself. What's behind it is in Same.lua. The page Settings has a button for it, and
-- /mtp characters opens it, too.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI, Same = TP.UI, TP.Same
local concat, format = table.concat, string.format

local WIDE, TOP, ROW = 560, 78, 42

Same.Account({ "terms", "soldshare" })

Same.Group({ key = "options", title = "All settings", options = true,
  tip = "Every tick and number: how long auctions run, what the vendor gets by itself, what happens at a bank and a mailbox, and where the windows are. The gold that each character keeps has its own box in Moo's Piggy Bank." })
Same.Group({ key = "sales", title = "What I sell", lists = { "ticks", "stacks" }, realm = true,
  tip = "The ticks on the page Sell, and the size of a stack for each thing. Prices always belong to their realm." })
Same.Group({ key = "keeps", title = "What I keep", lists = { "choice", "noask" }, realm = true, care = true,
  tip = "Things that you keep with a right-click in My bags, those that you've let go of, and what \"Clear out\" doesn't offer again." })
Same.Group({ key = "auto", title = "Auto-sell list and Moo Delete", lists = { "auto", "anyway" }, realm = true, care = true,
  tip = "What's sold, disenchanted or deleted by itself, and what goes although something speaks for keeping it." })
Same.Group({ key = "bank", title = "What stays out of the bank", lists = { "stays" },
  tip = "Things that the Piggy Bank leaves in the bags." })
Same.Group({ key = "plan", title = "Make it or buy it", lists = { "planpick" },
  tip = "What you've chosen for parts in the crafting queue." })

local window
local part = {}

local function Draw()
  if not window or not window:IsShown() then
    return
  end

  for index, row in ipairs(part.rows) do
    local group = Same.groups[index]

    row.wide:Refresh()

    if row.realm then
      UI.Show(row.realm, Same.Realms() or Same.Level(group.key) == "realm")
    end
  end
end

local function Done()
  TP.Turn()
  TP.Changed()
  Draw()
end

local function Choose(group, level)
  if level == Same.Level(group.key) then
    return
  elseif Same.Again(group.key, level) then
    UI.Ask({ false, "Take the other settings?" }, level == "all" and "This character has settings of its own. They stay here, and they're back when you choose \"Only this one\" again.\n\nThe game loads its interface again for that."
      or "This character had settings of its own before. They come back now.\n\nThe game loads its interface again for that.", "Yes, load it", function()
      Same.Set(group.key, level)
      ReloadUI()
    end, "Cancel")
  elseif group.care and level ~= "me" then
    -- what's on those lists goes by itself, so nobody gets another one without a word
    UI.Ask({ false, "Take the other list?" }, format("\"%s\" decides what's sold or deleted. This character goes by the other list from now on, and the one that it has now stays saved.", group.title), "Yes", function()
      Same.Set(group.key, level)
      Done()
    end, "Cancel")
  else
    Same.Set(group.key, level)
    Done()
  end
end

local function Push()
  UI.Ask({ false, "The same for all characters?" }, format("What %s has counts for all of your characters and realms from now on: all settings, and the lists of what you sell, keep and delete.\n\nWhat another character or realm had for itself "
    .. "isn't lost: choose \"Only this one\" or \"This realm\" there, and it's back.", TP.name), "Yes, for all", function()
    Same.Push()
    TP.Say("All of your characters have the same settings now.")
    Done()
  end, "Cancel")
end

local function Build()
  window = UI.Popup("TradesmanPanelSame", WIDE, TOP + #Same.groups * ROW + 84, "For all characters")

  UI.Label(window, "GameFontHighlightSmall", 20, -42, WIDE - 40):SetText("What you set up once counts for every character, at the auction house and everywhere else. Here you choose what this one has for itself.")
  part.rows = {}

  for index, group in ipairs(Same.groups) do
    local box = UI.Box(window, 14, -TOP - (index - 1) * ROW, WIDE - 28, ROW - 6)
    local get, set = function() return Same.Level(group.key) end, function(level) Choose(group, level) end
    local options = { { "all", "All characters", 104 }, { "me", "Only this one", 104 } }

    if group.realm then
      table.insert(options, 1, { "realm", "This realm", 84 })
    end

    UI.Label(box, "GameFontHighlight", 10, -11, 204):SetText(group.title)
    box:EnableMouse(true)
    UI.Tip(box, group.title, group.tip)

    local row = { wide = UI.Choice(box, WIDE - 28 - 218 - (group.realm and 88 or 0), -7, options, get, set) }

    row.realm = group.realm and row.wide.buttons[1] or nil
    part.rows[index] = row
  end

  local y = -TOP - #Same.groups * ROW - 2

  UI.Label(window, "GameFontDisableSmall", 20, y - 4, WIDE - 40):SetText("Wishlists, lassos, the crafting queue and what you offer always belong to the character that they're for.")
  UI.Quiet(UI.Push(window, format("Use what %s has on all characters", TP.name), 20, y - 36, WIDE - 40, Push))
end

function TP.ShowSame()
  if not window then
    Build()
  end

  window:Show()
  window:Raise()
  Draw()
end

-- once after the update, and only to whoever has a character or a realm that's different
TP.OnStart(function()
  local apart = Same.Apart()

  if apart[1] and not TP.me.saidsame then
    TP.me.saidsame = true

    local names = {}

    for index, group in ipairs(apart) do
      names[index] = group.title
    end

    TP.After(14, function()
      TP.Say("Your settings count for all characters now. This one was set up differently, so it keeps its own: %s. /mtp characters changes that.", concat(names, ", "))
    end)
  end
end)
