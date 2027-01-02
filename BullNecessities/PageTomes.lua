-- The page By the Tomes: builds at the left, and at the right what a build wants: Echoes in order, talents, skills, gear, affixes, stats and a type of
-- armor. One reads it first. What changes a build only shows after a click on Edit. The tabs Gear and Skills are in ViewGear.lua and ViewSkills.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Skin = MooSkin
local UI, Echoes, Grades, Share, Talents = BN.UI, BN.Echoes, BN.Grades, BN.Share, BN.Talents
local floor, max, min = math.floor, math.max, math.min
local format, find, lower, gsub, match = string.format, string.find, string.lower, string.gsub, string.match

local SIDE, MAIN = 190, 452
local LEFT = SIDE + 10                  -- where the right part begins
local ROWS, HIGH = 9, 22
local LOCK = 203                        -- where the padlock of an Echo is while you change a build
local MOST = 80                         -- so often an Echo can be asked for, that's what fits into the code of a build
local LOOKING = 30                      -- seconds for others to answer

local page = { name = "tomes", title = "By the Tomes", plain = "builds, Echoes", moo = 3, hat = "HatTomes", tip =
  "Builds: which Echoes, talents, affixes, stats and armor you want. It takes the right Echoes for you when you level up, and rolls again for the ones that are missing." }

local part = {}
local where = "mine"                    -- mine or others
local tab = "echoes"                    -- echoes, talents, skills, gear, affixes, stats or swap
local source, classes = "all", "all"    -- whose builds Others shows, and for which classes Yours does
local order = "moo"                     -- what comes first in Others
local wanted = ""                       -- and what you search for there
local whose                             -- the class whose builds Others shows, nil for yours
local kind = 0                          -- which kind of affixes shows, 0 for all of them
local chosen                            -- the number of the build that you look at
local preview, previewOf                -- a build that isn't saved here, and what it's from
local away                              -- the one that you've looked at when you went to the auction house
local rated, ratedFor, ratedAt          -- the ratings of the build that shows, which one that was, and its state then
local realOf                            -- { build, what its player really presses }, when somebody has been asked, see Live.lua
local editing = false
local browsing = false                  -- while you edit: does it show what you could add, or what's in it?
local words = ""                        -- what you've typed to add something
local askedAt = -LOOKING                -- when we've asked for the builds of others

page.running = function() return BN.MyOwn.Takes() and BN.Build() ~= nil end
page.has = function() return Echoes.OrbWords() end

-- the hidden channel stays open while somebody looks at the builds of others
function BN.TomesView()
  return where == "others" and "shared" or where
end

local function Whose()
  return whose or BN.class
end

