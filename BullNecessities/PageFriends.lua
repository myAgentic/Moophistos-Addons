-- Friends and guild in one window, in the place of the game's own one: who's online, where, and what each of them plays, with Echoes, affixes, gear, stats, talents and glyphs. A click on somebody asks his
-- addon for that. Of those who don't have this addon it shows what others have seen or told. See Folk.lua, Live.lua and ViewPeek.lua.

local _, BN = ...

local UI, Folk, Live = BN.UI, BN.Folk, BN.Live
local format, find, lower = string.format, string.find, string.lower

local WIDE, HIGH = 860, 560
local INNER, LEFT = WIDE - 28, 304
local ROWS, LINE = 20, 20
local FRESH = 300                       -- seconds until a click on the same one asks him again

local page = { name = "friends", label = "Friends and guild", moo = 12, big = { WIDE, HIGH } }
local part = {}
local view, words, online, order = "friends", "", false, "name"
local chosen                            -- the name of the one that you look at
local asked = {}                        -- name -> when he was asked

local ORDERS = { { "name", "By name" }, { "level", "By level" }, { "zone", "By place" }, { "rank", "By rank" } }

local function Color(class)
  return RAID_CLASS_COLORS[class or ""] or { r = 0.8, g = 0.78, b = 0.82 }
end

local function List()
  local list = {}

  for _, player in ipairs(view == "guild" and Folk.Guild() or view == "find" and (Folk.Found()) or Folk.Friends()) do
    local text = lower(table.concat({ player.name, player.zone or "", player.note, player.rank or "", BN.CLASSES[player.class or ""] or "", player.guild or "", tostring(player.level) }, " "))

    local as = view ~= "find" and not player.on and BN.People.Where(player.name)

    -- somebody who's one talk with all characters can be online with another one than the one on your list
    player.as = as and lower(as) ~= lower(player.name) and as or nil

    if (player.on or player.as or not online or view == "find") and (view == "find" or words == "" or find(text, words, 1, true)) then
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
  row.dot = UI.Art(row, "Dot", 6, -6, 8, 8, "OVERLAY")
  row.name = UI.Line(row, "GameFontHighlightSmall", 19, -4, 96)
  row.level = UI.Line(row, "GameFontHighlightSmall", 116, -4, 22, "RIGHT")
  row.where = UI.Line(row, "GameFontHighlightSmall", 146, -4, 116)
  row.where:SetTextColor(0.72, 0.66, 0.75)
  row.bull = UI.Icon(row, 264, -2, 16)
  row.bull:SetTexture(BN.ART .. "Icon")
end

local function Paint(row, player)
  local color = Color(player.class)

  BN.Verbatim(row.name, player.name)
  row.name:SetTextColor(color.r, color.g, color.b)
  row.name:SetAlpha((player.on or player.as) and 1 or 0.55)
  row.level:SetText(player.level > 0 and player.level or "")
  row.where:SetText(player.as and UI.GREEN .. BN.Speak("playing as %s", player.as) .. "|r" or (player.status ~= "" and UI.EMBER .. player.status .. "|r " or "") .. (player.zone or Folk.Away(player) or ""))
  row.dot:SetVertexColor((player.on or player.as) and 0.5 or 0.45, (player.on or player.as) and 0.85 or 0.42, (player.on or player.as) and 0.58 or 0.48)
  UI.Show(row.bull, player.has)
end

