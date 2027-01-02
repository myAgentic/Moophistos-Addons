-- Friends and guild in one window, in the place of the game's own one: who's online, where, and what each of them plays, with Echoes, affixes, gear, stats, talents and glyphs. A click on somebody asks his
-- addon for that. Of those who don't have this addon it shows what others have seen or told. See Folk.lua, Live.lua and ViewPeek.lua.
--
-- The tab Builds has everybody who plays with this addon, whether one knows them or not: each of them shares what he plays, see Setups.lua. One can search it for a name, a class, an Echo or an affix, and sort it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Folk, Live, Skin = BN.UI, BN.Folk, BN.Live, MooSkin
local format, find, lower = string.format, string.find, string.lower

local WIDE, HIGH = 860, 560
local INNER, LEFT = WIDE - 28, 304
local ROWS, LINE = 20, 20
local FRESH = 300                       -- seconds until a click on the same one asks him again

local page = { name = "friends", label = "Friends, guild and builds", moo = 12, big = { WIDE, HIGH } }
local part = {}
local view, words, online, order = "friends", "", false, "name"
local chosen                            -- the name of the one that you look at
local asked = {}                        -- name -> when he was asked
local whose = "all"                     -- of those that a search has found: "all", "with" this addon or "without"
local counts = { with = 0, without = 0, all = 0 }

local ORDERS = { { "name", "By name" }, { "level", "By level" }, { "zone", "By place" }, { "rank", "By rank" } }
-- the same for everybody's builds
local SORTS = { { "moo", "Moo rating" }, { "push", "Pushing" }, { "farm", "Farming" }, { "torment", "Torment" }, { "gear", "Gear level" }, { "prestige", "Prestige" }, { "new", "Newest" }, { "hard", "Easy first" }, { "name", "By name" } }
local sort, class = "moo", nil          -- how they're sorted, and of which class they are, nil for all of them
local made = {}                         -- { sign, at, list, all, rated }: that list doesn't have to be made anew all the time
local LASTS = 3                         -- seconds

-- two of the game's colors for classes are too dark to read on a dark ground, see PageChat.lua
local BRIGHT = { SHAMAN = { r = 0.3, g = 0.64, b = 1 }, DEATHKNIGHT = { r = 1, g = 0.35, b = 0.43 } }

local function Color(class)
  return BRIGHT[class or ""] or RAID_CLASS_COLORS[class or ""] or { r = 0.8, g = 0.78, b = 0.82 }
end