-- the classes for a dropdown, yours first
local function Classes()
  local list = {}

  for class, name in pairs(BN.CLASSES) do
    list[#list + 1] = { class, name }
  end

  table.sort(list, function(a, b)
    if (a[1] == BN.class) ~= (b[1] == BN.class) then
      return a[1] == BN.class
    end

    return a[2] < b[2]
  end)

  for _, one in ipairs(list) do
    local color = RAID_CLASS_COLORS[one[1]] or { r = 1, g = 1, b = 1 }

    one[2] = format("|cff%02x%02x%02x", color.r * 255 + 0.5, color.g * 255 + 0.5, color.b * 255 + 0.5) .. BN.Tongue(one[2]) .. "|r"
  end

  return list
end

-- the build at the right, and whether it's one of yours
local function Shown()
  if preview then
    return preview, false
  elseif where == "others" then
    return nil, false
  end

  local build = chosen and BN.BuildById(chosen) or BN.Build() or BN.Builds()[1]

  return build, build ~= nil
end

local function Write()
  words = ""
  part.add:Write("")
end

-- somewhere else, and whoever comes back still wants to look at the same build
local function Away(run)
  away = preview
  run()
end

local function Pick(build, edit)
  where, chosen, preview, previewOf, editing = "mine", build and build.id or nil, nil, nil, edit or false
  browsing = editing and build ~= nil and #build.echoes == 0
  Write()
end

-- one: its entry in the list with the ratings, when it has them
local function LookAt(build, source, one)
  preview, previewOf, rated, tab, editing = BN.Mend(build), source, one, "echoes", false
  ratedFor = one and preview or nil
  Write()
end

-- somebody else has a build to show. real: what its player really presses, see ViewSkills.lua
function BN.ShowBuild(build, key, real)
  BN.OpenPage("tomes")
  where = "others"
  LookAt(build, key)
  realOf = real and { preview, real } or nil
  BN.Changed()
end

local function Looking()
  return GetTime() - askedAt < LOOKING
end

local function AskOthers()
  askedAt = GetTime()
  BN.Channel.Want()
  BN.AskEbonholdBuilds()
  BN.After(LOOKING + 0.5, BN.Changed)
end

-- what following a build means, right after the click on it
local function SayFollowing()
  BN.Say(not BN.MyOwn.Takes() and "The pointer says which Echoes of \"%s\" to pick." or BN.opt.ask and "When you level up I pick the Echoes of \"%s\". Each one waits for your click." or
    BN.opt.grace > 0 and "When you level up I take the Echoes of \"%s\" for you, the highest on its list first. You see each one %d seconds before, with a No." or
    "When you level up I take the Echoes of \"%s\" for you at once, the highest on its list first. The chat says which one, and why.", BN.Build().name, BN.opt.grace)
end

local function Import()
  -- the build that one looks at, as long as it's one that can be changed
  local mine, own = Shown()

  UI.CodeBox("Paste a build", "A short code like #K7F3QM out of the chat, a code of this addon (BULL1), an in-game code of Ebonhold (EBH1, also on project-ebonhold.com/builds), a code of EchoPicker (EP1, EP2), or a link of "
    .. "Ebonhold's Echo Builder or Talent Calculator.", nil, "Take it", function(text)
      local short = BN.Links.Find(text)

      -- a short code, or a line of the chat with one: whoever has that build is asked
      if short then
        BN.Links.Open(short)
        return
      end

      local build = BN.ReadBuild(text)

      if not build and find(text, "project%-ebonhold%.com/builds") then
        UI.CodeWarn("An addon can't open websites. On that page click \"Copy in-game code\", and paste the code here.")
        return false
      elseif not build then
        UI.CodeWarn("I can't find a build in that. It has to begin with BULL1, EBH1 or EP2, or be a link of the Echo Builder or the Talent Calculator.")
        return false
      end

      BN.Mend(build)

      -- talents alone may belong to the build that's open
      if own and mine and build.talents and #build.echoes + #build.affixes + #build.stats == 0 and build.class == mine.class then
        UI.Ask({ false, "Where do these talents go?" }, format("%s. They can go into %s, or become a new build.", (Talents.Short(build.talents)), mine.name), "Into this build", function()
          mine.talents = build.talents
          BN.Touch(mine)
          Pick(mine)
          tab = "talents"
        end, "A new build", false, function() Pick(BN.AddBuild(build)) end)
        return
      end

      Pick(BN.AddBuild(build))
    end)
end

-- Three small signs at the end of a row: up, down and away. They only show on the line under the mouse, and the last one keeps away from the others, because it takes something out.
local SIGN, APART = 20, 12              -- how large they are, and how far away the last one is
local under                             -- the row under the mouse
local gone                              -- what was taken out last: { build, list, what, place, name }

-- a veil over something that one can click, while the mouse is on it
local function Lit(button)
  Skin.Fill(UI.Soft(button, "HIGHLIGHT", 4), "veil", 0.14)
end

local function Signs(row)
  for index, button in ipairs(row.movers) do
    UI.Show(button, row.moves and under == row and (index == 3 or row.moves ~= "out"))
  end
end

-- on: true for all three, "out" for only the last one, and false for none
local function Moving(row, on)
  row.moves = on
  Signs(row)
end

-- apart: less room between them, where there's little
local function Movers(row, right, list, apart)
  row.movers = {}

  for index, one in ipairs({ { "Up", -1, "One up", "Shift-click: all the way to the top. Or take the whole line with the mouse and pull it to where you want it." },
    { "Down", 1, "One down", "Shift-click: all the way to the bottom. Or take the whole line with the mouse and pull it to where you want it." }, { "Cross", 0, "Take it out", "This build doesn't want it any more. A click on the line below the list puts it back." } }) do
    local button = CreateFrame("Button", nil, row)

    button:SetPoint("TOPRIGHT", -right - (index < 3 and SIGN + (apart or APART) + (2 - index) * (SIGN + 2) or 0), -1)
    button:SetWidth(SIGN)
    button:SetHeight(SIGN)

    local art = UI.Art(button, one[1], 4, -4, SIGN - 8, SIGN - 8, "OVERLAY")

    Skin.Fill(art, "soft")
    Lit(button)
    button:SetScript("OnClick", function()
      local build = Shown()

      if row.item and build then
        local all = list(build, row.item)

        if one[2] == 0 then
          gone = { build = build, list = all, what = all[row.item.place], place = row.item.place, name = row.item.name }
        end

        if one[2] ~= 0 and IsShiftKeyDown() then
          BN.MoveTo(all, row.item.place, one[2] < 0 and 1 or #all)
        else
          BN.Move(all, row.item.place, one[2])
        end

        BN.Touch(build)
      end
    end)
    UI.Tip(button, one[3], one[4])
    button:Hide()
    row.movers[index] = button
  end
end

-- the rows of a list know when the mouse is on them
local function Watch(list)
  local before = list.onRow

  local function Hook(row)
    row:HookScript("OnEnter", function(self)
      local last = under

      under = self

      if last and last ~= self and last.movers then
        Signs(last)
      end

      Signs(self)
    end)
  end

  for _, row in ipairs(list.rows) do
    Hook(row)
  end

  function list.onRow(row)
    if before then
      before(row)
    end

    Hook(row)
  end
end

-- what was taken out last goes back to where it was
local function PutBack()
  if gone and gone.build == Shown() then
    table.insert(gone.list, min(gone.place, #gone.list + 1), gone.what)
    BN.Touch(gone.build)
  end

  gone = nil
  BN.Changed()
end

-- Left: the builds

local function BuildSide(frame)
  part.where = UI.Choice(frame, 0, 0, { { "mine", "Yours", 93 }, { "others", "Others", 94,
    "Builds for every class, the best ones first: from Ebonhold's website, from other players, and from the Echo journal." } }, function() return where end, function(value)
    where, preview, previewOf, editing = value, nil, nil, false
    Write()

    if value == "others" then
      AskOthers()
    end
  end, 22, true)

  part.whose = UI.Drop(frame, 0, -25, SIDE - 97, Classes, Whose, function(value)
    whose, preview, previewOf = value ~= BN.class and value or nil, nil, nil
  end, 22)
  UI.Tip(part.whose, "Whose builds", "The builds of every class. Yours comes first.")
  part.sorting = UI.Drop(frame, SIDE - 94, -25, 94, BN.Know.ORDERS, function() return order end, function(value) order = value end, 22)
  UI.Tip(part.sorting, "What comes first", UI.SIGNS)
  part.source = UI.Drop(frame, 0, -49, SIDE, function()
    if where == "others" then
      return BN.Know.SOURCES
    end

    -- those of Ebonhold's journal that have been taken off the list
    return { { "all", "All classes" }, { "own", "Only " .. BN.CLASSES[BN.class] }, next(BN.Under(BN.me, "offlist")) and { "off", "Taken off the list" } or nil }
  end, function() return where == "others" and source or classes end, function(value)
    if where == "others" then
      source, preview, previewOf = value, nil, nil
    else
      classes = value
    end
  end, 22)

  part.seek = UI.Input(frame, 0, -73, SIDE, 40, "Name, Echo, affix, talent", function(text) wanted = strtrim(text) end)

  -- two lists: with builds of others there are two more lines above it
  local function Row(row)
    row.dot = UI.Art(row, "Dot", 6, -7, 8, 8, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 19, -4, 160)
    row.text = UI.Line(row, "GameFontHighlightSmall", 19, -16, 160)
    Skin.Ink(row.text, "soft")
    row.ratings = UI.Ratings(row, 7, -17, 43, 12)

    -- every one of yours can be deleted right here
    row.drop = CreateFrame("Button", nil, row)
    row.drop:SetPoint("TOPRIGHT", -13, -7)
    row.drop:SetWidth(19)
    row.drop:SetHeight(19)
    row.drop.art = UI.Art(row.drop, "Cross", 4, -4, 11, 11, "OVERLAY")
    row.drop:SetScript("OnClick", function()
      if row.item and row.item.drop then
        row.item.drop()
      end
    end)
    UI.Tip(row.drop, function() return classes == "off" and "Put it back" or "Delete" end, function()
      return row.item and (classes == "off" and format("%s comes back on the list.", row.item.name) or format("Deletes %s. It asks first.", row.item.name))
    end)
    row.drop:HookScript("OnEnter", function(self) Skin.Fill(self.art, "bad") end)
    row.drop:HookScript("OnLeave", function(self) Skin.Fill(self.art, "faint") end)
    Skin.Fill(row.drop.art, "faint")
  end

  local function Draw(row, item)
    local color = item.class and RAID_CLASS_COLORS[item.class] or { r = 1, g = 1, b = 1 }

    -- a name that somebody has given stays the way it is
    if item.own then
      row.name:SetText(item.name)
    else
      BN.Verbatim(row.name, item.name)
    end

    row.name:SetTextColor(color.r, color.g, color.b)
    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", where == "mine" and 19 or 7, -2)
    row.text:ClearAllPoints()
    row.text:SetPoint("TOPLEFT", where == "mine" and 19 or 7, -17)
    row.text:SetText(item.rated and "" or item.text)
    row.name:SetWidth(item.drop and 138 or 160)
    row.text:SetWidth(item.drop and 138 or 160)
    UI.Show(row.drop, item.drop)
    row.ratings:Set(item.rated)
    UI.Show(row.dot, item.on)
    Skin.Fill(row.dot, "good")
  end

  part.sides, part.lists = {}, {}

  for name, one in pairs({ mine = { -49, 237, 7, 33 }, others = { -97, 189, 6, 31 } }) do
    part.sides[name] = UI.Box(frame, 0, one[1], SIDE, one[2])
    part.lists[name] = UI.List(part.sides[name], 1, -1, SIDE - 2, one[3], one[4], Row, Draw, function(item) item.run() end)
  end

  part.builds = part.lists.mine
  -- all ways to a new one
  part.new = UI.Drop(frame, 0, -292, SIDE, {
    { "new", "An empty one", "You pick everything yourself." },
    { "now", "What I have", "Makes a build out of the Echoes, talents, glyphs and gear that you have right now, with affixes, enchants and gems. Then you can share it." },
    { "import", "Paste a code", "A short code like #K7F3QM out of the chat, a code of this addon, Ebonhold's in-game code from project-ebonhold.com/builds, or a link of the Echo Builder or the Talent Calculator." },
    { "live", "Ask a player", "What does somebody play right now? Players who have Bull Necessities by Moophisto, too, tell everything, talents as well. Of all others you see the gear, and "
      .. "what they do in fights." },
  }, function() end, function(way)
    if way == "new" then
      Pick(BN.NewBuild(), true)
    elseif way == "import" then
      Import()
    elseif way == "live" then
      BN.Live.Open()
    elseif select(2, Echoes.Mine()) == 0 and not Talents.Mine() then
      BN.Say("You have no Echoes and no talents yet. The first ones come when you level up.")
    else
      Pick(BN.BuildFromNow())
    end
  end, 22)
  part.new:Look("plain")
  part.new:Words("New build")
  UI.Tip(part.new, "New build", "An empty one, one out of what you have, or one from somebody else.")
end

-- Deletes one of your own builds, after a question
local function DropOwn(build)
  UI.Ask("Delete this build?", BN.Speak("%s is deleted. Your Echoes stay as they are.", build.name) .. (build == BN.Build() and "\n\n" .. UI.EMBER .. BN.Tongue("It's the one that you follow.") .. "|r" or "") ..
    (build.shared and "\n\n" .. BN.Tongue("Other players don't find it any more, either.") or ""), "Delete it", function()
      local shown = Shown() == build

      BN.DropBuild(build)

      if shown then
        Pick(nil)
        BN.Changed()
      end

      BN.Say("%s is deleted. /bull undo brings it back, until you log out.", build.name)
    end, "Keep it", true)
end

-- The same for one in Ebonhold's Echo journal. The server never deletes a loadout that one can play, so that one only goes off this list.
local function DropTheirs(one)
  local off = BN.Under(BN.me, "offlist")

  if classes == "off" then
    off[one.name] = nil
    classes = next(off) and "off" or "all"
    BN.Changed()
  elseif one.kind == "live" then
    UI.Ask("Take it off the list?", BN.Speak("%s is one of the loadouts that you can play, in Ebonhold's Echo journal. The server never deletes those, so it only goes off this list. The dropdown above it brings it back.", one.name),
      "Take it off", function()
        off[one.name], preview, previewOf = true, nil, nil
        BN.Changed()
      end, "Leave it")
  else
    UI.Ask("Delete this build?", BN.Speak("%s goes out of Ebonhold's Echo journal, too. Nobody can bring it back.", one.name), "Delete it", function()
      if BN.DropEbonhold(one) then
        preview, previewOf = nil, nil
        BN.Say("%s is deleted.", one.name)
        BN.Changed()
      else
        BN.Say("That didn't work. Try it again in a moment.")
      end
    end, "Keep it", true)
  end
end

-- the line for somebody who wants to pick everything himself, in both lists
local function OwnLine()
  return { own = true, name = "Make your own build", class = BN.class, key = "myown", text = "you pick, I explain", tipTitle = "Make your own build", tip = "Nothing is picked, rolled or spent for you. As soon as "
    .. "the three cards come up I tell you about each one: who takes it, what it goes with, and what it's good for. What you take is written down, and in your next life I can pick it for you.",
    run = function() BN.MyOwn.Ask() end }
end

local function Mine()
  local list, off = {}, BN.Under(BN.me, "offlist")

  list[1] = classes ~= "off" and not BN.MyOwn.On() and OwnLine() or nil

  for _, build in ipairs(classes ~= "off" and BN.Builds() or {}) do
    list[#list + 1] = (classes == "all" or build.class == BN.class) and { name = build.name, class = build.class, text = build == BN.MyOwn.Build() and BN.Speak("in the making, %s", BN.Tongue(BN.Plural(#build.echoes, "Echo",
      "Echoes"))) or format("%s, %s%s", BN.CLASSES[build.class], lower(BN.Goal(build.goal)[2]), build.shared and
      ", shared" or ""), on = build == BN.Build(), key = build, run = function() Pick(build) end, drop = function() DropOwn(build) end } or nil
  end

  for _, one in ipairs(BN.EbonholdBuilds()) do
    if one.own and (off[one.name] or false) == (classes == "off") then
      list[#list + 1] = { name = one.name, class = one.class, text = "in Ebonhold's Echo journal", key = one.echoes, run = function() LookAt(BN.FromEbonhold(one), one.echoes) end, drop = function() DropTheirs(one) end }
    end
  end

  return list
end

-- ", leather", or nothing
local function ArmorWord(build, more)
  return build.armor and ", " .. lower(BN.Armor(build.armor)[2]) .. (more or "") or ""
end

-- where a build is from, in a few words
-- how far somebody is in the skill tree's Endless ones
local function Endless(setup)
  local words = BN.Tree.Endless(setup.path, 5)

  return words and "\n\n" .. words .. "." or ""
end

local FROM = { web = "on the website", setup = "at level 80", herd = "shares it", api = "in the game", game = "in the Echo journal" }

-- the ten highest ranked players of the class
local function Leaders()
  local list = {}

  for _, one in ipairs(BN.Know.Leaders(Whose())) do
    local said, theirs = BN.Heard.Of(one.name, one.class), BN.Know.IsShared(one)

    list[#list + 1] = { name = format("%d. %s", one.rank, one.name), class = one.class, key = "top" .. one.name, text = theirs and UI.GREEN .. BN.Tongue("real Echoes") .. "|r" or said and said.talents and UI.GREEN .. BN.Tongue("real talents") .. "|r"
      or format("%d points, gear level %d", one.points, one.level), tipTitle = format("%s, number %d", one.name, one.rank), tip = format("%d points on the season's leaderboard%s, as of December 27, gear level %d. "
      .. "Gear, enchants and stats are real, from the armory.%s", one.points, one.first > 0 and format(", first in %s", BN.Plural(one.first, "place")) or "", one.level, theirs and
      " So are the Echoes, because this player has shared them." or " The Echoes aren't public, so you see a real build of somebody else that goes best with these stats.") .. (said and format(
      "\n\nKnown of this player: %s.", BN.Heard.Words(said)) or ""), run = function()
        LookAt((BN.Know.FromLeader(one)), "top" .. one.name)
        tab = "gear"
      end }
  end

  return list
end

local function Others()
  if source == "top" then
    return Leaders()
  end

  local list = {}
  -- whoever looks for something only wants to see what fits
  local all = source == "all" and wanted == ""

  -- somebody shares it, but it isn't here yet, so nobody knows how good it is
  for _, offer in ipairs(source ~= "all" and source ~= "herd" and {} or Share.List()) do
    if offer.class == Whose() and not Share.Known(offer) and (wanted == "" or BN.Know.By(offer.by, wanted) or BN.Know.By(offer.name, wanted)) then
      local key = "herd" .. offer.by .. ":" .. offer.number

      list[#list + 1] = { name = offer.name, class = offer.class, key = key, text = Share.Waiting(offer) and "asking " .. offer.by .. "..." or format("%s%s by %s", lower(BN.Goal(
        offer.goal)[2]), ArmorWord(offer), offer.by), tipTitle = offer.name, tip = format("%s, %s%s%s, by %s.\nClick to look at it. It's here as long as %s is online.", BN.Plural(
        offer.echoes, "Echo", "Echoes"), offer.talents and "talents " .. offer.talents .. ", " or "", BN.Plural(offer.affixes, "affix", "affixes"), ArmorWord(offer, " armor"), offer.by,
        offer.by), run = function()
          Share.Get(offer, function(build)
            if build then
              LookAt(build, key)
            else
              BN.Say("%s doesn't answer. Try again later.", offer.by)
            end
          end, true)
        end }
    end
  end

  -- yours, so that you see that they're there
  for _, build in ipairs((source ~= "all" and source ~= "herd" or wanted ~= "") and {} or Share.Mine()) do
    local low, trouble = BN.Know.Hidden(build), BN.Channel.Trouble()

    list[#list + 1] = build.class == Whose() and { own = true, name = build.name, class = build.class, key = build, text = trouble and UI.EMBER .. "yours, nobody can see it yet|r" or low and UI.EMBER .. "yours, its rating is too low|r"
      or UI.GREEN .. "yours, shared|r", tipTitle = build.name, tip = trouble or low and format("Its Moo rating is %s, and builds with 4 or less only show when somebody searches for your name. The code always works.", low) or
        format("Every %s with this addon sees it here, as long as you're online.", BN.CLASSES[build.class]), run = function() Pick(build) end } or nil
  end

  local builds, _, about = BN.Know.List(Whose())

  -- the best players have a list of their own, and one should see that it's there
  if all and BN.Know.Leaders(Whose())[1] then
    list[#list + 1] = { own = true, name = "Top Leaderboard Builds", class = Whose(), key = "leaders", text = format("the %d best of this class", #BN.Know.Leaders(Whose())), tipTitle = "Top Leaderboard Builds",
      tip = "What the highest ranked players of this class on the season's leaderboard wear, and what they go for.", run = function()
        source, preview, previewOf = "top", nil, nil
      end }
  end

  local found = {}

  for _, one in ipairs(builds) do
    found[#found + 1] = one
  end

  -- whoever looks for a player finds his builds, good or not
  for _, one in ipairs(wanted ~= "" and about.low or {}) do
    found[#found + 1] = BN.Know.By(one.by, wanted) and one or nil
  end

  for _, one in ipairs(BN.Know.Sorted(found, order)) do
    if (source == "all" or source == one.source) and (wanted == "" or BN.Know.Matches(one, wanted)) then
      list[#list + 1] = { name = one.name, class = one.class, key = one.key, rated = one, text = "", tipTitle = one.name, tip = format("%s %s%s: %s.\n\n%s.\n\nTo get it: %s%s", one.by
        or "Somebody", FROM[one.source], BN.Know.Day(one) and ", " .. BN.Know.Day(one) or "", BN.Know.Why(one), BN.Know.Words(one), BN.Know.CostWords(one.cost), one.said and format("\n\nWith %s.", BN.Heard.Words(one.said)) or one.setup and Endless(
        one.setup) or one.note and one.note ~= "" and "\n\n" .. one.note or ""), run = function()
          LookAt(BN.Know.Fill(BN.Mend(one.build())), one.key, one) end }
    end
  end

  if all then
    table.insert(list, 1, { own = true, name = "Moophisto's pick", class = Whose(), key = "moo", text = "put together for you", tipTitle = "Moophisto's pick", tip = format("Puts a build together: Echoes "
      .. "that most of the others have, without rare tomes, and the stats and gear of the ten highest ranked players of the class.%s", about.poor > 0 and format("\n\n%s with a Moo rating of 4 "
      .. "or less %s left out here.", BN.Plural(about.poor, "build"), about.poor == 1 and "is" or "are") or ""), run = function() LookAt((BN.Know.Make(Whose())), "moo") end })
    table.insert(list, 2, { own = true, name = "Farm alt", class = Whose(), key = "farmalt", text = "Lifeburn first, no tomes", tipTitle = "Farm alt", tip = "For a hero that farms, one for each class: many "
      .. "small creatures quickly, and quickly on to the next ones. Lifeburn comes first and is locked by itself, and none of its Echoes needs a tome. So it works from level 1 on.",
      run = function() LookAt((BN.Know.Make(Whose(), nil, nil, true)), "farmalt") end })

    if Whose() == BN.class and not BN.MyOwn.On() then
      table.insert(list, 3, OwnLine())
    end
  end

  return list
end

local function Sides(build)
  local list = where == "mine" and Mine() or Others()

  part.builds = part.lists[where]
  part.builds.selected = nil

  for name, side in pairs(part.sides) do
    UI.Show(side, name == where)
  end

  for _, item in ipairs(list) do
    if item.key == (preview and previewOf or build) then
      part.builds.selected = item
    end
  end

  part.source:Refresh()
  part.source:ClearAllPoints()
  part.source:SetPoint("TOPLEFT", 0, where == "others" and -49 or -25)
  part.sorting:Refresh()
  part.whose:Refresh()
  UI.Show(part.whose, where == "others")
  UI.Show(part.sorting, where == "others" and source ~= "top")
  UI.Show(part.seek, where == "others" and source ~= "top")
  part.whose:Wide(source == "top" and SIDE or SIDE - 97)
  part.builds:Set(list, where == "mine" and "No build yet.\n\nLook at \"Others\", or make one below." or
    wanted ~= "" and "None of these builds has that. Look at another class, or for something else." or "None from there for this class.\n\nMore are on project-ebonhold.com/builds: copy the in-game code there, and paste it below.")

  -- how many builds there are, without the line that makes one
  return #list - (list[1] and list[1].own and 1 or 0)
end

-- Right: the parts of a build

local SWAP = 8                          -- the place of that tab
local TOP = 5                           -- the highest rank of an affix
local VIEWS = { { "echoes", "Echoes", 53 }, { "talents", "Talents", 53 }, { "glyphs", "Glyphs", 53, "Three major and three minor ones, and what they do." }, { "skills", "Skills", 53,
  "What to press against a boss, and what against many." }, { "gear", "Gear", 53, "What to wear for this build, place by place: gear, enchants, gems and affixes." }, { "affixes", "Affixes", 53 }, { "stats",
  "Stats", 53, "Which stats count most, and which type of armor." }, { "swap", "Swap", 60, "Your Echoes that aren't in this build. Orbs of Lost Memories swap them for what it wants, one after the other." } }

local MAIN_ONES = 6                     -- as many as there can be places for the next life

-- The padlock on a line: gold, and this Echo comes along into your next life. Gray, and it's one of those that the build keeps. While you change the build it marks those.
local function Padlock(row, x)
  local lock = CreateFrame("Button", nil, row)

  lock.y = -4
  lock:SetPoint("TOPLEFT", x, lock.y)
  lock:SetWidth(15)
  lock:SetHeight(15)
  lock.art = UI.Art(lock, "Lock", 1, -1, 13, 13, "OVERLAY")

  Lit(lock)
  lock:SetScript("OnClick", function()
    local item, build = row.item, Shown()

    if not item or not item.wish then
      return
    elseif editing and build then
      local marked = 0

      for _, wish in ipairs(build.echoes) do
        marked = marked + (wish.k and 1 or 0)
      end

      if item.wish.k or marked < MAIN_ONES then
        item.wish.k = not item.wish.k or nil
        BN.Touch(build)
      end
    else
      BN.Locks.Set(item.wish.g, not item.kept)
    end
  end)
  UI.Tip(lock, "For your next life", function()
    local item = row.item or {}

    if editing then
      return "Click: this is one of the important ones of the build, six at most. They're locked first, so that they come along into the next life. Without any mark it goes by what most players of the class lock."
    end

    return (item.kept and "Locked: this Echo comes along into your next life. Click: unlock it." or item.loose and "One of the important ones of this build. You have it, and it isn't locked. Click: lock it." or
      "One of the important ones of this build. It's locked for your next life as soon as you have it.") .. (BN.opt.locks and "" or "\n\n" .. BN.Tongue("The tick for it is off, so nothing is locked by itself."))
  end)
  row.lock = lock
end

-- The arrow on a line: what you have of this Echo can get better. It has the color of the next quality, and opens the two ways to it.
local function Riser(row, x)
  local rise = CreateFrame("Button", nil, row)

  rise:SetPoint("TOPLEFT", x, -4)
  rise:SetWidth(15)
  rise:SetHeight(15)
  rise.art = UI.Art(rise, "Up", 2, -2, 11, 11, "OVERLAY")

  Lit(rise)
  rise:SetScript("OnClick", function()
    if row.item and row.item.wish then
      BN.ShowGrades(row.item.wish.g)
    end
  end)
  UI.Tip(rise, "Upgrade it", function()
    local item, words = row.item or {}, {}

    for quality = 0, 4 do
      local count = item.grades and item.grades[quality]

      words[#words + 1] = count and count .. " " .. Echoes.Color(BN.Tongue(BN.QUALITY[quality]), quality) or nil
    end

    return BN.Speak("You have %s.", table.concat(words, ", ")) .. "\n\n" .. BN.Tongue("Orbs of Lost Memories make it better: a draw costs little and can go wrong, an upgrade costs more and is certain. Click: shows both. It asks before an orb is spent.")
  end)
  row.rise = rise
end

-- how often a build wants an Echo: 0 is as often as you can get it
local function Count(wish, count)
  local build, mine = Shown()

  if build and mine and wish then
    wish.n = max(0, min(MOST, count))
    BN.Touch(build)
  end
end

-- One box to type a number into, for whatever line somebody clicks. It lies on the number there.
local typing                            -- the wish that it's for

local function Typed()
  local wish = typing

  if wish then
    typing = nil
    part.number:Hide()
    Count(wish, tonumber(part.number:GetText()) or 0)
  end
end

local function Type(row)
  local wish = row.item and row.item.wish

  if not wish then
    return
  elseif not part.number then
    part.number = UI.Input(row, 0, 0, 52, 2, "all", nil, Typed)
    part.number:SetHeight(16)
    part.number:SetNumeric(true)
    UI.Fill(part.number, 0.03, 0.02, 0.05, 1)       -- the number that was there before doesn't shine through
    part.number:SetScript("OnEditFocusLost", Typed)
    part.number:SetScript("OnEscapePressed", function(self)
      typing = nil
      self:Hide()
    end)
    -- on to the next line
    part.number:SetScript("OnTabPressed", function(self)
      local place = self.place + (IsShiftKeyDown() and -1 or 1)

      Typed()

      for _, other in ipairs(part.echoes.rows) do
        if other:IsVisible() and other.item and other.item.wish and other.item.place == place then
          return Type(other)
        end
      end
    end)
  end

  typing = nil
  MooSize.Under(part.number, row)
  MooSize.Lift(part.number, row.count:GetFrameLevel() + 3)
  part.number:ClearAllPoints()
  part.number:SetPoint("TOPLEFT", row.count, "TOPLEFT")
  part.number:Write((wish.n or 0) > 0 and tostring(wish.n) or "")
  part.number:Show()
  part.number:SetFocus()
  part.number:HighlightText()
  part.number.place, typing = row.item.place, wish
end

local SwapOver                          -- see below

local function EchoRow(row)
  row.place = UI.Line(row, "GameFontHighlightSmall", 3, -5, 19, "RIGHT")
  Skin.Ink(row.place, "faint")
  row.icon = UI.Icon(row, 27, -3, 16)
  row.name = UI.Line(row, "GameFontHighlightSmall", 49, -5, 166)
  Padlock(row, 217)
  Riser(row, 235)
  -- there are more of it than the build asks for, and something else is missing
  row.over = UI.Button(row, "", 252, -3, 72, function()
    if row.item and row.item.wish then
      SwapOver(row.item.wish.g, row.item.name)
    end
  end, "plain", 16)
  UI.Tip(row.over, function() return BN.Swap.On() and "Stop" or "Swap what's too many" end, function()
    local item = row.item

    return BN.Swap.On() and "The choice that's on the table is yours then." or item and item.over and BN.Speak("Your build asks for %d, and %d more can go. Each goes for an orb, and more orbs roll until something comes that your build still misses. It asks first.", item.have
      and item.asked or 0, item.over) .. (item.overWhy and "\n\n" .. UI.EMBER .. BN.Tongue(item.overWhy) .. "|r" or "") or ""
  end)
  -- while you read it, and while you change it
  row.want = UI.Line(row, "GameFontHighlightSmall", 282, -5, 126, "RIGHT")
  -- what the words say, as a sign: in a list of eighty one sees at once where it's done
  row.sign = UI.Art(row, "Tick", 415, -6, 11, 11, "OVERLAY")
  row.have = UI.Line(row, "GameFontHighlightSmall", 226, -5, 56, "RIGHT")
  row.count = UI.Button(row, "", 288, -3, 52, function(_, which)
    local wish = row.item and row.item.wish

    if not wish then
      return
    elseif which == "RightButton" then
      Count(wish, 0)
    elseif IsShiftKeyDown() then
      Count(wish, (wish.n or 0) + 1)
    elseif IsControlKeyDown() then
      Count(wish, (wish.n or 0) - 1)
    else
      Type(row)
    end
  end, "quiet", 16)
  row.count:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(row.count, "How many you want", function()
    local wish = row.item and row.item.wish
    local echo = wish and Echoes.Echo(wish.g, (Shown() or {}).class)

    return BN.Tongue("Click and type a number from 1 to 80. Tab goes to the next line. Shift-click is one more, Ctrl-click one less, and a right-click is \"all\": as many as you can get.") ..
      (echo and echo.stacks and "\n\n" .. BN.Speak(echo.stacks == 1 and "This one comes once at the most." or "This one comes up to %d times, so more than that changes nothing.", echo.stacks) or "")
  end)
  Movers(row, 6, function(build, item) return item.never and build.never or build.echoes end)
end

-- how many you have of an Echo that comes in several qualities: "3 + 1", each number in the color of its quality. nil for any other.
local function Split(item)
  local words, sum = {}, 0

  for quality = 0, 4 do
    local count = item.grades and item.grades[quality]

    if count then
      words[#words + 1], sum = Echoes.Color(count, quality), sum + count
    end
  end

  -- a build that only takes the better ones doesn't count the others
  return sum > 0 and sum == item.have and table.concat(words, UI.GREY .. " + |r") or nil
end

-- the sign next to that, and its tone. Each has a shape of its own, so that nobody needs to tell colors apart.
local function Sign(item)
  if item.have == nil then
    return nil
  elseif item.banned and not item.full then
    return "Minus", "warn"
  elseif item.full then
    return "Tick", "good"
  elseif item.locked and item.have == 0 then
    return "Cross", "faint"
  end

  return item.have > 0 and "Dot" or "Ring", item.have > 0 and "soft" or "faint"
end

-- how it stands with a wish: "1 of 1", "6, takes more", "0 of 2"
local function State(item)
  local asked = item.wish.n or 0

  if item.have == nil then
    return UI.GREY .. (asked > 0 and asked .. "x" or "as many as you can get") .. "|r"
  elseif item.banned and not item.full then
    return UI.EMBER .. (item.have > 0 and format("%d, rest banished", item.have) or "banished") .. "|r"
  elseif item.have == 0 then
    -- most of them are missing for a long time, so that's quiet
    return UI.GREY .. (item.locked and "no tome yet" or asked > 0 and format("%d of %d", 0, asked) or "0") .. "|r"
  end

  -- some can't come as often as the build asks for them, and then it's as much as there is. The tooltip says so.
  asked = item.full and min(asked, item.have) or asked

  local split = Split(item)

  if split then
    return asked > 0 and BN.Speak("%s of %d", split, asked) or item.full and split or BN.Speak("%s, takes more", split)
  end

  return (item.full and UI.GREEN or UI.WHITE) .. (asked > 0 and format("%d of %d", item.have, asked) or item.have .. (item.full and "" or ", takes more")) .. "|r"
end

-- where something in a build is from: green when it's really that player's
local function Hue(text)
  return (string.find(text, "^Real:") and UI.GREEN or UI.EMBER) .. BN.Tongue(text) .. "|r"
end

-- A line in a list that says where the rest is from. Returns whether it is one.
local function Remark(row, item)
  if not row.remark then
    row.remark = UI.Line(row, "GameFontHighlightSmall", 9, -5, MAIN - 34)
  end

  row.remark:SetText(item.remark and Hue(item.remark) or item.head and UI.GOLD .. item.head .. "|r" or "")

  return item.remark ~= nil or item.head ~= nil
end

local function DrawEcho(row, item)
  if Remark(row, item) then
    for _, line in ipairs({ row.place, row.name, row.want, row.have }) do
      line:SetText("")
    end

    if item.jump then
      row.want:SetText(UI.GREY .. "show them|r")
      UI.Show(row.want, true)
    end

    row.icon:SetTexture(nil)
    UI.Show(row.count, false)
    UI.Show(row.lock, false)
    UI.Show(row.rise, false)
    UI.Show(row.over, false)
    UI.Show(row.sign, false)
    Moving(row, false)

    return
  end

  -- something that this life has lost has more to say at the right
  local wide = item.lost and 206 or 126
  local sign, tone = nil, nil

  if item.wish and not editing then
    sign, tone = Sign(item)
  end

  local edge = sign and 408 or 426

  if row.wide ~= wide or row.edge ~= edge then
    row.wide, row.edge = wide, edge
    row.want:SetWidth(wide)
    row.want:ClearAllPoints()
    row.want:SetPoint("TOPLEFT", edge - wide, -5)
  end

  if item.lost then
    row.place:SetText("")
    row.icon:SetTexture(item.icon)
    row.name:SetText(Echoes.Color(item.name, item.quality) .. (item.count > 1 and " x" .. item.count or ""))
    row.want:SetText(UI.GREY .. item.lost .. "|r")
    UI.Show(row.want, true)

    for _, part_ in ipairs({ row.have, row.count, row.lock, row.rise, row.over, row.sign }) do
      UI.Show(part_, false)
    end

    Moving(row, false)

    return
  end

  local change = editing and not item.never

  -- the columns have names while you change them, and those need some room
  if row.edits ~= editing then
    row.edits = editing
    row.name:SetWidth(editing and 146 or 166)
    row.lock:ClearAllPoints()
    row.lock:SetPoint("TOPLEFT", editing and LOCK or 217, row.lock.y)
  end

  local gold = change and item.wish.k or not editing and item.kept

  UI.Show(row.lock, change or not editing and (item.kept or item.main))
  Skin.Fill(row.lock.art, gold and "goldink" or "faint")
  row.lock.art:SetAlpha((gold or not editing) and 1 or 0.45)
  UI.Show(row.rise, not editing and item.rise)
  UI.Show(row.over, not editing and item.over)

  if item.over then
    local run = BN.Swap.State()
    local mine = run and run.from == item.wish.g

    row.over:Words(mine and "Stop" or BN.Speak("Swap %d", item.over))
    row.over:Usable(mine or not run and not item.overWhy)
  end

  UI.Show(row.sign, sign)

  if sign and row.signed ~= sign then
    row.signed = sign
    row.sign:SetTexture(BN.ART .. sign)
  end

  if sign then
    -- a full circle looks larger than a tick
    row.sign:SetWidth((sign == "Dot" or sign == "Ring") and 7 or 11)
    row.sign:SetHeight((sign == "Dot" or sign == "Ring") and 7 or 11)
    row.sign:ClearAllPoints()
    row.sign:SetPoint("CENTER", row, "TOPLEFT", 420, -11)
    Skin.Fill(row.sign, tone)
  end

  if item.rise then
    row.rise.art:SetVertexColor(Echoes.Tint(item.rise))
  end

  row.place:SetText(item.never and "" or item.place)
  row.icon:SetTexture(item.icon)
  row.name:SetText(item.never and UI.EMBER .. "Never: |r" .. UI.GREY .. item.name .. "|r" or Echoes.Color(item.name, item.quality))
  row.want:SetText(item.never and "" or State(item))
  row.have:SetText(item.never and "" or (item.have or 0) > 0 and UI.WHITE .. item.have .. "|r" or item.locked and UI.GREY .. "no tome|r" or UI.GREY .. "0|r")
  UI.Show(row.want, not editing)
  UI.Show(row.have, editing)
  UI.Show(row.count, change)
  row.count:Words(item.wish and (item.wish.n or 0) > 0 and tostring(item.wish.n) or "all")
  Moving(row, change and true or editing and "out")
end

-- What this life has lost, below everything else: Echoes that were banished, and those that orbs have taken away. One line at the top says how many, and a click on it goes there.
local function Lost(list, at)
  local banished, forgotten = BN.Lives.Banished(), BN.Lives.Forgotten()
  local jump = #list + 2

  local function Add(head, ones, words)
    if ones[1] then
      list[#list + 1] = { head = BN.Tongue(head) }
    end

    for _, one in ipairs(ones) do
      local group = Echoes.Group(one.id)
      local echo = group and Echoes.Echo(group)
      local name, _, icon = GetSpellInfo(one.id)

      list[#list + 1] = { lost = words(one), name = echo and echo.name or name or "?", icon = echo and echo.icon or icon, quality = Echoes.Quality(one.id), count = one.count or 1, spell = one.id, echoid = one.id }
    end
  end

  Add("Banished: they can't come again in this life", banished, function(one)
    return one.level and BN.Speak("at level %d", one.level) or BN.Tongue("in this life")
  end)
  Add("Forgotten with orbs in this life", forgotten, function(one)
    local by = one.by and GetSpellInfo(one.by)

    return by and BN.Speak("at level %d, now %s", one.level, by) or BN.Speak("at level %d", one.level)
  end)

  if banished[1] or forgotten[1] then
    table.insert(list, at, { jump = jump, tip = "Click: goes to the end of this list, where they are.", tipTitle = "Banished and forgotten", head = not forgotten[1] and BN.Speak("This life: %d banished", #banished)
      or not banished[1] and BN.Speak("This life: %d forgotten with orbs", #forgotten) or BN.Speak("This life: %d banished, %d forgotten with orbs", #banished, #forgotten) })
  end
end

-- The line below the Echoes: how many the build asks for, and how many one can have. Too many, full and still room each have a sign and words of their own, so nobody needs to tell colors apart.
local function SumLine(box)
  local line = CreateFrame("Frame", nil, box)

  line:SetPoint("TOPLEFT", 1, -2 - (ROWS - 1) * HIGH)
  line:SetWidth(MAIN - 2)
  line:SetHeight(HIGH)
  line:EnableMouse(true)
  Skin.Fill(UI.Fill(line, 1, 0.9, 1, 0.05), "veil", 0.05)
  line.name = UI.Line(line, "GameFontHighlightSmall", 28, -5, 70)
  line.name:SetText("Total")
  Skin.Ink(line.name, "soft")
  line.count = UI.Line(line, "GameFontHighlightSmall", 100, -5, 60)
  line.bar = UI.Bar(line, 164, -9, 104, 4)
  line.words = UI.Line(line, "GameFontHighlightSmall", 274, -5, 134, "RIGHT")
  line.sign = UI.Art(line, "Tick", 414, -5, 11, 11, "OVERLAY")

  UI.Tip(line, "All Echoes of this build", function()
    local tally = line.tally
    local words = { BN.Speak(tally.mine and "At level 80 you can have %d: %d from your levels, and %d that your permanent places keep from the life before." or
      "At level 80 one can have %d: %d from the levels, and %d that the permanent places keep from the life before.", tally.most, Echoes.RUN, tally.places) }

    if tally.mine and tally.places < Echoes.PLACES then
      words[#words + 1] = BN.Speak("The next milestone of Soul Ashes opens another place. With all %d it's %d.", Echoes.PLACES, Echoes.RUN + Echoes.PLACES)
    end

    if tally.over > 0 then
      words[#words + 1] = BN.Speak("This build asks for %d too many. You won't get all of them, and what stands at the top comes first.", tally.over)
    elseif tally.open > 0 then
      words[#words + 1] = BN.Speak("%d of them are \"as many as you can get\" and count as one each. Up to %d more of those fit in.", tally.open, min(tally.left, tally.more))
    end

    if tally.lost > 0 then
      words[#words + 1] = BN.Speak("%d aren't counted, because those Echoes can't come that often.", tally.lost)
    end

    return table.concat(words, "\n\n")
  end)

  return line
end

local function DrawSum(line, build)
  local tally = Echoes.Tally(build)
  local tone = tally.over > 0 and "warn" or tally.left == 0 and "good" or "soft"

  line.tally = tally
  line.count:SetText(BN.Speak("%d of %d", tally.sum, tally.most))
  line.words:SetText(Echoes.TallyWords(tally))
  line.bar:Set(tally.sum / tally.most)
  line.sign:SetTexture(BN.ART .. (tally.over > 0 and "Cross" or tally.left == 0 and "Tick" or "Ring"))
  -- a ring looks larger than a tick
  line.sign:SetWidth(tone == "soft" and 7 or 11)
  line.sign:SetHeight(tone == "soft" and 7 or 11)
  line.sign:ClearAllPoints()
  line.sign:SetPoint("CENTER", line, "TOPLEFT", 420, -11)
  Skin.Ink(line.count, tone == "soft" and "ink" or tone)
  Skin.Ink(line.words, tone)
  Skin.Fill(line.sign, tone)
  Skin.Fill(line.bar.full, tone == "soft" and "faint" or tone)
end

local function EchoItems(build)
  local list, mine = {}, Echoes.Mine()
  local banned = {}
  -- what you have only counts for a build of yours, for your class
  local counts = not preview and build.class == BN.class
  local _, _, locked, loose = BN.Locks.State()
  local _, order = BN.Locks.Order(build)
  local rise, over = {}, {}
  local follows = counts and not editing and build == BN.Build()
  local run = BN.Swap.State()

  -- what's too many of an Echo of the build can go for what's still missing
  for _, one in ipairs(follows and (run or BN.Swap.Missing(build) > 0) and BN.Swap.Others(build) or {}) do
    over[one.group] = not one.kept and one.over or nil
  end

  -- also while the last one of them is being swapped, for the Stop
  if follows and run and run.from then
    over[run.from] = over[run.from] or 0
  end

  -- what orbs can make better, for the build that you follow: the next quality of the lowest that you have
  for _, row in ipairs(counts and build == BN.Build() and Grades.Rows(build) or {}) do
    rise[row.group] = rise[row.group] or not row.kept and row.quality + 1 or nil
  end

  list[1] = build.from and build.from.echoes and { remark = build.from.echoes } or nil

  for _, one in ipairs(counts and BN.Lives.Banished() or {}) do
    banned[Echoes.Group(one.id) or 0] = true
  end

  for place, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo then
      local have = counts and Echoes.Have(mine, wish) or nil
      local full = have and have >= Echoes.Asked(wish, build.class)
      local short = full and have < (wish.n or 0) and BN.Speak("Your build wants %d, but it only comes %d times.", wish.n, have) or nil
      local tome = echo.tome and BN.Tongue("It only comes when this character has learned its tome.") or nil

      list[#list + 1] = { place = place, wish = wish, banned = banned[wish.g], name = echo.name, icon = echo.icon, quality = echo.best, have = have, full = full,
        spell = echo.ids[echo.best], echoid = echo.ids[echo.best], kept = counts and locked[wish.g] ~= nil, loose = counts and loose[wish.g], main = order[wish.g] and order[wish.g].main, locked = counts and not (Echoes.Unlocked(echo)),
        rise = rise[wish.g], over = over[wish.g], asked = over[wish.g] and Echoes.Asked(wish, build.class), overWhy = over[wish.g] and not run and BN.Swap.Idle(build, wish.g) or nil, grades = counts and echo.least < echo.best and mine[wish.g] and mine[wish.g].byQuality or nil, tip = short and tome and short .. "\n" .. tome or short or tome }
    end
  end

  for place, group in ipairs(build.never) do
    local echo = Echoes.Echo(group, build.class)

    if echo then
      list[#list + 1] = { place = place, never = true, name = echo.name, icon = echo.icon, quality = echo.best, spell = echo.ids[echo.best], echoid = echo.ids[echo.best] }
    end
  end

  if counts and not editing then
    Lost(list, build.from and build.from.echoes and 2 or 1)
  end

  return list
end

-- "Caster, Arcane" for "Caster DPS, Mage - Arcane"
local function Families(echo)
  return (gsub(gsub(table.concat(echo.families, ", "), " DPS", ""), "[%a ]+ %- ", " "))
end

-- What fits the words in the line below, for adding. Without a word: the Echoes for the build's role, the best ones first, and the ones whose tome
-- you don't have at the end.
local function Finds(build)
  local list, text = {}, lower(words)

  if tab == "echoes" then
    for _, echo in ipairs(Echoes.All(build.class).list) do
      local fits = text == "" and Echoes.InFamily(echo, build.role) or text ~= "" and find(Echoes.Words(echo), text, 1, true)

      if fits and not BN.HasEcho(build, echo.group) then
        local open, sure = Echoes.Unlocked(echo)

        open = not echo.tome or build.class == BN.class and open and sure
        list[#list + 1] = { name = Echoes.Color(echo.name, echo.best), icon = echo.icon, spell = echo.ids[echo.best], what = open and Families(echo) or
          "needs a tome", echo = echo, first = echo.best + (text ~= "" and find(lower(echo.name), text, 1, true) and 9 or 0) - (open and 0 or 20), want = function()
            BN.WantEcho(build, echo.group) end, never = function() BN.NeverEcho(build, echo.group) end }
      end
    end

    table.sort(list, function(a, b)
      if a.first ~= b.first then
        return a.first > b.first
      end

      return a.echo.name < b.echo.name
    end)
  elseif tab == "affixes" then
    for _, affix in ipairs(BN.Affixes()) do
      local has = false

      for _, family in ipairs(build.affixes) do
        has = has or family == affix.family
      end

      if not has and (kind == 0 or kind == affix.sort) and BN.AffixFits(affix, build.class) and (find(lower(affix.name), text, 1, true) or find(lower(affix.what), text, 1, true)) then
        list[#list + 1] = { name = affix.name, kind = affix.sort, what = affix.what, tipTitle = affix.name, tip = affix.what .. "\n\n" .. BN.Kind(affix.sort), want = function()
          if #build.affixes < 24 then
            build.affixes[#build.affixes + 1] = affix.family
            BN.Touch(build)
          end
        end }
      end
    end
  end

  return list
end

-- family -> the piece in your bags that can teach you its V
local function Teachers()
  local list = {}

  for _, piece in ipairs(BN.Belt.Salvage()) do
    if piece.best then
      list[piece.family] = piece
    end
  end

  return list
end

-- how it stands with an affix for you, in a few words. teacher: a piece in your bags that has it at rank V
local function Stand(known, now, teacher)
  if now >= TOP then
    return "V, it's on"
  elseif teacher then
    return "V in your bags"
  elseif known > now then
    return format("%s learned", BN.ROMAN[known] or known)
  end

  return now > 0 and format("%s, it's on", BN.ROMAN[now] or now) or "not learned"
end

local function AffixItems(build)
  local list, counts = {}, build.class == BN.class
  local worn = counts and BN.WornAffixes() or {}
  local bags = counts and Teachers() or {}
  local plan, goes, theirs = BN.Gear.Plan(build), {}, {}

  -- The tab Gear shows one for each place on the body, and this is the same list. A build can have one of them in several places, and then it has a line for each.
  for _, place in ipairs(BN.Gear.PLACES) do
    for _, one in ipairs({ { goes, plan[place[1]] }, { theirs, (build.spots or {})[place[1]] } }) do
      if one[2] then
        one[1][one[2]] = one[1][one[2]] or {}
        table.insert(one[1][one[2]], place[1])
      end
    end
  end

  list[1] = build.from and build.from.affixes and { remark = build.from.affixes } or nil

  local function Add(place, family, affix, turn)
    local at = (goes[family] or {})[turn]
    local known, piece = counts and BN.LearnedAffix(family) or 0, counts and at and BN.Gear.Worn(at) or nil
    local now = piece and piece.affix == family and piece.rank or not at and worn[family] and worn[family].rank or 0
    -- it's on you, but on another piece than in the build
    local other = now < TOP and worn[family] and worn[family].at ~= at and worn[family].rank >= TOP and BN.Gear.PlaceName(worn[family].at) or nil
    local spot = at and BN.Gear.PlaceName(at)
    local names = {}

    for index, slot in ipairs(theirs[family] or {}) do
      names[index] = BN.Tongue(BN.Gear.PlaceName(slot))
    end

    local there = names[1] and table.concat(names, ", ")
    local one = counts and at and BN.Gear.For(family, at) or nil
    local teacher = known < TOP and now < TOP and not other and bags[family] or nil

    list[#list + 1] = { place = place, again = turn > 1, name = affix.name, kind = affix.sort, sort = spot or BN.Kind(affix.sort), state = not counts and affix.what or other and
      BN.Speak("V on: %s", BN.Tongue(other)) or Stand(known, now, teacher), reads = not counts,
      good = now >= TOP, worn = worn[family], put = not teacher and one and known > now and one or nil, learn = teacher, buy = (not counts or known < TOP and now < TOP and not teacher and not other)
      and family or nil, family = family, tipTitle = affix.name, tip = affix.what .. "\n\n" .. BN.Kind(affix.sort) .. (there and format("\nThe build has it on: %s", there) or spot and
      format("\nBest on: %s", spot) or "") .. (there and spot and not string.find(there, BN.Tongue(spot), 1, true) and format("\nFor you: %s", spot) or "") ..
      (counts and not spot and "\nThere's no place left for it on your gear." or "") .. "\n\n" .. BN.Tongue(BN.Drops.Line(affix) or "") .. "\n" ..
      BN.Tongue("Click: where it drops, and the way there.") }
  end

  for place, family in ipairs(build.affixes) do
    local affix = BN.Affix(family)

    -- while you sort them each one is there once
    for turn = 1, affix and (kind == 0 or kind == affix.sort) and (editing and 1 or math.max(1, #(goes[family] or {}))) or 0 do
      Add(place, family, affix, turn)
    end
  end

  return list
end

-- the card at the top: what it is, and what you can do with it

local function Follow()
  local build, mine = Shown()
  local came = build and not mine and build.macros

  if build and not mine then
    build = BN.AddBuild(BN.Copy(build))
    Pick(build)

    if build.class ~= BN.class then
      return
    end

    BN.Follow(build)
  elseif build then
    BN.Follow(build ~= BN.Build() and build or nil)
  end

  if BN.Build() then
    -- the pointer may speak of its talents again
    BN.me.steps.talents, BN.me.steps.move = nil, nil
    SayFollowing()
  end

  if came then
    BN.Macros.Came(build)
  end
end

local function ShareCode(build)
  local ways = { { "Everything", format("All of it, for players with Bull Necessities by Moophisto. Copy it with Ctrl+C, it works at any time. Or share it here: every %s with this addon sees it under "
    .. "Others, as long as you're online.", BN.CLASSES[build.class]), BN.BuildCode(build) } }

  if #build.echoes > 0 then
    ways[#ways + 1] = { "Echoes for all", "Ebonhold's own code, for the Echo journal and for \"Paste a code\" in the Echo Builder on project-ebonhold.com, where you can publish it.", BN.EbonholdCode(build) }
  end

  if build.talents then
    ways[#ways + 1] = { "Talents for all", "A link to the Talent Calculator on project-ebonhold.com, for everybody with a browser.", BN.TalentLink(build) }
  end

  UI.CodeBox("Share " .. build.name, ways[1][2], ways[1][3], build.shared and "Stop sharing" or "Share it here", function()
      local ok, why = Share.Set(build, not build.shared)

      if not ok then
        BN.Say(why)
      elseif build.shared then
        local low = BN.Know.Hidden(build)

        BN.Say("%s is shared. Every %s with this addon sees it under Others, as long as you're online.", build.name, BN.CLASSES[build.class])

        if low then
          BN.Say("Its Moo rating is %s, though, and builds with 4 or less only show when somebody searches for your name. The code always works.", low)
        end

        -- going into the channel takes a moment, and sometimes it doesn't work
        BN.After(35, function()
          local trouble = build.shared and BN.Channel.Trouble()

          if trouble then
            BN.Say("Nobody can see %s yet.", build.name)
            BN.Say(trouble)
          end
        end)
      end
    end, #ways > 1 and ways or nil, build.shared and "quiet" or "main")
end

local function ShareIt()
  local build = Shown()

  BN.Macros.Before(build, function() ShareCode(build) end)
end

local function Rename()
  local build = Shown()

  UI.CodeBox("A new name for this build", "Up to 28 letters.", build.name, "Save", function(text)
    local name = BN.Clean(text, 28)

    if name == "" then
      return false
    end

    local guess, from = build.guess, build.from

    build.name = name
    BN.Touch(build)
    build.guess, build.from = guess, from
  end)
end

local function Drop()
  DropOwn(Shown())
end

local function Property(name)
  return function(value)
    local build, mine = Shown()

    if build and mine then
      build[name] = value
      BN.Touch(build)
    end
  end
end

local function BuildCard(frame)
  local card = UI.Box(frame, LEFT, 0, MAIN, 84, 0.85, 0.55)
  local goals, roles = {}, {}

  part.card = card
  part.name = UI.Line(card, "GameFontNormalLarge", 12, -9, 316)
  part.macros = UI.Button(card, "", 252, -10, 80, function() BN.Macros.Toggle((Shown())) end, "quiet", 18)
  UI.Tip(part.macros, "Macros", function()
    return part.macros.own and "Macros on your action bars that use nothing but skills of your class go along when you share this build. It asks first, and here you can look at them and leave some out." or
      "The macros that come with this build. You read each one first, and only the ones you click become yours."
  end)
  part.follow = UI.Button(card, "", 340, -8, 100, Follow, "main", 22)
  part.next = UI.Button(card, "", 214, -8, 120, function()
    if part.step then
      part.step[3]()
    end
  end, "main", 22)
  UI.Tip(part.next, function() return part.step and part.step[1] end, function() return part.step and part.step[2] end)
  UI.Tip(part.follow, function() return preview and "Save and follow" or "Follow this build" end, function()
    return preview and "Puts it into your own list, where you can change it, and goes by it." or Shown() == BN.Build() and
      "A click stops following it. Nobody takes Echoes for you after that." or "The Echoes, the affix check and the tooltips go by the build that you follow."
  end)
  part.edit = UI.Button(card, "Edit", 392, -34, 48, function()
    editing = not editing
    browsing = editing and #((Shown() or {}).echoes or {}) == 0
    Write()
  end, "quiet", 18)

  -- reading
  part.by = UI.Line(card, "GameFontHighlightSmall", 12, -37, 266)
  Skin.Ink(part.by, "soft")
  part.share = UI.Button(card, "Share", 338, -34, 50, ShareIt, "quiet", 18)
  UI.Tip(part.share, "Share", "A code that you can post anywhere, or a place in the list Others of everybody who has this addon.")
  part.link = UI.Button(card, "Link", 284, -34, 50, function()
    local build, mine = Shown()
    local setup = not mine and rated and rated.setup or nil

    local function Put()
      BN.Links.Put(BN.Links.Text(build, setup, mine and BN.name or build.by))
    end

    if build and mine then
      BN.Macros.Before(build, Put)
    elseif build then
      Put()
    end
  end, "quiet", 18)
  UI.Tip(part.link, "Link in chat", "Puts a short link to this build into the line that you're writing, for any chat. Whoever has this addon clicks on it and gets the whole build. The six letters at its end alone are enough, too: under \"Paste a build\".")
  part.far = UI.Line(card, "GameFontHighlightSmall", 12, -56, 252)
  part.bar = UI.Bar(card, 12, -72, 252, 4)
  Skin.Fill(part.bar.full, "faint")
  part.ratings = UI.Ratings(card, 276, -60, 42, 14)
  part.rates = CreateFrame("Frame", nil, card)
  part.rates:SetPoint("TOPLEFT", 274, -59)
  part.rates:SetWidth(170)
  part.rates:SetHeight(16)
  part.rates:EnableMouse(true)
  UI.Tip(part.rates, function() return rated and BN.Know.Words(rated) end, function()
    return rated and UI.SIGNS .. "\n\nTo get it: " .. BN.Know.CostWords(rated.cost)
  end)

  -- editing
  part.fits = UI.Line(card, "GameFontHighlightSmall", 12, -37, 28)
  part.fits:SetText("For")
  Skin.Ink(part.fits, "soft")
  part.as = UI.Line(card, "GameFontHighlightSmall", 12, -63, 28)
  part.as:SetText("Role")
  Skin.Ink(part.as, "soft")

  for index, goal in ipairs(BN.GOALS) do
    goals[index] = { goal[1], goal[2], 54 }
  end

  for index, role in ipairs(BN.ROLES) do
    roles[index] = { role[1], role[2], 44 }
  end

  part.goal = UI.Choice(card, 40, -34, goals, function() return (Shown() or {}).goal end, Property("goal"), 18)
  part.role = UI.Choice(card, 40, -60, roles, function() return (Shown() or {}).role end, Property("role"), 18)
  part.copy = UI.Button(card, "Copy", 318, -60, 56, function() Pick(BN.CopyBuild(Shown()), true) end, "quiet", 18)
  UI.Tip(part.copy, "Copy", "Makes a second one like this, for example one for bosses and one for farming.")
  part.rename = UI.Button(card, "Rename", 378, -60, 62, Rename, "quiet", 18)

  -- in the list there's a cross for that, so the card only has it while you change the build
  part.drop = UI.Button(card, "Delete", 334, -34, 54, Drop, "quiet", 18)
  UI.Tip(part.drop, "Delete", "Takes this build off your list, after a question. The cross next to a name in the list does the same.")
end

-- the talents that you have right now
local function UseMine()
  local build, mine = Shown()
  local talents = Talents.Mine()

  if not talents then
    BN.Say("You haven't spent a talent point yet. With Edit you can plan them here.")
  elseif build and mine then
    build.talents = talents
    BN.Touch(build)
  end
end

-- Swap: what isn't in the build goes for orbs, and Echoes.lua takes what the build wants out of the new choices

-- it goes by the build that you follow
local function FollowIt()
  if Shown() ~= BN.Build() then
    BN.Follow(Shown())
    SayFollowing()
  end
end

-- nothing is left to swap, but something could be better
local function Better(build)
  return not BN.Swap.On() and build == BN.Build() and BN.Swap.Idle(build) and Echoes.Orbs() > 0 and Grades.Count(Grades.Rows(build)) > 0
end

local function SwapAll()
  local why = not BN.Swap.On() and BN.Swap.Idle((Shown()))

  if BN.Swap.On() then
    BN.Swap.Stop()
  elseif Better(Shown()) then
    BN.ShowGrades()
  elseif why then
    BN.Say(why)
  else
    BN.Guard.Ask({ "Swap them all?", "Swap them all?" }, function() return BN.Speak("I forget what isn't in your build, the poorest first and many at once, and take what your build wants out of each new choice. That goes on until your build is complete or %s "
      .. "are spent. What's forgotten is gone for good.%s", BN.Tongue(BN.Plural(BN.Swap.Left(), "orb")), UnitLevel("player") < BN.Swap.TOP and BN.Speak("\n\nYou're level %d. Up to level %d every level "
      .. "brings a new choice for nothing, so most players keep their orbs until then.", UnitLevel("player"), BN.Swap.TOP) or "") .. BN.Swap.OverWords((Shown())) .. BN.Swap.Pace() end, function() return BN.Swap.Going(Shown(), BN.Swap.Left()) end, "Swap them all", function()
        FollowIt()
        BN.Swap.Start()
      end, "Not now", nil, nil, true, true)
  end
end

-- What's too many of one Echo of the build goes for what it still misses. One click and one Yes, and then it goes on by itself until the build has it.
function SwapOver(group, name)
  local build = BN.Build()
  local run = BN.Swap.State()
  local why = not run and build and BN.Swap.Idle(build, group)

  if run then
    BN.Swap.Stop()
  elseif why or not build then
    BN.Say(why or "Follow a build first.")
  else
    local mine, lacks, names = Echoes.Mine(), {}, {}

    for _, wish in ipairs(build.echoes) do
      local echo = Echoes.Echo(wish.g, build.class)

      if echo and echo.level <= UnitLevel("player") and Echoes.Unlocked(echo) and Echoes.Have(mine, wish) < Echoes.Asked(wish, build.class) and not BN.Swap.Roped(mine, wish, echo) then
        lacks[#lacks + 1], names[#names + 1] = wish, #names < 4 and Echoes.Color(echo.name, echo.best) or nil
      end
    end

    local chance = Grades.Odds(lacks)

    BN.Guard.Ask({ "swapover", BN.Speak("Swap what's too many of %s?", name) }, function()
      return BN.Speak("Your build still misses: %s. What's too many goes for one orb each, and then every orb more rolls three new cards, until one of those comes. It never goes below the number that your build asks for.",
        table.concat(names, ", ") .. (#lacks > #names and " " .. BN.Speak("and %d more", #lacks - #names) or "")) .. "\n\n" .. BN.Speak("Which Echoes come is luck, nobody can promise it. Up to %s can go, and if they run out first, you get the best of the last three cards.",
        BN.Tongue(BN.Plural(BN.Swap.Left(), "orb"))) .. (chance and chance > 0 and " " .. BN.Speak("On average one of those comes after about %s.", BN.Tongue(BN.Plural(math.ceil(1 / chance), "orb"))) or "")
        .. (UnitLevel("player") < BN.Swap.TOP and "\n\n" .. BN.Speak("You're level %d. Up to level %d every level brings a new choice for nothing.", UnitLevel("player"), BN.Swap.TOP) or "") .. BN.Swap.Pace()
    end, function() return BN.Swap.Going(build, BN.Swap.Left(), group) end, "Swap them", function()
      BN.Swap.Start(nil, nil, nil, group)
    end, "Not now", nil, nil, true, true)
  end
end

local function SwapOne(item)
  BN.Guard.Ask({ "Forget one stack?", "Forget one stack?" }, function() return format("One Orb of Lost Memories takes one %s stack of %s away. Of the new choice of three I take the best one for your build.", lower(BN.QUALITY[item.quality]
    or ""), item.name) end, function() return { { id = item.id, hand = true } } end, "Swap it for an orb", function()
      FollowIt()
      BN.Swap.Start(item.id)
    end, "Keep it", nil, nil, false, false, true)
end

local function SwapPart(box)
  local frame = CreateFrame("Frame", nil, box)

  frame:SetAllPoints()
  part.swap = frame
  frame.words = UI.Line(frame, "GameFontHighlightSmall", 12, -12, 272)
  frame.all = UI.Button(frame, "", 292, -7, 150, SwapAll, "main", 22)
  UI.Tip(frame.all, function() return BN.Swap.On() and "Stop" or Better(Shown()) and "Upgrade Echoes" or "Swap them all for me" end, function()
    return BN.Swap.On() and "The choice that's on the table is yours then." or Better(Shown()) and "There's nothing left to swap, but orbs can bring what you have to a better quality." or "Forgets one after the other and takes what your build wants, until it's complete or your orbs are spent. Each "
      .. "step has a No."
  end)
  frame.auto = UI.Tick(frame, "Ask me at level 80", 12, -36, 170, function(on) BN.Swap.Switch(on) end)
  UI.Tip(frame.auto, "Ask me at level 80", "When you have three orbs or more and your build misses something, it asks whether to use them. It waits for the end of a fight or a dungeon, and no orb is spent without your Yes.")
  frame.stay = BN.Guard.Stay(frame, 252, -39, 136)
  frame.list = UI.List(frame, 1, -60, MAIN - 2, 6, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -3, 16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 270)
    row.keep = UI.Button(row, "Keep", 320, -3, 54, function() BN.Swap.Keep(row.item.group, not row.item.kept) end, "quiet", 16)
    UI.Tip(row.keep, "Keep", "This one stays, whatever your build says. Another click takes that back.")
    row.swap = UI.Button(row, "Swap", 378, -3, 54, function() SwapOne(row.item) end, "plain", 16)
    UI.Tip(row.swap, "Swap", "Only this one, for one orb.")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.icon:SetAlpha(item.icon and (item.kept and 0.5 or 1) or 0)
    row.name:SetText(item.text)
    row.name:SetWidth(item.id and 286 or 420)
    UI.Show(row.keep, item.id)
    UI.Show(row.swap, item.id)
    row.keep:Look(item.kept and "on" or "quiet")
    row.swap:Usable(not item.kept and not BN.Swap.On() and BN.Swap.Left() > 0)
  end)
end

-- the small dot in front of an affix has the color of its kind, the name of that is in the tooltip
local function Kind(dot, kind)
  UI.Show(dot, kind)

  if kind then
    local red, green, blue = match(BN.Kind(kind, ""), "|cff(%x%x)(%x%x)(%x%x)")

    dot:SetVertexColor(tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255)
  end
end

local function BuildLists(frame)
  part.tabs = UI.Choice(frame, LEFT, -90, VIEWS, function() return tab end, function(value)
    tab = value
    Write()
  end, 22, true)

  local box = UI.Box(frame, LEFT, -112, MAIN, ROWS * HIGH + 4)

  part.box = box
  part.sum = SumLine(box)
  part.echoes = UI.List(box, 1, -2, MAIN - 2, ROWS - 1, HIGH, EchoRow, DrawEcho, function(item)
    if item.jump then
      part.echoes:To(item.jump)
    end
  end)
  -- take a line and put it somewhere else
  UI.Sortable(part.echoes, function(item) return editing and item.wish and item.place or nil end, function(from, to)
    BN.MoveTo(Shown().echoes, from, to)
    BN.Touch((Shown()))
  end)
  Watch(part.echoes)

  -- what the columns are, while you change them
  local names = CreateFrame("Frame", nil, box)

  names:SetPoint("TOPLEFT", 1, -2)
  names:SetWidth(MAIN - 2)
  names:SetHeight(HIGH)
  Skin.Fill(UI.Fill(names, 1, 0.9, 1, 0.05), "veil", 0.05)
  part.names = names

  for _, one in ipairs({ { "Echo", 49, 100 }, { "Next life", LOCK - 24, 64, "CENTER" }, { "You have", 226, 56, "RIGHT" }, { "You want", 284, 60, "CENTER" } }) do
    local label = UI.Line(names, "GameFontHighlightSmall", one[2], -5, one[3], one[4])

    label:SetText(one[1])
    Skin.Ink(label, "soft")
  end

  part.affixes = UI.List(box, 1, -2, MAIN - 2, ROWS, HIGH, function(row)
    row.place = UI.Line(row, "GameFontHighlightSmall", 3, -5, 19, "RIGHT")
    Skin.Ink(row.place, "faint")
    row.dot = UI.Art(row, "Dot", 29, -8, 6, 6, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 41, -5, 125)
    row.sort = UI.Line(row, "GameFontHighlightSmall", 170, -5, 60)
    Skin.Ink(row.sort, "soft")
    row.state = UI.Line(row, "GameFontHighlightSmall", 232, -5, 146, "RIGHT")
    row.read = UI.Line(row, "GameFontHighlightSmall", 232, -5, 148)
    Movers(row, 16, function(build) return build.affixes end)
    -- what brings you closer to it: put it on the item in that slot when you know it, learn it when it's in your bags, or buy it
    row.go = UI.Button(row, "", 326, -3, 56, function()
      local item = row.item

      if item.put then
        BN.Gear.AskPut(item.put)
      elseif item.learn then
        BN.AskLearn({ item.learn })
      end
    end, "plain", 16)
    UI.Tip(row.go, function() return row.item.put and "Enhance" or "Learn it" end, function()
      local item = row.item

      if item.put then
        local ok, why = BN.Gear.CanPut(item.put)

        return ok and format("%s %s goes on your %s, for %s. It asks first.", item.put.affix.name, BN.ROMAN[item.put.affix.rank] or item.put.affix.rank, item.put.worn.name, BN.Money(item.put.affix.cost))
          or why
      elseif item.learn then
        return BN.Belt.CanSalvage() and format("%s in your bags has it at rank V. Learning it destroys the item. It asks first.", item.learn.name) or BN.Gear.ANVIL
      end
    end)
    row.buy = UI.Button(row, "Buy", 385, -3, 44, function() Away(function() BN.BuyAffix(row.item.buy) end) end, "plain", 16)
    UI.Tip(row.buy, "Buy", function() return BN.Tongue("Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first.") .. BN.SellerLine(row.item.buy) end)
  end, function(row, item)
    local remark = Remark(row, item)

    UI.Show(row.go, not remark and not editing and (item.put or item.learn))
    UI.Show(row.buy, not remark and not editing and item.buy)

    row.place:SetText((remark or item.again) and "" or item.place)
    row.name:SetText(remark and "" or item.name)
    row.sort:SetText(remark and "" or item.sort)
    Kind(row.dot, not remark and item.kind)

    if remark then
      row.state:SetText("")
      row.read:SetText("")
      Moving(row, false)
      return
    end

    for _, line in ipairs({ row.state, row.read }) do
      line:SetText((item.good and UI.GREEN or (item.learn or item.put or item.worn) and UI.WHITE or UI.GREY) .. item.state .. "|r")
      UI.Show(line, editing == (line == row.state))
    end

    row.state:SetWidth(98)              -- next to it come the small signs

    row.read:SetWidth(item.reads and 148 or 92)

    if item.put then
      row.go:Words("Enhance")
      row.go:Look(item.put.affix.rank == TOP and "plain" or "quiet")
      row.go:Usable(BN.Gear.CanPut(item.put) and not BN.Gear.Putting())
    elseif item.learn then
      row.go:Words("Learn")
      row.go:Look("plain")
      row.go:Usable(BN.Belt.CanSalvage() and not BN.Belt.Learning())
    end

    Moving(row, editing)
  end, function(item)
    if item.family and not editing then
      Away(function() BN.OpenPage("farm", "affix:" .. item.family) end)
    end
  end)
  UI.Sortable(part.affixes, function(item) return editing and item.family and item.place or nil end, function(from, to)
    BN.MoveTo(Shown().affixes, from, to)
    BN.Touch((Shown()))
  end)
  Watch(part.affixes)
  part.finds = UI.List(box, 1, -2, MAIN - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -3, 16)
    row.dot = UI.Art(row, "Dot", 11, -8, 6, 6, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 150)
    row.what = UI.Line(row, "GameFontHighlightSmall", 180, -5, 150)
    Skin.Ink(row.what, "soft")
    row.want = UI.Button(row, "Want", 334, -3, 48, function() row.item.want() end, "plain", 16)
    row.never = UI.Button(row, "Never", 385, -3, 48, function() row.item.never() end, "quiet", 16)
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.icon:SetAlpha(item.icon and 1 or 0)
    row.name:SetText(item.name)
    Kind(row.dot, item.kind)
    row.what:SetText(item.what)
    UI.Show(row.never, item.never)
  end)
  SwapPart(box)

  -- the stats that you've chosen in order, and while you change them all the others next to them
  part.stats = CreateFrame("Frame", nil, box)
  part.stats:SetAllPoints()
  part.order = UI.List(part.stats, 1, -2, MAIN - 2, 8, HIGH, function(row)
    row.place = UI.Line(row, "GameFontHighlightSmall", 3, -5, 19, "RIGHT")
    Skin.Ink(row.place, "faint")
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 88)
    row.now = UI.Line(row, "GameFontHighlightSmall", 108, -5, 46, "RIGHT")
    row.read = UI.Line(row, "GameFontHighlightSmall", 226, -5, 200, "RIGHT")
    Skin.Ink(row.read, "soft")
    Movers(row, MAIN - 224, function(build) return build.stats end, 4)
  end, function(row, item)
    if Remark(row, item) then
      for _, line in ipairs({ row.place, row.name, row.now, row.read }) do
        line:SetText("")
      end

      Moving(row, false)
      return
    end

    row.place:SetText(item.place)
    row.name:SetText(item.name)
    row.now:SetText(editing and item.now or "")
    row.read:SetText(editing and "" or item.theirs and item.now ~= "" and format("%s, you have %s", UI.GREEN .. item.theirs .. "|r", UI.WHITE .. item.now .. "|r") or item.theirs and UI.GREEN .. item.theirs .. "|r" or item.now ~= "" and format("you have %s",
      UI.WHITE .. item.now .. "|r") or "")
    Moving(row, editing)
  end)
  UI.Sortable(part.order, function(item) return editing and item.name and item.place or nil end, function(from, to)
    BN.MoveTo(Shown().stats, from, to)
    BN.Touch((Shown()))
  end)
  Watch(part.order)
  part.chips = {}

  for index, stat in ipairs(BN.STATS) do
    local column, line = (index - 1) % 2, floor((index - 1) / 2)

    part.chips[index] = UI.Button(part.stats, stat.name, 230 + column * 110, -5 - line * 19, 107, function()
      local build, mine = Shown()

      if not build or not mine then
        return
      end

      for place, key in ipairs(build.stats) do
        if key == stat.key then
          table.remove(build.stats, place)
          BN.Touch(build)
          return
        end
      end

      if #build.stats < 8 then
        build.stats[#build.stats + 1] = stat.key
        BN.Touch(build)
      end
    end, "quiet", 17)
  end

  -- below them the type of armor
  local armors = {}

  for index, one in ipairs(BN.ARMORS) do
    armors[index] = { one[1], one[2], one[1] == "leather" and 50 or 40 }
  end

  part.armorWord = UI.Line(part.stats, "GameFontHighlightSmall", 8, -185, 38)
  part.armorWord:SetText("Armor")
  Skin.Ink(part.armorWord, "soft")
  part.armor = UI.Choice(part.stats, 46, -181, armors, function() return (Shown() or {}).armor end, function(value)
    local build, mine = Shown()

    -- a second click on the same one: any armor is fine
    if build and mine then
      build.armor = build.armor ~= value and value or nil
      BN.Touch(build)
    end
  end, 18)
  part.wears = UI.Line(part.stats, "GameFontHighlightSmall", 8, -185, MAIN - 20)

  -- the talent trees, and below them what one can do
  part.trees = UI.Trees(box, 1, -1, MAIN - 2, function(tree, place, way)
    local build, mine = Shown()

    if build and mine then
      local _, why = Talents.Step(build, tree, place, way)

      if why then
        BN.Say(why)
      end
    end
  end)
  part.blank = UI.Label(box, "GameFontHighlight", 50, -62, MAIN - 100, "CENTER")
  part.take = UI.Button(box, "Use my talents", 146, -106, 160, UseMine, "plain", 26)
  part.points = UI.Line(frame, "GameFontHighlightSmall", LEFT + 4, -323, MAIN - 130)
  part.learn = UI.Button(frame, "", LEFT + MAIN - 116, -318, 116, function()
    local button = Talents.Button((Shown()))

    if button and button[2] then
      button[2]()
    end
  end, "main", 22)
  UI.Tip(part.learn, function() return part.learn.label:GetText() end, function() return (Talents.Button((Shown())) or {})[3] end)
  part.mine = UI.Button(frame, "Use mine", LEFT + MAIN - 128, -318, 72, UseMine, "plain", 22)
  UI.Tip(part.mine, "Use mine", "Puts the talents that you have right now into this build.")
  part.clear = UI.Button(frame, "Clear", LEFT + MAIN - 52, -318, 52, function()
    local build, mine = Shown()

    if build and mine then
      build.talents = nil
      BN.Touch(build)
    end
  end, "quiet", 22)

  part.add = UI.Input(frame, LEFT, -318, MAIN, 40, "", function(text) words = strtrim(text) end)
  -- while you edit: what's in it, or what you could add
  part.browse = UI.Button(frame, "", LEFT + MAIN - 92, -318, 92, function()
    browsing = not (browsing or words ~= "")
    Write()
  end, "plain", 20)
  UI.Tip(part.browse, function() return part.browse.label:GetText() end, "Changes between what's in your build and what you could add to it.")
  part.kind = UI.Drop(frame, LEFT + MAIN - 116, -318, 116, BN.Kinds, function() return kind end, function(value) kind = value end, 22)
  -- all affixes of the build at once
  part.putAll = UI.Button(frame, "", LEFT, -318, 162, function()
    if BN.Gear.Round() then
      BN.Gear.StopAll()
    else
      BN.Gear.AskAll((Shown()))
    end
  end, "main", 22)
  UI.Tip(part.putAll, function() return BN.Gear.Round() and "Stop" or "Enhance all" end, function()
    return BN.Gear.Round() and "The one that's going on right now is still finished." or "Every affix of this build that you know at rank V goes on the item in the slot that the list shows, one after the other. It "
      .. "asks first, with all of the names and the price."
  end)
  part.buyAll = UI.Button(frame, "", LEFT + 166, -318, 162, function() Away(BN.BuyAffix) end, "plain", 22)
  UI.Tip(part.buyAll, "Buy what's missing", "Goes straight to the auction house and shows the affixes of rank V that your build still needs, with what each one costs.")
  part.askAll = UI.Button(frame, "Ask for them", LEFT + 332, -318, 120, function() BN.AskAffixes() end, "plain", 22)
  UI.Tip(part.askAll, "Ask for affixes", "Shows who puts them onto your gear. Or you ask for them: a question in the world chat or to your guild for what your build still needs. You say how much gold you pay, or you ask for a price. You see the line before it goes out.")
  part.tomes = UI.Button(frame, "", LEFT + MAIN - 200, -318, 200, function() Away(BN.BuyTomes) end, "plain", 22)
  part.tally = UI.Button(frame, "On my screen", LEFT, -318, 96, function() BN.Little.Show(not BN.opt.tally) end, "quiet", 22)
  UI.Tip(part.tally, "List on my screen", "The Echoes of the build that you follow on your screen while you level, the missing ones first. Drag it wherever you like. /bull list does the same.")
  part.grades = UI.Button(frame, "", LEFT + 102, -318, 146, function() BN.ShowGrades() end, "plain", 22)
  UI.Tip(part.grades, "Upgrade Echoes", "Orbs of Lost Memories bring what you have of this build to a better quality, from white to green to blue. A draw costs little and can go wrong, an upgrade costs a lot and is certain. "
    .. "You see both side by side, and it asks before an orb is spent.")
  part.shelf = UI.Button(frame, "", LEFT + 102, -318, 182, function() BN.Little.Switch(BN.Build()) end, "main", 22)
  UI.Tip(part.shelf, "Tomes for this life", "At level 1 Ebonhold lets you switch learned tomes on and off. This switches off what your build doesn't want, so that the right Echoes come up more often. Nothing gets lost: a tome "
    .. "that's off stays learned.")
  UI.Tip(part.tomes, "Buy the missing tomes", function()
    return BN.Tongue("Goes straight to the auction house, to TomeSearch in Moophisto's Tradesman Panel. It shows the tomes that this build needs and you don't know yet.")
      .. ((part.bound or 0) > 0 and "\n\n" .. BN.Speak(part.bound == 1 and "%d more binds when it's picked up, so nobody can sell it." or "%d more bind when they're picked up, so nobody can sell them.", part.bound) or "")
  end)
  part.twice = CreateFrame("Frame", nil, frame)
  part.twice:SetPoint("TOPLEFT", LEFT, -343)
  part.twice:SetWidth(MAIN)
  part.twice:SetHeight(14)
  part.twice:EnableMouse(true)
  UI.Line(part.twice, "GameFontHighlightSmall", 4, -2, MAIN - 8):SetText(UI.WHITE .. "Two-handed weapons|r double their affix, but not with Titan's Grip.")
  UI.Tip(part.twice, "Two-handed weapons", function() return BN.Tongue(BN.Gear.TWICE) .. (part.anvil and "\n\n" .. BN.Tongue(part.anvil) or "") end)
  part.gear, part.skills, part.glyphs = BN.GearView(box, MAIN), BN.SkillsView(box, MAIN), BN.GlyphsView(box, MAIN, true)
end

function page.build(frame)
  BuildSide(frame)
  BuildCard(frame)
  BuildLists(frame)

  -- as long as nothing is chosen
  part.bull = UI.Art(frame, "Head", LEFT + 194, -48, 64)
  part.none = UI.Label(frame, "GameFontHighlight", LEFT + 50, -124, MAIN - 100, "CENTER")
  part.first = UI.Button(frame, "New build", LEFT + 126, -182, 200, function()
    if where == "others" then
      LookAt((BN.Know.Make(Whose())), "moo")
    else
      Pick(BN.NewBuild(), true)
    end
  end, "main", 26)
  part.own = UI.Button(frame, "Make it while you play", LEFT + 126, -214, 200, function() BN.MyOwn.Ask() end, "plain", 24)
  UI.Tip(part.own, "Make your own build", "Nothing is picked, rolled or spent for you. As soon as the three cards come up I tell you about each one: who takes it, what it goes with, and what it's good for. What you take is written down, "
    .. "and in your next life I can pick it for you.")
  -- what the four signs mean, where nothing else is
  part.key = {}

  for index, text in ipairs({ "pushing: how high a Torment it takes", "farming: how fast it clears", "Moo rating of both, pushing counts twice", "tomes: 1 is easy to get, 10 is very hard" }) do
    local art = UI.Art(frame, "Ratings", LEFT + 112, -224 - index * 20, 14, 13, "OVERLAY")

    art:SetTexCoord((index - 1) / 4, index / 4, 0, 1)
    part.key[index] = { art, UI.Line(frame, "GameFontHighlightSmall", LEFT + 134, -225 - index * 20, 300) }
    part.key[index][2]:SetText(text)
    Skin.Ink(part.key[index][2], "soft")
  end

  part.auto = UI.Tick(frame, "Take Echoes for me", 0, -325, SIDE - 62, function(on) BN.MyOwn.Take(on) end)
  UI.Tip(part.auto, "Take Echoes for me", "When a choice comes up it takes what's highest on your list, at once. The chat says which one, and why. While something on your list is missing it "
    .. "rolls again, and keeps some rerolls for later. In the settings you can have it ask about special choices, or give you a few seconds for a No.")
  part.picker = UI.Button(frame, "Picker", SIDE - 58, -325, 58, function() BN.Picker.Open() end, "quiet", 19)
  UI.Tip(part.picker, "Echo picker", "A small window: takes Echoes for you or shows the best one, says what's missing, and hunts for it with orbs.")
  part.autoTalents = UI.Tick(frame, "Learn talents for me", 0, -347, SIDE, function(on) BN.opt.talents = on end)
  UI.Tip(part.autoTalents, "Learn talents for me", "Puts new talent points where the build that you follow wants them. You see it a few seconds before, with a No. Without this the pointer "
    .. "has a button for it.")
  part.foot = UI.Label(frame, "GameFontHighlightSmall", LEFT + 4, -347, MAIN - 8)
  Skin.Ink(part.foot, "soft")
  -- the first line of it, when something was just taken out
  part.undo = CreateFrame("Button", nil, frame)
  part.undo:SetPoint("TOPLEFT", LEFT, -345)
  part.undo:SetWidth(MAIN)
  part.undo:SetHeight(16)
  part.undo:SetScript("OnClick", PutBack)

  Lit(part.undo)
end

-- Swap: what isn't in the build, and the last choices
local function SwapItems(others)
  local list, seen = {}, {}

  for _, one in ipairs(others) do
    seen[one.group] = true
    list[#list + 1] = { id = one.id, spell = one.id, group = one.group, kept = one.kept, quality = one.quality, name = one.name, icon = one.echo and one.echo.icon,
      text = Echoes.Color(one.name, one.quality) .. (one.count > 1 and " x" .. one.count or "") .. UI.GREY .. "   " .. (one.over and not one.kept and BN.Speak("too many, your build asks for %d", one.asked)
      or BN.Tongue(one.kept and "stays" or one.room and "in the way of a better one" or "not on your list")) .. "|r" }
  end

  -- "Keep" works for the Echoes of the build, too, see Guard.lua. Here it can be taken back.
  for group, have in pairs(Echoes.Mine()) do
    if BN.Guard.Kept(group) and not seen[group] then
      local id, echo = next(have.ids), Echoes.Echo(group)
      local name = echo and echo.name or GetSpellInfo(id) or "?"

      list[#list + 1] = { id = id, spell = id, group = group, kept = true, quality = Echoes.Quality(id), name = name, icon = echo and echo.icon, text = Echoes.Color(name, Echoes.Quality(id)) .. UI.GREY .. "   " .. BN.Tongue("stays") .. "|r" }
    end
  end

  for index, pick in ipairs(BN.Under(BN.me, "picks")) do
    if index == 1 then
      list[#list + 1] = { text = UI.GREY .. "The last choices|r" }
    end

    local over, icons = {}, {}

    for at, id in ipairs(type(pick.over) == "table" and pick.over or {}) do
      over[at] = Echoes.Color(GetSpellInfo(id) or "Echo", Echoes.Quality(id))
      icons[at] = format("|T%s:13|t", select(3, GetSpellInfo(id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    end

    list[#list + 1] = { text = UI.GREY .. BN.Tongue(format("Level %d:", pick.level or 0)) .. "|r " .. BN.Tongue(pick.text)
        .. (over[1] and UI.GREY .. ", " .. BN.Tongue("not") .. "|r " .. table.concat(icons, " ") or ""),
      tipTitle = over[1] and pick.text, tip = over[1] and "Passed over: " .. table.concat(over, BN.Tongue(" and ")) .. ".\n\nMoo's Web shows all choices of this life." or nil }
  end

  return list
end

local function DrawSwap(build, others)
  local run, last = BN.Swap.State()
  local own = build == BN.Build()
  local count, over = 0, false

  for _, one in ipairs(others) do
    count = count + (one.kept and 0 or one.count)
    over = over or not one.kept and one.over ~= nil
  end

  part.swap.words:SetText(run and format("%s spent, %d for your build, %s left", BN.Plural(run.used, "orb"), #run.got, BN.Plural(BN.Swap.Left(), "orb")) or own and last and last.why
    or count > 0 and format(over and "%s can go, you have %s" or "%s not in this build, you have %s", BN.Plural(count, "Echo", "Echoes"), Echoes.OrbWords()) or format("Nothing to swap, you have %s", Echoes.OrbWords()))
  part.swap.all:Words(run and "Stop" or Better(build) and "Upgrade Echoes" or "Swap them all for me")
  -- gold is for the next step: a build that you don't follow has another one first
  part.swap.all:Look(not run and own and not (part.step and part.step[4] ~= "swap") and "main" or run and "quiet" or "plain")
  part.swap.all:Usable(run or Better(build) or not BN.Swap.Idle(build))
  part.swap.auto:Set(BN.opt.swap)

  part.swap.list:Set(SwapItems(others), "")
end

-- The one golden button of this page: what brings the build that you follow on, whatever tab shows. { words, tip, what it does, its tab }, or nil. On its own tab it's the button down there.
local function Next(build)
  if not build or preview or editing or build ~= BN.Build() or build.class ~= BN.class then
    return nil
  end

  local others = not build.glyphs and BN.Glyphs.Others(build)

  if others and others.glyphs then
    return { "Take these glyphs", "Your build has no glyphs yet. This puts in the ones that most others of your class and role use.", function() BN.Glyphs.Take(build, others.glyphs) end, "glyphs" }
  elseif not BN.Swap.On() and not BN.Swap.Idle(build) then
    return { "Swap them all for me", "Forgets one after the other and takes what your build wants, until it's complete or your orbs are spent. Each step has a No.", SwapAll, "swap" }
  elseif not BN.Gear.Putting() then
    local ready = #BN.Gear.Ready(build)

    return ready > 1 and { format("Enhance all (%d)", ready), "Every affix of this build that you know at rank V goes on the item in the slot that the list shows, one after the other. It asks first, with all of the names and the price.",
      function() BN.Gear.AskAll(build) end, "affixes" } or nil
  end
end

-- the ratings of the build that shows
local function Rated(build)
  -- a guess has no ratings, because nobody has played it
  if build.guess then
    rated, ratedFor, ratedAt = nil, build, build.at
  elseif ratedFor ~= build or not preview and ratedAt ~= build.at then
    rated, ratedFor, ratedAt = BN.Know.Of(build), build, build.at
  end

  part.ratings:Set(not editing and rated or nil)
  UI.Show(part.rates, not editing and rated)
end

local function Card(build, mine)
  local color = RAID_CLASS_COLORS[build.class] or { r = 1, g = 1, b = 1 }
  local own = build.class == BN.class
  local progress = mine and own and Echoes.Progress(build)

  BN.Verbatim(part.name, build.name)
  part.name:SetTextColor(color.r, color.g, color.b)

  if build.guess then
    part.by:SetText(format("%s%s. ", BN.CLASSES[build.class], ArmorWord(build)) .. UI.EMBER .. BN.Tongue(build.guess == "gear" and "Only gear and stats are theirs." or build.guess == "talents" and "Only gear, stats and talents are theirs." or "Nobody has shared one yet: a guess.") .. "|r")
  else
    part.by:SetText(format("%s, %s, %s%s%s%s", BN.CLASSES[build.class], lower(BN.Goal(build.goal)[2]), lower(BN.Role(build.role)[2]), ArmorWord(build), build.by and build.by ~= BN.name
      and build.by ~= "" and ", by " .. build.by or "", mine and build.shared and UI.GREEN .. ", shared|r" or ""))
  end

  if progress then
    part.bar:Set(progress.want > 0 and progress.have / progress.want or 0)
    Skin.Fill(part.bar.full, progress.want > 0 and progress.have >= progress.want and "good" or "faint")
    part.far:SetText(format("%d of %d Echoes", progress.have, progress.want))
    Skin.Ink(part.far, "ink")
  else
    -- what it takes to get there
    local like = own and #build.echoes > 0 and BN.Know.Of(build)

    Skin.Ink(part.far, "soft")
    part.far:SetText(like and format("%s, %s%s", BN.Plural(#build.echoes, "Echo", "different Echoes"), like.cost.missing == 0 and "no tome missing" or format("%s missing", BN.Plural(like.cost.missing,
      "tome")), like.cost.priced > 0 and format(", about %s", BN.Money(like.cost.gold)) or "") or format("%s, %s, %s", BN.Plural(#build.echoes, "Echo", "different Echoes"), BN.Plural(#(build.affixes
      or {}), "affix", "affixes"), BN.Plural(#(build.stats or {}), "stat")))
  end

  if preview then
    part.follow:Look("main")
    part.follow:Words(own and "Save and follow" or "Save it")
    part.follow:Usable(true)
  else
    local on = build == BN.Build()

    part.follow:Look(on and "on" or editing and "plain" or "main")
    part.follow:Words(on and "Following" or "Follow")
    part.follow:Usable(own)
  end

  local macros = build.macros and #build.macros or 0

  local has = macros > 0 or mine and BN.Macros.Has(build)

  part.macros.own = mine and own and (not build.by or build.by == "" or build.by == BN.name)
  UI.Show(part.macros, has)
  part.macros:Words(macros > 0 and BN.Speak("Macros (%d)", macros) or "Macros")

  -- with the golden one next to "Follow", the macros go down to the small buttons
  local head = part.step and part.step[4] ~= tab

  UI.Show(part.next, head)
  part.next:Words(head and part.step[1] or "")
  part.macros:ClearAllPoints()
  part.macros:SetPoint("TOPLEFT", head and 208 or 252, head and -34 or -10)
  part.macros:Wide(head and 72 or 80, 18)
  part.name:SetWidth(head and 196 or has and 234 or 316)
  part.squeezed = head and has

  Rated(build)
  part.edit:Words(editing and "Done" or "Edit")
  part.edit:Look(editing and "main" or "quiet")

  return progress
end

-- the tab Talents
local function Trees(build, mine)
  local own = build.class == BN.class
  local state = own and Talents.State(build)
  local button = mine and not editing and Talents.Button(build)
  local open = own and editing or build.talents ~= nil and Talents.TreesOf(build.class)[1] ~= nil
  local short, sum = Talents.Short(build.talents)
  local from = build.from and build.from.talents

  UI.Show(part.trees, open)
  part.points:SetWidth(from and not button and not editing and MAIN - 8 or MAIN - 130)
  UI.Show(part.take, mine and own and not open)
  UI.Show(part.learn, button)
  UI.Show(part.points, open)

  for _, one in ipairs({ part.mine, part.clear }) do
    UI.Show(one, editing and own)
  end

  if open then
    part.trees:Set(Talents.Ranks(build.talents, build.class), mine and state and state.ranks or nil, own and editing, build.class)
  end

  if button then
    part.learn:Words(button[1])
    part.learn:Usable(button[2] ~= nil)
  end

  part.blank:SetText(open and "" or not own and (build.talents and short or "Nobody has told talents for this class and role yet.\n\nMany players at level 80 say theirs when they log in, so this fills up while you play.") or build.guess and "Nobody has shared talents for this class yet." or mine and "No talents in this build yet." or "No talents in it.")
  part.points:SetText(editing and format("%s of %d points. Click: one more. Right-click: one less.", sum > Talents.Most() and UI.EMBER .. sum .. "|r" or sum, Talents.Most()) or from and not button and Hue(from) or not mine and format("%d points", sum) or state and
    (state.done == state.total and "You have all of them." or format("You have %d of %d.%s", state.done, state.total, state.elsewhere > 0 and format(" %s elsewhere.", BN.Plural(
    state.elsewhere, "point is", "points are")) or state.free == 0 and " More come with your next level." or "")) or "")
end

-- the line about armor on the tab Stats
local function Wears(build, mine)
  local armor = BN.Armor(build.armor)

  if not armor then
    return UI.GREY .. "Armor type: any|r"
  elseif not mine or build.class ~= BN.class then
    return "Armor type: " .. armor[2]
  end

  local count, others = BN.WornArmor(armor[1])

  return count == 8 and format("Armor type: %s.  %sAll 8 pieces.|r", armor[2], UI.GREEN) or format("Armor type: %s.  %sYou wear %d of 8, not yet: %s|r", armor[2], UI.GREY, count,
    lower(table.concat(others, ", ")))
end

-- the buttons below the tabs Affixes and Echoes while you read: all at once, and the way to the auction house
local function Below(build)
  local reads, own = build ~= nil and not editing, build ~= nil and build.class == BN.class
  local affixes = tab == "affixes" and reads
  local ready = affixes and own and #BN.Gear.Ready(build) or 0
  local at, of = BN.Gear.Round()
  local missing, tomes, bound, worn = 0, 0, 0, BN.WornAffixes()

  if reads and build == BN.Build() then
    for _, family in ipairs(affixes and build.affixes or {}) do
      missing = missing + ((BN.LearnedAffix(family) or 0) < TOP and (worn[family] and worn[family].rank or 0) < TOP and 1 or 0)
    end

    for _, wish in ipairs(tab == "echoes" and build.echoes or {}) do
      local echo = Echoes.Echo(wish.g, build.class)

      if echo and not (Echoes.Unlocked(echo)) then
        local binds = BN.BindsTome(echo)

        tomes, bound = tomes + (binds and 0 or 1), bound + (binds and 1 or 0)
      end
    end
  end

  local puts, asks = affixes and (of or ready > 1), affixes and build == BN.Build() and BN.MissingAffixes(build)[1]
  -- next to the list with the kinds there's only room for all three when each one is smaller
  local small = puts and missing > 0 and asks

  UI.Show(part.putAll, puts)
  part.putAll:Wide(small and 104 or 162, 22)
  part.putAll:Words(of and format("Stop (%d of %d)", at, of) or format("Enhance all (%d)", ready))
  local first = part.step and part.step[4]

  part.putAll:Look(of and "quiet" or first == "affixes" and "main" or "plain")
  part.putAll:Usable(of ~= nil or not BN.Gear.Putting())
  UI.Show(part.buyAll, missing > 0)
  part.buyAll:Wide(small and 138 or 162, 22)
  part.buyAll:Words(format("Buy what's missing (%d)", missing))
  part.buyAll:ClearAllPoints()
  part.buyAll:SetPoint("TOPLEFT", LEFT + (puts and (small and 108 or 166) or 0), -318)
  UI.Show(part.askAll, asks)
  part.askAll:Wide(small and 80 or 120, 22)
  local has = asks and BN.AffixesFromPlayers() or 0

  part.askAll:Words(has > 0 and BN.Speak("Players have %d", has) or "Ask for them")
  -- only one golden button at a time
  part.askAll:Look(has > 0 and not puts and not first and build == BN.Build() and "main" or "plain")
  part.askAll:ClearAllPoints()
  part.askAll:SetPoint("TOPLEFT", LEFT + (small and 250 or (puts and 166 or 0) + (missing > 0 and 166 or 0)), -318)
  local follows = tab == "echoes" and reads and build == BN.Build()
  local shelf = follows and #(BN.Little.Tomes(build)) or 0

  UI.Show(part.tally, follows)
  part.tally:Look(BN.opt.tally and "on" or "quiet")
  UI.Show(part.shelf, shelf > 0)

  -- at level 1, when there are tomes to switch, nobody has an Echo that could be better
  local better = follows and shelf == 0 and Grades.Count(Grades.Rows(build)) or 0

  UI.Show(part.grades, better > 0)
  part.grades:Words(format("Upgrade Echoes (%d)", better))
  part.shelf:Words(format("Switch %s", BN.Plural(shelf, "tome")))
  UI.Show(part.tomes, tomes > 0)
  part.tomes:Words(format("Buy the missing tomes (%d)", tomes))
  part.bound = bound
  UI.Show(part.twice, affixes)
  part.anvil = affixes and own and (BN.Belt.CanSalvage() and "Enhance and Learn work right here, with your anvil." or "Enhance and Learn take the Portable Affix-Anvil, or an Enchanted Anvil's open window.") or nil
end

-- "10 rerolls", with the number brighter than its name
local function Figure(count, one, more)
  return (gsub(BN.Tongue(BN.Plural(count, one, more)), "%d[%d,.]*", function(number) return UI.WHITE .. number .. "|r" end, 1))
end

local HINTS = { echoes = "Find one to add: its name or what it does", affixes = "Find one: its name or what it does" }

function page.refresh()
  local build, mine = Shown()

  editing = editing and mine
  part.where:Refresh()

  local count = Sides(build)

  part.step = Next(build)

  local progress = build and Card(build, mine)

  if tab == "swap" and not progress then
    tab = "echoes"
  end

  local spare = progress and BN.Swap.Others(build) or {}
  local typing = editing and (tab == "echoes" or tab == "affixes")
  -- an empty build begins with something to choose from
  local adding = typing and (words ~= "" or browsing or #build[tab] == 0)

  for _, one in ipairs({ part.card, part.box }) do
    UI.Show(one, build)
  end

  part.tabs:Show(build)
  part.tabs:Refresh()
  UI.Show(part.tabs.buttons[SWAP], progress)
  part.tabs.buttons[SWAP]:Words(spare[1] and format("Swap (%d)", #spare) or "Swap")

  for _, one in ipairs({ part.goal, part.role }) do
    one:Show(editing)
    one:Refresh()
  end

  for _, name in ipairs({ "fits", "as", "copy", "rename" }) do
    UI.Show(part[name], editing)
  end

  UI.Show(part.by, not editing)
  UI.Show(part.far, not editing)
  UI.Show(part.bar, not editing and progress)
  UI.Show(part.share, mine and not editing)
  UI.Show(part.link, build and not editing)
  part.link:ClearAllPoints()
  part.link:SetPoint("TOPLEFT", mine and 284 or 390, -34)
  part.by:SetWidth(mine and (part.squeezed and 190 or 266) or 370)
  UI.Show(part.edit, mine)
  UI.Show(part.drop, mine and editing)
  UI.Show(part.add, typing)
  UI.Show(part.kind, tab == "affixes" and build)
  Below(build)
  part.kind:Refresh()
  part.add:SetWidth(MAIN - (tab == "affixes" and 218 or 96))
  part.browse:ClearAllPoints()
  part.browse:SetPoint("TOPLEFT", LEFT + MAIN - (tab == "affixes" and 214 or 92), -318)
  UI.Show(part.browse, typing and #build[tab] > 0)
  part.browse:Words(typing and (adding and format("My list (%d)", #build[tab]) or "Add more") or "")
  part.add.hint:SetText(HINTS[tab] or "")

  -- nothing chosen
  local others = where == "others" and source ~= "top"
  local trouble = others and BN.Channel.Trouble()

  UI.Show(part.bull, not build)
  UI.Show(part.first, not build and (count == 0 and where == "mine" or others and source == "all"))
  part.first:Words(where == "others" and "Look at Moophisto's pick" or "New build")
  UI.Show(part.own, not build and count == 0 and where == "mine" and not BN.MyOwn.On())

  for _, line in ipairs(part.key) do
    UI.Show(line[1], not build and others)
    UI.Show(line[2], not build and others)
  end
  part.none:SetText(build and "" or trouble or where == "others" and "Click a build at the left to look at it. The best ones are at the top." .. (others and Looking() and format(
    "\n\nPlayers who share one have up to %d seconds to answer.", LOOKING) or "") or count > 0 and "Click a build at the left to look at it." or
    "A build says which Echoes, talents and gear you want.\nI find the Echoes for you while you level.")

  for _, name in ipairs({ "trees", "take", "learn", "points", "mine", "clear" }) do
    UI.Show(part[name], false)
  end

  part.blank:SetText("")

  if build then
    UI.Show(part.finds, adding)
    UI.Show(part.echoes, tab == "echoes" and not adding)

    local named = editing and tab == "echoes" and not adding

    UI.Show(part.names, named)
    part.echoes:ClearAllPoints()
    part.echoes:SetPoint("TOPLEFT", 1, named and -HIGH or -2)
    part.echoes:Rows(named and ROWS - 2 or ROWS - 1)

    -- also while you add some, so that you see when it's full
    local sums = tab == "echoes" and (editing or #build.echoes > 0)

    UI.Show(part.sum, sums)
    part.finds:Rows(sums and ROWS - 1 or ROWS)

    if sums then
      DrawSum(part.sum, build)
    end

    UI.Show(part.affixes, tab == "affixes" and not adding)
    UI.Show(part.stats, tab == "stats")
    UI.Show(part.swap, tab == "swap")
    UI.Show(part.gear, tab == "gear")
    UI.Show(part.glyphs, tab == "glyphs")
    UI.Show(part.skills, tab == "skills")

    if adding then
      part.finds:Set(Finds(build), "Nothing has these words.")
    elseif tab == "echoes" then
      part.echoes:Set(EchoItems(build), mine and "No Echo on the list yet. Click Edit to add some." or "No Echoes in it.")
    elseif tab == "affixes" then
      part.affixes:Set(AffixItems(build), kind ~= 0 and #build.affixes > 0 and "None of this kind on the list." or mine and "No affix on the list yet. Click Edit to add some." or
        "No affixes in it.")
    elseif tab == "gear" then
      part.gear:Draw(build, mine)
    elseif tab == "glyphs" then
      part.glyphs:Draw(build, mine, part.step ~= nil and part.step[4] == "glyphs")
    elseif tab == "skills" then
      part.skills:Draw(build, realOf and realOf[1] == build and realOf[2] or rated and rated.setup)
    elseif tab == "talents" then
      Trees(build, mine)
    elseif tab == "stats" then
      local list, has = {}, {}

      part.armor:Show(editing)
      part.armor:Refresh()
      UI.Show(part.armorWord, editing)
      UI.Show(part.wears, not editing)
      part.wears:SetText(Wears(build, mine))

      list[1] = build.from and build.from.stats and { remark = build.from.stats } or nil

      for place, key in ipairs(build.stats or {}) do
        has[key] = place
        list[#list + 1] = { place = place, name = BN.Stat(key).name, now = build.class == BN.class and BN.StatNow(key) or "", theirs = build.values and build.values[key] }
      end

      -- while you change them all stats are next to it
      part.order.empty:SetWidth(editing and 184 or MAIN - 30)
      part.order:Set(list, editing and "Click a stat at the right.\nThe first one counts most." or mine and "No stats yet. Click Edit to choose some." or "No stats in it.")

      for index, stat in ipairs(BN.STATS) do
        UI.Show(part.chips[index], editing)
        part.chips[index]:Look(has[stat.key] and "on" or "quiet")
      end
    else
      DrawSwap(build, spare)
    end
  end

  -- below
  local rerolls, banishes, freezes = Echoes.Tools()
  local rival = Echoes.Rival()
  local kept, places = BN.Locks.State()

  part.auto:Set(BN.MyOwn.Takes())
  part.autoTalents:Set(BN.opt.talents and not BN.MyOwn.On())

  if gone and (not editing or gone.build ~= build) then
    gone = nil
  end

  UI.Show(part.undo, gone)
  -- how many orbs you have stands there on every tab. The affixes have a line of their own above it.
  local low = tab == "affixes" and build and not editing

  part.foot:SetPoint("TOPLEFT", LEFT + 4, low and -359 or -347)

  if rival and BN.MyOwn.Takes() and not low then
    part.foot:SetText(UI.EMBER .. rival .. "|r")
  elseif BN.Build() and BN.opt.talents and not BN.Build().talents and tab == "talents" then
    part.foot:SetText(UI.EMBER .. "The build that you follow has no talents yet, so I can't learn any. Click Talents, then Edit, to plan them.|r")
  else
    local about = tab == "echoes" or tab == "swap"
    local hint = not build and "" or gone and UI.GOLD .. BN.Speak("%s is out. Click: put it back.", gone.name) .. "|r" or BN.Tongue(editing and (tab == "echoes" or tab == "affixes" or tab == "stats")
      and "Pull a line to where you want it with the mouse. The one at the top counts most." or not about and "" or not BN.Build() and "Follow a build first." or BN.MyOwn.On() and "You make your own build, so nothing is picked for you."
      or BN.opt.echoes and (BN.opt.grace > 0 and format("The bar says what it takes, and why. You have %d seconds to say no.", BN.opt.grace) or "They're taken at once. The chat says which one, and why.")
      or "Off: the pointer says which one to pick.")
    local have = { Figure(Echoes.Orbs(), "orb"), Figure(rerolls, "reroll") }

    -- what you have none of doesn't need a word
    have[#have + 1] = banishes > 0 and Figure(banishes, "banish", "banishes") or nil
    have[#have + 1] = freezes > 0 and Figure(freezes, "freeze") or nil
    have[#have + 1] = places > 0 and BN.Speak("Locked for your next life: %d of %d.", kept, places) or nil
    BN.Verbatim(part.foot, (low and "" or hint .. "\n") .. table.concat(have, "    "))
  end

  BN.HeadLine(BN.Build() and "You follow " .. BN.Build().name or "")
end

function page.show(more)
  editing = false
  Write()

  -- somebody without a build sees the ones of others first
  if more == "others" or where == "mine" and not BN.Builds()[1] then
    where = "others"
  elseif (more == "mine" or more == "swap" and BN.Build()) and where ~= "mine" and BN.Builds()[1] then
    where, preview, previewOf, away = "mine", nil, nil, nil
  end

  -- "Yours" means the build itself: whoever was on "Swap" last sees its Echoes
  if more == "mine" and where == "mine" and tab == "swap" then
    tab = "echoes"
  end

  local back = away ~= nil and away == preview

  away = nil

  if where == "others" and back then
    AskOthers()
  elseif where == "others" then
    preview, previewOf = nil, nil
    AskOthers()
  elseif more == "swap" and BN.Build() then
    -- the build that you follow, and what isn't in it
    Pick(BN.Build())
    tab = "swap"
  end
end

-- For the walkthroughs: what there is to point at, and how to show it

page.parts = function()
  -- the ways to a new build are all in one menu
  return setmetatable({ list = part.sides and part.sides[where], now = part.new, live = part.new, import = part.new }, { __index = part })
end

function BN.TomesSide(side)
  if where ~= side then
    where = side

    if side == "others" then
      AskOthers()
    else
      preview, previewOf = nil, nil
    end

    BN.Changed()
  end
end

-- one of your own builds, for the search
function BN.OpenOwnBuild(build)
  BN.OpenPage("tomes")
  Pick(build)
  BN.Changed()
end

-- the build for a hero that farms, for your class
function BN.TomesFarm()
  BN.OpenPage("tomes", "others")
  source, preview, previewOf = "all", nil, nil
  LookAt((BN.Know.Make(BN.class, nil, nil, true)), "farmalt")
  tab = "echoes"
  Write()
  BN.Changed()
end

-- a tab with something in it: the build that shows, the one that you follow, or Moophisto's pick
function BN.TomesTab(name)
  if not BN.PageOpen("tomes") then
    BN.OpenPage("tomes")
  end

  if not Shown() then
    local mine = BN.Build()

    if mine then
      Pick(mine)
    else
      where = "others"
      LookAt((BN.Know.Make(BN.class)), "moo")
    end
  end

  tab, editing = name, false
  Write()
  BN.Changed()
end

function BN.TomesLooking()
  return preview
end

-- how many stacks of the build that you follow could be better, 0 while you look at another one
function BN.TomesRises()
  local build, shows = BN.Build(), Shown()

  return build and (not shows or shows == build) and Grades.Count(Grades.Rows(build)) or 0
end

BN.Start(function()
  -- reads what the Echoes do, a few at a time, so that they can be found by it
  BN.Every(0.2, function()
    local build = editing and BN.PageOpen("tomes") and Shown()

    if build then
      Echoes.Learn(build.class)
    end
  end)
end)

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return where == "mine" and tab == "swap" and tab or where
end

BN.Page(page)