-- What's known of the one that you look at: the build, what goes with it, and a sentence on where it's from
local function Known(player)
  if player.name == BN.name then
    local setup = BN.Setups.Read((BN.Setups.Answer()) or "")

    return setup and setup.build, setup, UI.GREEN .. BN.Tongue("That's you, the way others see you.") .. "|r"
  end

  local live = Live.Now()

  if live and lower(live.name) == lower(player.name) then
    local build, real = Live.Build()

    if live.state == "asking" then
      return build, live.setup, BN.Speak("Asking %s...", player.name)
    elseif live.state == "all" then
      return build, live.setup, UI.GREEN .. BN.Tongue("Real: told by this player's own addon, just now.") .. "|r"
    elseif build and live.gear then
      return build, nil, UI.EMBER .. BN.Tongue("Seen from outside: the gear is real, and what else is known.") .. "|r", real
    end
  end

  local build, _, from = Live.Known(player.name, player.class)

  if from and from.setup then
    return build, from.setup, UI.GREEN .. BN.Speak("Real: told by this player's own addon on %s.", date("%b %d", from.at)) .. "|r"
  elseif build then
    return build, nil, UI.EMBER .. BN.Tongue("Put together from what this player has told, and what others have seen.") .. "|r"
  elseif live and lower(live.name) == lower(player.name) then
    return nil, nil, live.state == "none" and BN.Speak("%s has Bull Necessities by Moophisto, but doesn't share.", player.name) or live.state == "gone" and BN.Speak("%s isn't online any more.", player.name) or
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
  part.views = UI.Choice(frame, 0, 0, { { "friends", "Friends", 98 }, { "guild", "Guild", 98 }, { "find", "Find players", 102, "Players who are online, by name, class, place, guild or level." } }, function() return view end, function(value)
    view, chosen = value, nil
    Folk.Ask(value)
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
  part.order = UI.Drop(frame, 192, -28, LEFT - 192, ORDERS, function() return order end, function(value)
    order = value
    BN.Changed()
  end)
  part.go = UI.Button(frame, "Search", 192, -28, LEFT - 192, Look, "main", 20)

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
  part.sum = UI.Line(frame, "GameFontHighlightSmall", 2, -486, LEFT - 4)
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
  local card = UI.Box(frame, at, 0, wide, 78, 0.85, 0.55)

  part.card = card
  part.name = UI.Line(card, "GameFontNormalLarge", 12, -10, wide - 270)
  part.who = UI.Line(card, "GameFontHighlightSmall", 12, -33, wide - 24)
  part.note = UI.Line(card, "GameFontHighlightSmall", 12, -53, wide - 24)
  part.note:SetTextColor(0.72, 0.66, 0.75)
  part.whisper = UI.Button(card, "Whisper", wide - 252, -8, 80, function()
    if BN.Does("chat") then
      BN.OpenTalk(part.player.name)
    else
      ChatFrame_SendTell(part.player.as or part.player.name)
    end
  end, "main", 22)
  part.invite = UI.Button(card, "Invite", wide - 168, -8, 72, function() BN.Invite(part.player.as or part.player.name) end, "plain", 22)
  part.more = UI.Drop(card, wide - 92, -8, 82, Ways, function() return "more" end, Do, 22)

  part.from = UI.Label(frame, "GameFontHighlightSmall", at + 4, -86, wide - 100)
  part.from:SetHeight(26)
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
end

-- which of the three lists it shows
function BN.FriendsAt()
  return view
end

function page.show(more)
  if more == "guild" or more == "find" or more == "friends" then
    view, chosen = more, view == more and chosen or nil
  end

  Folk.Ask("friends")
  Folk.Ask("guild")
end

function page.refresh()
  local list, player, count = List(), nil, 0
  local all = view == "guild" and Folk.Guild() or view == "find" and list or Folk.Friends()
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
  part.search.hint:SetText(BN.Tongue(view == "find" and "Name, class, place, guild or 70-80" or "Search"))
  UI.Show(part.order, view ~= "find")
  UI.Show(part.go, view == "find")
  part.go:Words(looking and "Looking..." or "Search")
  UI.Show(part.online, view ~= "find")
  part.online:Set(online)
  part.list:Set(list, view == "guild" and not (IsInGuild and IsInGuild()) and "You aren't in a guild." or view == "find" and (looking and "Looking..." or "Type something above and press Enter.\n\nmage 80 or c-\"Mage\" 80-80\nz-\"Dalaran\"\ng-\"Name of a guild\"") or
    words ~= "" and "Nobody has these words." or view == "friends" and "No friends on this character yet." or "The server hasn't told yet.")

  local motd = view == "guild" and GetGuildRosterMOTD and GetGuildRosterMOTD() or ""

  part.sum:SetText(view == "find" and (#list > 0 and BN.Speak("%s found", BN.Plural(#list, "player")) or "") or BN.Speak("%d of %d online", count, #all) .. (motd ~= "" and UI.GREY .. "   " .. motd .. "|r" or ""))
  UI.Show(part.add, view == "friends" or view == "guild" and CanGuildInvite and CanGuildInvite())
  part.add:Words(view == "guild" and "Invite" or "Add")
  UI.Show(part.ranks, view == "guild" and BN.HasPage("ranks"))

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
      "last seen %s ago", Folk.Away(player)) or BN.Tongue("not online"))) .. (player.zone and player.zone ~= "" and ", " .. player.zone or "") .. (setup and ", " .. BN.Speak("gear level %d, Torment %s", setup.level or 0, (setup.torment or
      0) > 0 and MooLadder.Roman(setup.torment) or "0") or ""))
    part.note:SetText((player.rank and UI.GOLD .. player.rank .. "|r  " or "") .. (player.guild and "<" .. player.guild .. ">  " or "") .. player.note .. ((player.officer or "") ~= "" and UI.GREY .. "  (" .. player.officer .. ")|r" or
      ""))
    part.whisper:Usable((player.on or player.as) and player.name ~= BN.name)
    part.invite:Usable((player.on or player.as) and player.name ~= BN.name)
    part.more:Refresh()
    part.from:SetText(from or "")
    part.peek:Draw(build, setup)
  end

  part.known, part.real = build, real
  UI.Show(part.again, player and player.on and player.name ~= BN.name)
  part.again:Words(build and "Ask again" or "Ask")
  UI.Show(part.take, build and player.name ~= BN.name and #build.echoes > 0)
  UI.Show(part.whole, build)
  part.take:Words(build and build.class == BN.class and "Follow this build" or "Save this build")
  BN.HeadLine("")
end

page.parts = function() return setmetatable({ tabs = part.peek and part.peek.tabs, inside = part.peek and part.peek.box }, { __index = part }) end

BN.Page(page)