-- the classes for a dropdown
local function Classes()
  local list = {}

  for name, words in pairs(BN.CLASSES) do
    local color = Color(name)

    list[#list + 1] = { name, format("|cff%02x%02x%02x%s|r", color.r * 255 + 0.5, color.g * 255 + 0.5, color.b * 255 + 0.5, BN.Tongue(words)), words }
  end

  table.sort(list, function(a, b) return a[3] < b[3] end)
  table.insert(list, 1, { "all", "All classes" })

  return list
end

-- everybody's builds, as players of the list
local function Builds()
  local sign = table.concat({ class or "", words, sort, online and "on" or "" }, "|")

  if made.sign == sign and GetTime() - made.at < LASTS then
    return made.list
  end

  local all = BN.Setups.Everybody(class)
  local own = BN.Setups.Read(BN.Setups.Code() or "")
  local fits, list, ready = {}, {}, true

  if own and (not class or own.build.class == class) then
    own.by, own.at = BN.name, time()
    all[#all + 1] = own
  end

  for _, setup in ipairs(all) do
    local one = BN.Know.Entry(setup)

    ready = ready and one.moo ~= nil

    if (not online or setup.by == BN.name or BN.Setups.Here(setup.by)) and (words == "" or BN.Know.Matches(one, words)) then
      fits[#fits + 1] = one
    end
  end

  for index, one in ipairs(BN.Know.Sorted(fits, sort)) do
    local setup = one.setup
    local tree = BN.Talents.Main(setup.build)

    list[index] = { name = setup.by, class = one.class, level = setup.char, on = setup.by == BN.name or BN.Setups.Here(setup.by), status = "", note = "", entry = one, tree = tree or BN.Role(one.role)[2],
      tipTitle = setup.by, tip = BN.Speak("Level %d %s, gear level %d, %s, prestige %d", setup.char, (tree and tree .. " " or "") .. BN.Tongue(BN.CLASSES[one.class]), setup.level or 0,
        BN.TormentWord(setup.torment), setup.prestige or 0) .. (one.moo and one.cost and "\n" .. BN.Tongue(BN.Know.Words(one)) or "") }
  end

  made = { sign = sign, at = GetTime(), list = list, whole = all, ready = ready }

  return list
end

-- The ratings of so many builds take a while, so they're made a few at a time while one looks at them
local toldAt = 0

local function Rate()
  if view ~= "builds" or made.ready ~= false or not BN.PageOpen("friends") then
    return
  end

  local count, waits = 0, false

  for _, setup in ipairs(made.whole) do
    if not BN.Know.Entry(setup).moo then
      waits = true

      if BN.Know.Ready(setup.build.class) then
        BN.Know.Entry(setup, true)
        count = count + 1

        if count >= 4 then
          break
        end
      end
    end
  end

  if not waits or count > 0 and GetTime() - toldAt > 1 then
    toldAt = GetTime()
    made.sign = nil
    BN.Changed()
  end
end

BN.Start(function() BN.Every(0.05, Rate) end)

local function List()
  if view == "builds" then
    return Builds()
  end

  local list = {}

  counts.with, counts.without, counts.all = 0, 0, 0

  for _, player in ipairs(view == "guild" and Folk.Guild() or view == "find" and (Folk.Found()) or Folk.Friends()) do
    local text = lower(table.concat({ player.name, player.zone or "", player.note, player.rank or "", BN.CLASSES[player.class or ""] or "", player.guild or "", tostring(player.level) }, " "))

    local as = view ~= "find" and not player.on and BN.People.Where(player.name)

    -- somebody who's one talk with all characters can be online with another one than the one on your list
    player.as = as and lower(as) ~= lower(player.name) and as or nil

    if view == "find" then
      player.has = Folk.Uses(player.name, true)
      counts.all, counts.with, counts.without = counts.all + 1, counts.with + (player.has and 1 or 0), counts.without + (player.has == false and 1 or 0)

      local has = BN.Meet.Has(player.name)

      player.tipTitle = player.name
      player.tip = BN.Speak("Level %d", player.level) .. (player.guild and ", <" .. player.guild .. ">" or "") .. "\n" .. (player.has and BN.Speak("Has Bull Necessities by Moophisto%s", type(has) == "string" and " " .. has or "") or
        BN.Tongue(player.has == false and "Doesn't have Bull Necessities by Moophisto" or "Nobody knows yet whether this one has Bull Necessities by Moophisto."))
      player.about = player.tip
    end

    if view == "find" and (whose == "all" or whose == "with" and player.has or whose == "without" and player.has == false) then
      list[#list + 1] = player
    elseif view ~= "find" and (player.on or player.as or not online) and (words == "" or find(text, words, 1, true)) then
      player.has = player.on and Folk.Has(player.name)
      list[#list + 1] = player
    end
  end

  table.sort(list, function(a, b)
    local left, right = (a.on or a.as) and true or false, (b.on or b.as) and true or false

    if left ~= right then
      return left
    elseif order == "level" and a.level ~= b.level then
      return a.level > b.level
    elseif order == "zone" and (a.zone or "") ~= (b.zone or "") then
      return (a.zone or "") < (b.zone or "")
    elseif order == "rank" and (a.order or 99) ~= (b.order or 99) then
      return (a.order or 99) < (b.order or 99)
    end

    return a.name < b.name
  end)

  return list
end

local function Row(row)
  -- a full dot for online, and an empty ring for everybody else, so that it isn't the color alone
  row.dot = UI.Art(row, "Dot", 7, -6, 8, 8, "OVERLAY")
  row.name = UI.Line(row, "GameFontHighlightSmall", 19, -4, 96)
  row.level = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", 116, -4, 22, "RIGHT"), "soft")
  row.where = UI.Line(row, "GameFontHighlightSmall", 146, -4, 116)
  Skin.Ink(row.where, "soft")
  row.bull = UI.Icon(row, 264, -2, 16)
  row.bull:SetTexture(BN.ART .. "Icon")
  -- only for a search: the prestige
  row.rank = UI.Icon(row, 220, -3, 14)
  row.count = UI.Line(row, "GameFontHighlightSmall", 236, -4, 27)
  -- only for builds: Torment, and the Moo rating with its sign
  row.torment = UI.Line(row, "GameFontHighlightSmall", 190, -4, 44, "RIGHT")
  Skin.Ink(row.torment, "soft")
  row.moo = UI.Line(row, "GameFontHighlightSmall", 236, -4, 26, "RIGHT")
  row.sign = UI.Art(row, "Ratings", 265, -4, 12, 12, "OVERLAY")
  row.sign:SetTexCoord(2 / 4, 3 / 4, 0, 1)
end

local function Here(row, on)
  row.dot:SetTexture(BN.ART .. (on and "Dot" or "Ring"))
  Skin.Fill(row.dot, on and "good" or "faint")
end

-- The prestige of somebody that a search has found, and nothing when nobody knows it. Only for the rows that one sees, so a long list asks nobody further down. Returns whether there's one.
local function Prestige(row, player)
  local count, more, rank, picture

  if view == "find" then
    count, more, rank = BN.NameTip.Prestige(player.name)
    picture = rank and BN.NameTip.Picture(rank)
    player.tip = player.about .. "\n" .. (player.zone and player.zone ~= "" and player.zone .. "\n" or "") .. BN.NameTip.Says(player.name)
    BN.NameTip.Want(player.name)
  end

  UI.Show(row.rank, picture)
  UI.Show(row.count, rank)
  row.rank:SetTexture(picture)
  row.count:SetText(rank and BN.NameTip.Short(count, more) or "")

  return rank ~= nil
end

local function Paint(row, player)
  local color = Color(player.class)
  local ranked = Prestige(row, player)

  BN.Verbatim(row.name, player.name)
  row.name:SetTextColor(color.r, color.g, color.b)
  row.name:SetAlpha((player.on or player.as or player.entry) and 1 or 0.75)

  for _, one in ipairs({ row.torment, row.moo, row.sign }) do
    UI.Show(one, player.entry)
  end

  row.where:ClearAllPoints()
  row.where:SetPoint("TOPLEFT", player.entry and 118 or 146, -4)
  row.where:SetWidth(player.entry and 76 or ranked and 72 or 116)

  if player.entry then
    local setup, moo = player.entry.setup, player.entry.moo

    row.level:SetText("")
    row.where:SetText(player.level < 80 and BN.Speak("Level %d", player.level) or BN.Tongue(player.tree or ""))
    row.torment:SetText(setup.torment > 0 and MooLadder.Roman(setup.torment) or "")
    row.moo:SetText(moo and moo > 0 and tostring(moo) or moo and "-" or "...")
    Here(row, player.on)
    row.bull:Hide()
    return
  end

  row.level:SetText(player.level > 0 and player.level or "")
  row.where:SetText(player.as and UI.GREEN .. BN.Speak("playing as %s", player.as) .. "|r" or (player.status ~= "" and UI.EMBER .. player.status .. "|r " or "") .. (player.zone or Folk.Away(player) or ""))
  Here(row, player.on or player.as)
  -- whoever is looked for has it, in color, or doesn't, in gray
  local gray = view == "find" and player.has == false

  UI.Show(row.bull, player.has or gray)
  row.bull:SetDesaturated(gray)
  row.bull:SetAlpha(gray and 0.3 or 1)
end

-- What's known of the one that you look at: the build, what goes with it, and a sentence on where it's from
local function Known(player)
  if player.name == BN.name then
    local setup = BN.Setups.Read((BN.Setups.Answer()) or "")

    return setup and setup.build, setup, BN.Tongue("That's you, the way others see you.")
  end

  local live = Live.Now()

  -- one of everybody's builds, as long as his addon hasn't just told a newer one
  if player.entry and not (live and lower(live.name) == lower(player.name) and live.state == "all") then
    local setup = player.entry.setup

    return setup.build, setup, BN.Speak("From their own addon, %s", date("%b %d", setup.at)), { boss = setup.boss, mobs = setup.mobs, bar = setup.bar }
  end

  if live and lower(live.name) == lower(player.name) then
    local build, real = Live.Build()

    if live.state == "asking" or live.state == "far" then
      return build, live.setup, BN.Speak("Asking %s...", player.name)
    elseif live.state == "all" then
      return build, live.setup, BN.Tongue("From their own addon, just now")
    elseif build and live.gear then
      return build, nil, BN.Tongue("Seen from outside: the gear is real, and what else is known."), real
    end
  end

  local build, _, from = Live.Known(player.name, player.class)

  if from and from.setup then
    return build, from.setup, BN.Speak("From their own addon, %s", date("%b %d", from.at))
  elseif build then
    return build, nil, BN.Tongue("Put together from what this player has told, and what others have seen.")
  elseif live and lower(live.name) == lower(player.name) then
    return nil, nil, live.state == "none" and BN.Speak("%s has Bull Necessities by Moophisto, but doesn't share.", player.name) or live.state == "gone" and BN.Speak("%s can't be reached right now, not even through the hidden channel.", player.name) or
      BN.Tongue("No answer. Only players who have Bull Necessities by Moophisto, too, can tell what they play. Of all others you see the gear when they stand near you.")
  end

  return nil, nil, player.on and BN.Tongue("A click on a name asks this player's addon. That takes a few seconds, and nobody sees a message.") or BN.Tongue("Nothing is known yet, and this player isn't online.")
end

local function Ask(player, again)
  if player and player.on and player.name ~= BN.name and (again or GetTime() - (asked[player.name] or -9999) > FRESH) then
    asked[player.name] = GetTime()
    Live.Ask(player.name)
  end
end

-- What one can do with somebody. It's put together anew for each player.
local function Ways()
  local player = part.player
  local list = { { "more", "More" } }

  if not player or player.name == BN.name then
    return list
  end

  local guild = Folk.Of(player.name, "guild")
  local mine = select(3, GetGuildInfo("player"))

  guild = guild and guild.kind == "guild" and guild or nil
  list[#list + 1] = part.known and { "link", "Link the build in chat" } or nil
  list[#list + 1] = Folk.IsFriend(player.name) and { "unfriend", "Take off my friends" } or { "friend", "Add to my friends" }
  list[#list + 1] = (Folk.IsFriend(player.name) or guild and CanEditPublicNote and CanEditPublicNote()) and { "note", "Change the note" } or nil
  list[#list + 1] = { "look", "Look at the gear, close by" }

  if guild and mine then
    list[#list + 1] = CanGuildPromote and CanGuildPromote() and guild.order > mine + 1 and { "promote", "Promote" } or nil
    list[#list + 1] = CanGuildDemote and CanGuildDemote() and guild.order > mine and guild.order < (GuildControlGetNumRanks() or 1) - 1 and { "demote", "Demote" } or nil
    list[#list + 1] = CanGuildRemove and CanGuildRemove() and guild.order > mine and { "remove", "Remove from the guild" } or nil
  elseif not guild and CanGuildInvite and CanGuildInvite() and player.on then
    list[#list + 1] = { "recruit", "Invite to the guild" }
  end

  return list
end

local function Do(what)
  local player = part.player

  if not player or what == "more" then
    return
  elseif what == "link" then
    local _, setup = Known(player)

    if part.known then
      BN.Links.Put(BN.Links.Text(part.known, setup and setup.code and setup or nil, player.name))
    end

    return
  elseif what == "friend" then
    AddFriend(player.name)
  elseif what == "unfriend" then
    UI.Ask("Take off your friends?", BN.Speak("%s isn't on your list of friends after that.", player.name), "Take off", function() RemoveFriend(player.name) end, "Keep")
  elseif what == "note" then
    UI.CodeBox("A note", BN.Speak(player.kind == "guild" and "Everybody in the guild sees it. For %s, up to 31 letters." or "Only you see it. For %s, up to 48 letters.", player.name), player.note, "Save", function(text)
      Folk.Note(player, strtrim(text))
    end)
  elseif what == "look" then
    local ok, why = Live.Ask(player.name)

    if not ok then
      BN.Say(why)
    end
  elseif what == "promote" then
    GuildPromote(player.name)
  elseif what == "demote" then
    GuildDemote(player.name)
  elseif what == "remove" then
    UI.Ask("Remove from the guild?", BN.Speak("%s isn't in the guild after that.", player.name), "Remove", function() GuildUninvite(player.name) end, "Keep", true)
  elseif what == "recruit" then
    GuildInvite(player.name)
  end

  Folk.Ask("friends")
end

local function Name(title, text, button, run)
  UI.CodeBox(title, text, "", button, function(name)
    name = strtrim(name)

    if name == "" then
      return false
    end

    run(name)
  end)
end

local function Look()
  local ok, why = Folk.Search(part.search:GetText())

  if not ok then
    BN.Say(why)
  end
end

function page.build(frame)
  part.views = UI.Choice(frame, 0, 0, { { "friends", "Friends", 68 }, { "guild", "Guild", 58 }, { "builds", "Builds", 68, "What everybody plays who has this addon: search it, sort it, and look at each of them." },
    { "find", "Find players", 101, "Players who are online, by name, class, place, guild or level." } }, function() return view end, function(value)
    view, chosen = value, nil

    if value ~= "builds" then
      Folk.Ask(value)
    end

    BN.Changed()
  end, 22, true)
  part.search = UI.Input(frame, 0, -28, 186, 60, "", function(value)
    if view ~= "find" then
      words = lower(strtrim(value))
      BN.Changed()
    end
  end, function()
    if view == "find" then
      Look()
    end
  end)
  UI.Tip(part.search, function() return view == "find" and "Find players" or nil end, "The same signs as with /who:\nn-\"Name\"\nc-\"Mage\" 80-80\nz-\"Dalaran\"\ng-\"Name of a guild\"")
  part.order = UI.Drop(frame, 192, -28, LEFT - 192, function() return view == "builds" and SORTS or ORDERS end, function() return view == "builds" and sort or order end, function(value)
    if view == "builds" then
      sort = value
    else
      order = value
    end

    BN.Changed()
  end)
  part.class = UI.Drop(frame, LEFT - 164, -462, 164, Classes, function() return class or "all" end, function(value)
    class = value ~= "all" and value or nil
    BN.Changed()
  end, 22)
  part.go = UI.Button(frame, "Search", 192, -28, LEFT - 192, Look, "main", 20)
  -- only with Moophisto's own key
  part.every = UI.Button(frame, "", LEFT - 58, -28, 58, function() Folk.Everyone() end, "plain", 20)
  UI.Tip(part.every, "Everyone", "Everybody who's online. One answer of the server has at most fifty names and only comes every few seconds, so it goes by classes, levels and races and takes some minutes. A click stops it. Only you have this button.")
  part.whose = UI.Choice(frame, 0, -462, { { "all", "Everybody", 100, "Everybody that the search has found." }, { "with", "With it", 98, "Only those who have Bull Necessities by Moophisto." }, { "without", "Without", 98,
    "Only those who don't have it." } }, function() return whose end, function(value)
    whose = value
    BN.Changed()
  end, 22)

  local box = UI.Box(frame, 0, -54, LEFT, ROWS * LINE + 2)

  part.list = UI.List(box, 1, -1, LEFT - 2, ROWS, LINE, Row, Paint, function(player)
    chosen = player.name
    Ask(player)
    BN.Changed()
  end)
  part.online = UI.Tick(frame, "Only those online", 0, -464, 130, function(on)
    online = on
    BN.Changed()
  end)
  part.sum = Skin.Ink(UI.Line(frame, "GameFontHighlightSmall", 2, -487, LEFT - 4), "soft")
  part.add = UI.Button(frame, "", LEFT - 164, -462, 88, function()
    if view == "guild" then
      Name("Invite to the guild", "The name of a player who's online.", "Invite", GuildInvite)
    else
      Name("Add a friend", "The name of the player.", "Add", AddFriend)
    end
  end, "quiet", 22)
  part.ranks = UI.Button(frame, "MooRanks", LEFT - 72, -462, 72, function() BN.OpenPage("ranks") end, "quiet", 22)
  UI.Tip(part.ranks, "MooRanks", "New ranks anywhere in the list, and many members promoted at once. It's a module of its own.")

  -- the one that you look at
  local at = LEFT + 10
  local wide = INNER - at
  local card = UI.Box(frame, at, 0, wide, 78)

  part.card = card
  part.name = UI.Line(card, "GameFontNormalLarge", 12, -10, wide - 270)
  part.who = UI.Line(card, "GameFontHighlightSmall", 12, -33, wide - 24)
  part.note = UI.Line(card, "GameFontHighlightSmall", 12, -53, wide - 24)
  Skin.Ink(part.note, "soft")
  part.rates = UI.Ratings(card, 12, -53, 50, 14)
  part.whisper = UI.Button(card, "Whisper", wide - 252, -8, 80, function()
    if BN.Does("chat") then
      BN.OpenTalk(part.player.name)
    else
      ChatFrame_SendTell(part.player.as or part.player.name)
    end
  end, "main", 22)
  part.invite = UI.Button(card, "Invite", wide - 168, -8, 72, function() BN.InvitePerson(part.player.as or part.player.name) end, "plain", 22)
  part.more = UI.Drop(card, wide - 92, -8, 82, Ways, function() return "more" end, Do, 22)

  -- as long as there's nobody to look at
  part.nobody = UI.Empty(frame, wide, 456, 12)
  part.nobody:SetPoint("TOPLEFT", at, 0)

  part.from = UI.Label(frame, "GameFontHighlightSmall", at + 4, -86, wide - 100)
  part.from:SetHeight(26)
  Skin.Ink(part.from, "soft")
  part.again = UI.Button(frame, "Ask again", INNER - 88, -84, 88, function() Ask(part.player, true) end, "quiet", 20)

  local body = CreateFrame("Frame", nil, frame)

  part.body = body
  body:SetPoint("TOPLEFT", at, -114)
  body:SetWidth(wide)
  body:SetHeight(342)
  part.peek = BN.PeekView(body, wide, 342)

  part.take = UI.Button(frame, "", at, -464, 170, function()
    local build = part.known and BN.AddBuild(BN.Copy(part.known))

    if build and build.class == BN.class then
      BN.Follow(build)
      BN.Say("You follow the build of %s now. It's in your list, on the page By the Tomes.", build.name)
    elseif build then
      BN.Say("The build of %s is in your list now, on the page By the Tomes.", build.name)
    end
  end, "main", 26)
  part.whole = UI.Button(frame, "Open it in By the Tomes", at + 176, -464, 164, function() BN.ShowBuild(part.known, part.player.name, part.real) end, "plain", 26)
  part.theirs = UI.Button(frame, "The game's window", INNER - 126, -464, 126, function() BN.Switch.Theirs("friends") end, "quiet", 26)
  part.link = UI.Button(frame, "Link in chat", INNER - 126, -464, 126, function() Do("link") end, "quiet", 26)
  UI.Tip(part.link, "Link in chat", "Puts a short link to this build into the line that you're writing, for any chat. Whoever has this addon clicks on it and gets the whole build.")
end

-- "/who mage 80", and whatever else wants to look for somebody
function BN.SearchPlayers(text)
  BN.OpenPage("friends", "find")
  part.search:Write(text)

  local ok, why = Folk.Search(text)

  if not ok then
    BN.Say(why)
  end
end

-- which of the lists it shows
function BN.FriendsAt()
  return view
end

function page.show(more)
  if more == "guild" or more == "find" or more == "friends" or more == "builds" then
    view, chosen = more, view == more and chosen or nil
  end

  Folk.Ask("friends")
  Folk.Ask("guild")
end

function page.refresh()
  local list, player, count = List(), nil, 0
  local all = view == "guild" and Folk.Guild() or (view == "find" or view == "builds") and list or Folk.Friends()
  local _, looking = Folk.Found()

  for _, one in ipairs(all) do
    count = count + (one.on and 1 or 0)
    -- somebody who's off the list for a moment, because of what you search, is still the one that you look at
    player = one.name == chosen and one or player
  end

  player = player or list[1]
  part.player = player

  for _, one in ipairs(list) do
    part.list.selected = player and one.name == player.name and one or part.list.selected
  end

  part.views:Refresh()
  part.order:Refresh()
  part.search.hint:SetText(BN.Tongue(view == "find" and "Name, class, place, guild or 70-80" or view == "builds" and "Name, class, Echo, affix" or "Search"))
  UI.Show(part.class, view == "builds")
  part.class:Refresh()
  UI.Show(part.order, view ~= "find")
  UI.Show(part.go, view == "find")
  local mine, going = BN.Quick.Allowed(), Folk.Progress()

  part.go:Wide(mine and 52 or LEFT - 192, 20)
  part.go:Words((mine and looking and looking.run == nil or Folk.Waits()) and (mine and "..." or "Looking...") or "Search")
  UI.Show(part.every, view == "find" and mine)
  part.every:Words(going and going.on and "Stop" or "Everyone")

  part.whose:Show(view == "find")
  part.whose:Refresh()

  if view == "find" then
    for index, count in ipairs({ counts.all, counts.with, counts.without }) do
      part.whose.buttons[index]:Words(BN.Tongue(({ "Everybody", "With it", "Without" })[index]) .. (counts.all > 0 and " " .. BN.Number(count) or ""))
    end
  end
  UI.Show(part.online, view ~= "find")
  part.online:Set(online)
  part.list:Set(list, view == "guild" and not (IsInGuild and IsInGuild()) and "You aren't in a guild." or view == "find" and (looking and "Looking..." or counts.all > 0 and (whose == "with" and "None of these has Bull Necessities by Moophisto." or "Nobody here is known to be without Bull Necessities by Moophisto.") or
    "Type something above and press Enter, or /who and the same words in any chat.\n\n\"mage 80\", \"Dalaran\", or a guild's name") or
    view == "builds" and (words ~= "" and "Nobody's build has these words." or online and "Nobody of them is online right now." or "The builds of others come in while you play.") or words ~= "" and "Nobody has these words." or view == "friends" and "No friends on this character yet." or "The server hasn't told yet.")

  local motd = view == "guild" and GetGuildRosterMOTD and GetGuildRosterMOTD() or ""

  part.sum:SetText(view == "builds" and BN.Speak("%s, %d online", BN.Tongue(BN.Plural(#list, "build")), count) or view == "find" and (going and (going.on or counts.all > 0 and Folk.Found() == going.list) and BN.Speak("%s of %s online, question %d of %d", BN.Number(counts.all), going.online and BN.Number(going.online) or "?", going.done, going.all) or
    counts.all > 0 and (counts.with + counts.without < counts.all and (counts.all - counts.with - counts.without == 1 and BN.Tongue("1 of these isn't known yet.") or BN.Speak("%d of these aren't known yet.", counts.all - counts.with - counts.without)) or BN.Tongue("The bull: has Bull Necessities by Moophisto.")) or "") or BN.Speak("%d of %d online", count, #all) .. (motd ~= "" and UI.GREY .. "   " .. motd .. "|r" or ""))
  UI.Show(part.add, view == "friends" or view == "guild" and CanGuildInvite and CanGuildInvite())
  part.add:Words(view == "guild" and "Invite" or "Add")
  UI.Show(part.ranks, view == "guild" and BN.HasPage("ranks"))

  -- with nobody on the left there's nobody to pick, but there are others
  part.nobody:Set(not player and (list[1] and "Pick somebody on the left to see what they play." or view ~= "find" and "Look for others: by name, class, place, guild or level.") or nil, not list[1] and "Find players", function()
    view = "find"
    BN.Changed()
  end)

  for _, one in ipairs({ part.card, part.from, part.body }) do
    UI.Show(one, player)
  end

  local build, setup, from, real

  if player then
    local color = Color(player.class)

    build, setup, from, real = Known(player)
    BN.Verbatim(part.name, player.name)
    part.name:SetTextColor(color.r, color.g, color.b)
    part.who:SetText(BN.Speak("Level %d", player.level) .. " " .. BN.Tongue(BN.CLASSES[player.class or ""] or "") .. (player.on and UI.GREEN .. ", " .. BN.Tongue("online") .. "|r" or player.as and UI.GREEN .. ", " .. BN.Speak("playing as %s", player.as) .. "|r" or ", " .. (Folk.Away(player) and BN.Speak(
      "last seen %s ago", Folk.Away(player)) or BN.Tongue("not online"))) .. (player.zone and player.zone ~= "" and ", " .. player.zone or "") .. (setup and ", " .. BN.Speak("gear level %d, %s", setup.level or 0, BN.TormentWord(setup.torment)) or ""))
    part.note:SetText((player.rank and UI.GOLD .. player.rank .. "|r  " or "") .. (player.guild and "<" .. player.guild .. ">  " or "") .. player.note .. ((player.officer or "") ~= "" and UI.GREY .. "  (" .. player.officer .. ")|r" or
      ""))
    -- nobody whispers to himself
    UI.Show(part.whisper, player.name ~= BN.name)
    UI.Show(part.invite, player.name ~= BN.name)
    part.whisper:Usable(player.on or player.as)
    part.invite:Usable(player.on or player.as)
    part.more:Refresh()
    part.from:SetText(from or "")
    part.peek:Draw(build, setup)
  end

  part.rates:Set(player and player.entry and player.entry.moo and player.entry.moo > 0 and player.entry or nil)

  part.known, part.real = build, real
  UI.Show(part.again, player and player.on and player.name ~= BN.name)
  part.again:Words(build and "Ask again" or "Ask")
  UI.Show(part.take, build and player.name ~= BN.name and #build.echoes > 0)
  UI.Show(part.whole, build)
  UI.Show(part.theirs, view ~= "builds")
  UI.Show(part.link, view == "builds" and build)
  -- one golden button at most: in the list of builds it's the build, in the search the search, and everywhere else a whisper
  part.take:Look(view == "builds" and "main" or "plain")
  part.whisper:Look((view == "friends" or view == "guild") and "main" or "plain")
  part.take:Words(build and build.class == BN.class and "Follow this build" or "Save this build")
  BN.HeadLine("")
end

page.parts = function() return setmetatable({ tabs = part.peek and part.peek.tabs, inside = part.peek and part.peek.box }, { __index = part }) end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)
