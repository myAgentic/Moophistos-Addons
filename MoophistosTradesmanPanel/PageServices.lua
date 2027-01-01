-- The page Services: what other players offer for gold or for things from the shop, what they're looking for, by category, and your own posts

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max = math.floor, math.max
local format = string.format

local WTB = "|cff7fd6ffWTB|r "
local view = { show = "all", words = "", way = false }
local form = { category = 1, each = false }

-- when a run starts, in words
local function Start(run)
  local at = run.start * 60

  return at <= time() and "now" or date(date("%j", at) == date("%j") and "%H:%M" or "%d.%m. %H:%M", at)
end

-- the short version for the list: "3 free, T30, 21:30"
local function Short(run)
  local list = {}

  if run and run.left then
    list[1] = run.left > 0 and format("%s%d free|r", UI.GREEN, run.left) or UI.GREY .. "full|r"
  elseif run and run.role then
    list[1] = TP.ROLES[run.role]
  end

  if run and run.tier then
    list[#list + 1] = "T" .. run.tier
  end

  if run and run.start then
    list[#list + 1] = Start(run)
  end

  return table.concat(list, ", ")
end

-- and the long one
local function Long(run)
  local list = {}

  if run and run.left then
    list[1] = run.left == 1 and "1 slot is free" or run.left > 0 and format("%d slots are free", run.left) or "full right now"
  elseif run and run.role then
    list[1] = "plays " .. TP.ROLES[run.role]
  end

  if run and run.tier then
    list[#list + 1] = "Torment " .. run.tier
  end

  if run and run.start then
    list[#list + 1] = Start(run) == "now" and "has started" or "starts " .. Start(run)
  end

  return #list > 0 and " " .. UI.GREEN .. table.concat(list, ", ") .. ".|r" or ""
end

local function Minutes()
  return tonumber(form.start:GetText())
end

-- look: a request and not an offer
local function OpenForm(place, look)
  local post = place and TP.MyPosts()[place]
  local run = post and post.run or {}

  form.open, form.place = true, place
  form.look = post and run.look or not post and look or false
  form.only = nil

  -- a new one is like the last one
  if post and post.only or not post and not TP.opt.all then
    form.only = post and post.only or TP.name
  end

  form.category, form.each = post and post.category or type(view.show) == "number" and view.show or 1, post and post.each or false
  form.items = post ~= nil and post.dp ~= nil
  form.slots:SetText(run.left and tostring(run.left) or "")
  form.tier:SetText(run.tier and tostring(run.tier) or "")
  form.was = run.start
  form.start:SetText(run.start and tostring(max(0, floor(run.start - time() / 60 + 0.5))) or "")
  form.startText = form.start:GetText()

  if run.role then
    TP.opt.role = run.role
  end

  form.text:SetText(post and post.text or "")
  form.gold:SetText(post and tostring(post.dp or post.gold) or "")
  form.text:SetFocus()
end

local function CloseForm()
  form.open = false
  form.text:ClearFocus()
  form.gold:ClearFocus()

  for _, box in ipairs({ form.slots, form.tier, form.start }) do
    box:ClearFocus()
  end
end

local function Run()
  local minutes = Minutes()

  return { look = form.look, left = form.slots:GetText(), tier = form.tier:GetText(), role = form.look and TP.opt.role or nil,
    -- the same number as before is the same start
    start = minutes and (form.was and form.start:GetText() == form.startText and form.was or floor(time() / 60) + minutes) or nil }
end

local function Send()
  local price = form.gold:GetText()

  if form.category <= TP.RUNS and (Minutes() or 0) > TP.RUN_AHEAD then
    return TP.Tell("A run can start in three days at the most, that's 4,320 minutes.", true)
  elseif form.category <= TP.RUNS and not form.look and (tonumber(form.slots:GetText()) or 0) > TP.RUN_SLOTS then
    return TP.Tell(format("%d free slots are the most.", TP.RUN_SLOTS), true)
  end

  -- without a number it would be a question about gold
  if form.items and not form.look and (tonumber(price) or 0) < 1 then
    return TP.Tell("How many DP do the things cost that you want for it? The rules want an exact number.", true)
  end

  local ok, place = TP.PutPost(form.place, form.category, form.items and not form.look and "" or price, form.each and not form.look, form.text:GetText(), form.only,
    form.items and not form.look and price or nil, Run())

  if not ok then
    return TP.Tell(place, true)
  end

  CloseForm()
  view.show, view.fresh = "mine", true

  if not TP.GoPublic("service", place) then
    return
  end

  TP.Tell(TP.Channel.Trouble() and "Saved, but nobody else sees it yet." or not form.only and "Your post is on the list, whichever of your characters you play." or
    form.only == TP.name and format("Your post is on the list as long as you play %s.", form.only) or format("Saved. It's on the list when you play %s.", form.only))
end

-- Opens the chat with a whisper that is ready to go out. When the player is offline it's a message for later, see Later.lua.
local function Whisper()
  local post = view.chosen

  if not TP.IsPublic(post) then
    return TP.Reach(post, "Hi! Your service is about things from Ebonhold's shop, and the rules want the exact price for those in /world first. Could you say it there? Then I can answer it.")
  end

  if post.run and post.run.look then
    return TP.Reach(post, format("Hi! You're looking for this: %s%s? I can help.", post.text, post.gold > 0 and format(", for %s gold", TP.Number(post.gold)) or ""))
  end

  TP.Reach(post, format("Hi! Is this still open: %s%s?", post.text, post.dp and format(" for shop items worth %s DP%s", TP.Number(post.dp), post.each and " a slot" or "") or
    post.gold > 0 and format(" for %s gold%s", TP.Number(post.gold), post.each and " a slot" or "") or ""))
end

local function Hide()
  TP.HidePlayer(view.chosen.who)
  TP.Tell(format("You don't see posts from %s any more, until you log out.", view.chosen.who))
end

local function BuildForm(page)
  local box = UI.Box(page, 0, 0, TP.WIDE, 312, 0.92)
  local kinds = {}

  form.box = box

  for index, one in ipairs(TP.SERVICES) do
    kinds[index] = { index, one[1], 78 }
  end

  form.title = UI.Label(box, "GameFontNormalLarge", 16, -14, 640)
  form.kindWord = UI.Label(box, "GameFontNormalSmall", 16, -46, 300)
  form.kinds = UI.Choice(box, 15, -62, kinds, function() return form.category end, function(category) form.category = category end)
  form.textWord = UI.Label(box, "GameFontNormalSmall", 16, -98, 300)
  form.text = UI.Input(box, 22, -114, 480, TP.POST_LETTERS, "For example: Torment 10 unlock, or T30 Naxxramas run", function() end)
  form.goldWord = UI.Label(box, "GameFontNormalSmall", 16, -150, 300)
  form.gold = UI.Count(box, 22, -166, 70, 6, function() end)
  form.kind = UI.Choice(box, 104, -166, { { false, "gold", 46 }, { true, "DP in shop items", 108 } }, function() return form.items end, function(items) form.items = items end)
  form.per = UI.Choice(box, 272, -166, { { false, "in all", 48 }, { true, "a slot", 48 } }, function() return form.each end,
    function(each) form.each = each end)
  form.hint = UI.Label(box, "GameFontHighlightSmall", 382, -164, 284)
  form.hint:SetHeight(26)
  form.coin = UI.Label(box, "GameFontHighlightSmall", 106, -171, 60)
  form.coin:SetText("gold")

  -- what only a run has
  local run = CreateFrame("Frame", nil, box)

  run:SetPoint("TOPLEFT", 0, -198)
  run:SetWidth(TP.WIDE)
  run:SetHeight(42)
  form.run = run
  form.first = UI.Label(run, "GameFontNormalSmall", 16, 0, 160)
  form.slots = UI.Count(run, 22, -16, 40, 2, function() end)
  form.ask = UI.Label(run, "GameFontHighlightSmall", 72, -14, 126)
  form.ask:SetText("With a number, players can ask for one with a click.")
  form.roles = UI.Choice(run, 15, -16, { { "d", "Damage", 60 }, { "h", "Healer", 52 }, { "t", "Tank", 42 } }, function() return TP.opt.role end, function(role) TP.opt.role = role end)
  UI.Label(run, "GameFontNormalSmall", 206, 0, 120):SetText("Torment")
  form.tier = UI.Count(run, 212, -16, 40, 2, function() end)
  UI.Label(run, "GameFontNormalSmall", 306, 0, 200):SetText("Starts in how many minutes?")
  form.start = UI.Count(run, 312, -16, 50, 4, function() end)
  form.when = UI.Label(run, "GameFontHighlightSmall", 374, -21, 290)
  form.everybody = UI.Everybody(box, 14, -242, 400, form)
  form.send = UI.Push(box, "Put it on the list", 14, -270, 180, Send)
  UI.Quiet(UI.Push(box, "Cancel", 200, -270, 110, CloseForm))
  form.note = UI.Label(box, "GameFontHighlightSmall", 324, -275, 340)
end

local function Build(page)
  local options = { { "all", "All", 34 } }

  for index, one in ipairs(TP.SERVICES) do
    options[#options + 1] = { index, one[1], ({ 60, 46, 66, 60, 58, 44 })[index] }
  end

  options[#options + 1] = { "mine", "Mine", 44 }

  local top = CreateFrame("Frame", nil, page)

  top:SetPoint("TOPLEFT")
  top:SetWidth(TP.WIDE)
  top:SetHeight(50)
  view.top = top
  view.input = UI.Input(top, 8, -2, 118, 30, "Search", function(text) view.words = text end)
  view.choice = UI.Choice(top, 134, -2, options, function() return view.show end, function(show) view.show, view.fresh = show, true end)
  view.offer = UI.Push(top, "Post yours", 586, -1, 90, function() OpenForm(nil) end)
  UI.Tip(view.offer, "Post yours", format("Offer something for gold: a run, a Torment unlock, a craft. Everybody with this panel sees it, and for "
    .. "three days after you've logged off, too. You can have %d posts, for all of your characters together or for one of them.", TP.POST_PLACES))

  view.looking = UI.Quiet(UI.Push(top, "I'm looking", 586, -27, 90, function() OpenForm(nil, true) end))
  UI.Tip(view.looking, "I'm looking for something", "Puts up what you want: a run, a Torment unlock, a craft. Say what you'd pay and what you play, and whoever offers that can whisper you. It counts as one of your posts.")
  view.ways = UI.Choice(top, 4, -28, { { false, "Everything", 70 }, { "offer", "Offered", 56 }, { "want", "Wanted", 54 } }, function() return view.way end, function(way) view.way, view.fresh = way, true end)
  UI.Label(top, "GameFontHighlightSmall", 232, -33, 100, "RIGHT"):SetText("In a run I play")
  view.roles = UI.Choice(top, 340, -28, { { "d", "Damage", 60 }, { "h", "Healer", 52 }, { "t", "Tank", 42 } }, function() return TP.opt.role end, function(role) TP.opt.role = role end)

  local box = UI.Box(page, 0, -56, TP.WIDE, 198)

  view.box = box

  for _, one in ipairs({ { "Service", 10, 200 }, { "Run", 250, 100 }, { "Price", 354, 116, "RIGHT" }, { "Player", 486, 90 }, { "Posted", 582, 80 } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  view.list = UI.List(box, 1, -23, TP.WIDE - 2, 9, 19, { { 24, 218 }, { 249, 122 }, { 375, 94, "RIGHT" }, { 485, 92 }, { 581, 76 } }, function(row, post)
    row.icon:SetTexture("Interface\\Icons\\" .. TP.SERVICES[post.category][2])
    row.text[1]:SetText((post.run and post.run.look and WTB or "") .. post.text)
    row.text[2]:SetText(Short(post.run))
    row.text[3]:SetText(TP.PostPrice(post))

    local bad = not post.mine and select(2, TP.Reviews(post.who)) or 0

    row.text[4]:SetText(post.mine and UI.GREEN .. "You|r" or (post.away and UI.GREY .. post.who .. "|r" or post.who) .. (bad > 0 and format("%s %d bad|r", UI.RED, bad) or ""))
    row.text[5]:SetText(post.away and UI.GREY .. "offline|r" or post.mine and not post.on and UI.GREY .. "Off|r" or not TP.IsPublic(post) and UI.ORANGE .. "not public|r" or post.mine and not TP.Offered(post) and UI.GREY .. post.only .. "|r" or TP.Ago(post.since))
  end, function(post, which)
    view.chosen = post

    if which == "RightButton" and not post.mine then
      Whisper()
    end
  end)
  view.none = UI.Label(box, "GameFontHighlightSmall", 80, -84, TP.WIDE - 160, "CENTER")

  local foot = UI.Box(page, 0, -260, TP.WIDE, 112)

  view.foot = foot
  view.icon = UI.Icon(foot, 10, -10, 40)
  view.text = UI.Label(foot, "GameFontNormal", 62, -9, 440)
  view.what = UI.Label(foot, "GameFontHighlightSmall", 62, -40, 440)
  view.first = UI.Push(foot, "", 520, -8, 146, function()
    local post = view.chosen

    if post.mine then
      TP.SwitchPost(post.place, not post.on)

      if not post.on then
        TP.GoPublic("service", post.place)
      end
    elseif TP.Joinable(post) then
      TP.AskForSlot(post)
    else
      Whisper()
    end
  end)
  view.second = UI.Push(foot, "", 520, -36, 146, function()
    if view.chosen.mine then
      OpenForm(view.chosen.place)
    elseif TP.Joinable(view.chosen) then
      Whisper()
    else
      Hide()
    end
  end)
  view.third = UI.Danger(UI.Push(foot, "Delete it", 520, -64, 146, function()
    if view.chosen.mine then
      TP.DropPost(view.chosen.place)
    else
      Hide()
    end
  end))
  view.shout = UI.Push(foot, "Send to /world", 520, -8, 146, function() TP.Shout("service", view.chosen) end)
  UI.Quiet(view.second)
  BuildForm(page)
end

local function RefreshForm()
  local used = 0

  UI.Show(form.box, form.open)
  UI.Show(view.top, not form.open)
  UI.Show(view.box, not form.open)

  for _ in pairs(TP.MyPosts()) do
    used = used + 1
  end

  if not form.open then
    return
  end

  local run, minutes = form.category <= TP.RUNS, Minutes()

  form.title:SetText(form.place and "Change your post" or form.look and "Look for something" or "Offer a service")
  form.kindWord:SetText(form.look and "What kind of thing is it?" or "What kind of service is it?")
  form.textWord:SetText(form.look and "What are you looking for?" or "What do you offer?")
  form.goldWord:SetText(form.look and "What do you pay?" or "What does it cost?")
  form.first:SetText(form.look and "What do you play?" or "Free slots")
  form.when:SetText(not minutes and "Leave it empty if there's no time yet." or minutes < 1 and "It starts now." or format("That's %s. An hour later it goes off the list.", Start({ start = floor(time() / 60) + minutes })))
  UI.Show(form.run, run)
  UI.Show(form.slots, not form.look)
  UI.Show(form.ask, not form.look)
  UI.Show(form.coin, form.look)

  for _, button in ipairs(form.roles.buttons) do
    UI.Show(button, form.look)
  end

  for _, choice in ipairs({ form.kind, form.per }) do
    for _, button in ipairs(choice.buttons) do
      UI.Show(button, not form.look)
    end
  end

  form.roles:Refresh()
  form.kinds:Refresh()
  form.kind:Refresh()
  form.per:Refresh()
  form.hint:SetText(form.look and "Leave it empty if they should tell you their price." or form.items and "Things from the shop worth exactly that much. It goes into /world, too, as the rules want." or
    "Leave it empty if people should ask.")
  form.everybody:Read()
  form.send:SetText(form.place and "Change it" or "Put it on the list")
  UI.Enable(form.send, form.place or used < TP.POST_PLACES)
  form.note:SetText(not form.place and used >= TP.POST_PLACES and UI.ORANGE .. format("You have %d posts already, that's the most. Delete one of "
    .. "them under Mine first.|r", TP.POST_PLACES) or form.place and "Everybody sees the change within a few seconds."
    or format("When you log off it stays for three days, marked as offline. This is post %d of %d for all of your characters.", used + 1, TP.POST_PLACES))
end

local function Refresh()
  TP.Channel.Want()

  local posts, chosen = TP.Posts(view.show ~= "all" and view.show or nil, view.words, view.way or nil), nil

  for _, post in ipairs(posts) do
    if view.chosen and post.who == view.chosen.who and post.place == view.chosen.place then
      chosen = post
    end
  end

  view.chosen = chosen or posts[1]
  view.list.selected = view.chosen
  view.list:Set(posts, view.fresh)
  view.fresh = false
  view.choice:Refresh()
  view.ways:Refresh()
  view.roles:Refresh()

  local names = {}

  for index, post in ipairs(posts) do
    names[#names + 1] = index <= 60 and not post.mine and post.who or nil
  end

  if view.chosen and not view.chosen.mine then
    table.insert(names, 1, view.chosen.who)
  end

  TP.AskReviews(names)

  local state, trouble = TP.Channel.State(), TP.Channel.Trouble()

  view.none:SetText(#posts > 0 and "" or view.show == "mine" and "You don't offer anything yet. Press Post yours." or trouble
    or state == "wait" and "Getting the list. Right after you log in this can take half a minute."
    or state == "asked" and "Asking everybody who has this panel what they offer. That takes a few seconds."
    or view.way == "want" and "Nobody is looking for anything like that right now." or "Nobody offers this right now. New posts show up here by themselves.")
  RefreshForm()

  local post = view.chosen

  UI.Show(view.foot, post and not form.open)
  UI.Look(view.offer, post and "quiet" or "main")

  if not post or form.open then
    return
  end

  view.icon:SetTexture("Interface\\Icons\\" .. TP.SERVICES[post.category][2])
  view.text:SetText((post.run and post.run.look and WTB or "") .. post.text)

  local good, bad = 0, 0

  if not post.mine then
    good, bad = TP.Reviews(post.who)
  end

  view.what:SetText(format("%s, %s.%s\n%s", TP.SERVICES[post.category][1], post.dp and format("for shop items worth %s DP%s", TP.Number(post.dp), post.each and " a slot" or "") or post.gold == 0 and "ask for the price" or
    TP.PostPrice(post), Long(post.run), post.mine and (not post.on and "Yours, but it isn't on the list right now." or not TP.IsPublic(post) and UI.ORANGE .. (TP.IsExact(post)
      and "Not on the list yet: the rules want it in the world chat with its exact price first.|r" or "Not on the list: it's about things from the shop, and the rules want an exact price. "
      .. "Click Change it.|r") or trouble and TP.Offered(post) and UI.ORANGE .. "Nobody else sees it yet. " .. trouble
      .. "|r" or format("Yours, %s.", TP.OfferedFrom(post)))
    or format("From %s, posted %s.%s\n%s%s Agree on when you pay. Nobody checks whether a player keeps their word.|r", post.who, TP.Ago(post.since),
      post.away and " " .. UI.ORANGE .. TP.AwayWords(post) .. "|r" or not TP.IsPublic(post) and " " .. UI.ORANGE .. "It's about things from the shop, but its price wasn't in the world chat yet.|r" or "",
      UI.GREY, good + bad > 0 and format("Reviews: %d good, %s.", good, bad > 0 and format("%s%d bad|r%s", UI.RED, bad, UI.GREY) or "none bad") or "No reviews yet.")))

  local look, join = post.run and post.run.look, TP.Joinable(post)
  local words, can = "", true

  if join then
    words, can = TP.JoinWords(post)
  end

  -- under your own ones the world chat is first, and the first two make room for it
  UI.Show(view.shout, post.mine and not look)
  UI.Halves(view.first, view.second, post.mine and not look and -36, 520, -8, -36, 146)
  UI.Look(view.first, post.mine and "quiet" or "main")
  TP.DressShout(view.shout, post.mine and not look and "service", post)
  UI.Look(view.third, post.mine and "danger" or "quiet")
  view.first:SetText(join and words or not post.mine and (TP.IsPublic(post) and TP.ReachWords(post) or "Ask for it in /world") or post.on and "Pause it" or "List it")
  UI.Enable(view.first, can)
  view.second:SetText(post.mine and "Change it" or join and "Whisper " .. post.who or "Hide this player")
  view.third:SetText(post.mine and "Delete it" or "Hide this player")
  UI.Show(view.third, post.mine or join)
end

TP.Page({
  name = "services", title = "Services",
  about = "Runs, Torment unlocks and crafting that players offer, for gold or for things from the shop. You can put up your own, too.",
  icon = "INV_Misc_GroupLooking", place = 10.5,
  build = Build,
  refresh = Refresh,
  parts = function()
    local kinds = view.choice.buttons

    return { kinds = { kinds[1], kinds[#kinds] }, list = view.box, foot = view.foot, first = view.first, offer = view.offer, looking = view.looking, form = form.box,
      forming = form.open and true or false }
  end,
})

TP.Lines.services = function()
  local count = #TP.Posts(nil, "")

  return count > 0 and TP.Plural(count, "offer") or "Runs, crafts"
end
