-- The page Services: what other players offer for gold or for things from the shop, by category, and your own posts

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local view = { show = "all", words = "" }
local form = { category = 1, each = false }

local function OpenForm(place)
  local post = place and TP.MyPosts()[place]

  form.open, form.place = true, place
  form.only = nil

  -- a new one is like the last one
  if post and post.only or not post and not TP.opt.all then
    form.only = post and post.only or TP.name
  end

  form.category, form.each = post and post.category or type(view.show) == "number" and view.show or 1, post and post.each or false
  form.items = post ~= nil and post.dp ~= nil
  form.text:SetText(post and post.text or "")
  form.gold:SetText(post and tostring(post.dp or post.gold) or "")
  form.text:SetFocus()
end

local function CloseForm()
  form.open = false
  form.text:ClearFocus()
  form.gold:ClearFocus()
end

local function Send()
  local price = form.gold:GetText()

  -- without a number it would be a question about gold
  if form.items and (tonumber(price) or 0) < 1 then
    return TP.Tell("How many DP do the things cost that you want for it? The rules want an exact number.", true)
  end

  local ok, place = TP.PutPost(form.place, form.category, form.items and "" or price, form.each, form.text:GetText(), form.only, form.items and price or nil)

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

  TP.Reach(post, format("Hi! Is this still open: %s%s?", post.text, post.dp and format(" for shop items worth %s DP%s", TP.Number(post.dp), post.each and " a slot" or "") or
    post.gold > 0 and format(" for %s gold%s", TP.Number(post.gold), post.each and " a slot" or "") or ""))
end

local function BuildForm(page)
  local box = UI.Box(page, 0, 0, TP.WIDE, 262, 0.92)
  local kinds = {}

  form.box = box

  for index, one in ipairs(TP.SERVICES) do
    kinds[index] = { index, one[1], 78 }
  end

  form.title = UI.Label(box, "GameFontNormalLarge", 16, -14, 640)
  UI.Label(box, "GameFontNormalSmall", 16, -46, 300):SetText("What kind of service is it?")
  form.kinds = UI.Choice(box, 15, -62, kinds, function() return form.category end, function(category) form.category = category end)
  UI.Label(box, "GameFontNormalSmall", 16, -98, 300):SetText("What do you offer?")
  form.text = UI.Input(box, 22, -114, 480, TP.POST_LETTERS, "For example: Torment 10 unlock, or T30 Naxxramas run", function() end)
  UI.Label(box, "GameFontNormalSmall", 16, -150, 300):SetText("What does it cost?")
  form.gold = UI.Count(box, 22, -166, 70, 6, function() end)
  form.kind = UI.Choice(box, 104, -166, { { false, "gold", 46 }, { true, "DP in shop items", 108 } }, function() return form.items end, function(items) form.items = items end)
  form.per = UI.Choice(box, 272, -166, { { false, "in all", 48 }, { true, "a slot", 48 } }, function() return form.each end,
    function(each) form.each = each end)
  form.hint = UI.Label(box, "GameFontHighlightSmall", 382, -164, 284)
  form.hint:SetHeight(26)
  form.everybody = UI.Everybody(box, 14, -190, 400, form)
  form.send = UI.Push(box, "Put it on the list", 14, -218, 180, Send)
  UI.Quiet(UI.Push(box, "Cancel", 200, -218, 110, CloseForm))
  form.note = UI.Label(box, "GameFontHighlightSmall", 324, -223, 340)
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
  top:SetHeight(24)
  view.top = top
  view.input = UI.Input(top, 8, -2, 118, 30, "Search", function(text) view.words = text end)
  view.choice = UI.Choice(top, 134, -2, options, function() return view.show end, function(show) view.show, view.fresh = show, true end)
  view.offer = UI.Push(top, "Post yours", 586, -1, 90, function() OpenForm(nil) end)
  UI.Tip(view.offer, "Post yours", format("Offer something for gold: a run, a Torment unlock, a craft. Everybody with this panel sees it, and for "
    .. "three days after you've logged off, too. You can have %d posts, for all of your characters together or for one of them.", TP.POST_PLACES))

  local box = UI.Box(page, 0, -30, TP.WIDE, 224)

  view.box = box

  for _, one in ipairs({ { "Service", 10, 200 }, { "Price", 354, 116, "RIGHT" }, { "Player", 486, 90 }, { "Posted", 582, 80 } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  view.list = UI.List(box, 1, -23, TP.WIDE - 2, 11, 18, { { 24, 326 }, { 353, 116, "RIGHT" }, { 485, 92 }, { 581, 76 } }, function(row, post)
    row.icon:SetTexture("Interface\\Icons\\" .. TP.SERVICES[post.category][2])
    row.text[1]:SetText(post.text)
    row.text[2]:SetText(TP.PostPrice(post))
    row.text[3]:SetText(post.mine and UI.GREEN .. "You|r" or post.away and UI.GREY .. post.who .. "|r" or post.who)
    row.text[4]:SetText(post.away and UI.GREY .. "offline|r" or post.mine and not post.on and UI.GREY .. "Off|r" or not TP.IsPublic(post) and UI.ORANGE .. "not public|r" or post.mine and not TP.Offered(post) and UI.GREY .. post.only .. "|r" or TP.Ago(post.since))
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
    else
      Whisper()
    end
  end)
  view.second = UI.Push(foot, "", 520, -36, 146, function()
    if view.chosen.mine then
      OpenForm(view.chosen.place)
    else
      TP.HidePlayer(view.chosen.who)
      TP.Tell(format("You don't see posts from %s any more, until you log out.", view.chosen.who))
    end
  end)
  view.third = UI.Danger(UI.Push(foot, "Delete it", 520, -64, 146, function() TP.DropPost(view.chosen.place) end))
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

  form.title:SetText(form.place and "Change your post" or "Offer a service")
  form.kinds:Refresh()
  form.kind:Refresh()
  form.per:Refresh()
  form.hint:SetText(form.items and "Things from the shop worth exactly that much. It goes into /world, too, as the rules want." or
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

  local posts, chosen = TP.Posts(view.show ~= "all" and view.show or nil, view.words), nil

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

  local state, trouble = TP.Channel.State(), TP.Channel.Trouble()

  view.none:SetText(#posts > 0 and "" or view.show == "mine" and "You don't offer anything yet. Press Post yours." or trouble
    or state == "wait" and "Getting the list. Right after you log in this can take half a minute."
    or state == "asked" and "Asking everybody who has this panel what they offer. That takes a few seconds."
    or "Nobody offers this right now. New posts show up here by themselves.")
  RefreshForm()

  local post = view.chosen

  UI.Show(view.foot, post and not form.open)
  UI.Look(view.offer, post and "quiet" or "main")

  if not post or form.open then
    return
  end

  view.icon:SetTexture("Interface\\Icons\\" .. TP.SERVICES[post.category][2])
  view.text:SetText(post.text)
  view.what:SetText(format("%s, %s.\n%s", TP.SERVICES[post.category][1], post.dp and format("for shop items worth %s DP%s", TP.Number(post.dp), post.each and " a slot" or "") or post.gold == 0 and "ask for the price" or
    TP.PostPrice(post), post.mine and (not post.on and "Yours, but it isn't on the list right now." or not TP.IsPublic(post) and UI.ORANGE .. (TP.IsExact(post)
      and "Not on the list yet: the rules want it in the world chat with its exact price first.|r" or "Not on the list: it's about things from the shop, and the rules want an exact price. "
      .. "Click Change it.|r") or trouble and TP.Offered(post) and UI.ORANGE .. "Nobody else sees it yet. " .. trouble
      .. "|r" or format("Yours, %s.", TP.OfferedFrom(post)))
    or format("From %s, posted %s.%s\n%sAgree on when you pay. Nobody checks whether a player keeps their word.|r", post.who, TP.Ago(post.since),
      post.away and " " .. UI.ORANGE .. TP.AwayWords(post) .. "|r" or not TP.IsPublic(post) and " " .. UI.ORANGE .. "It's about things from the shop, but its price wasn't in the world chat yet.|r" or "",
      UI.GREY)))
  -- under your own ones the world chat is first, and the first two make room for it
  UI.Show(view.shout, post.mine)
  UI.Halves(view.first, view.second, post.mine and -36, 520, -8, -36, 146)
  UI.Look(view.first, post.mine and "quiet" or "main")
  TP.DressShout(view.shout, post.mine and "service", post)
  view.first:SetText(not post.mine and (TP.IsPublic(post) and TP.ReachWords(post) or "Ask for it in /world") or post.on and "Pause it" or "List it")
  view.second:SetText(post.mine and "Change it" or "Hide this player")
  UI.Show(view.third, post.mine)
end

TP.Page({
  name = "services", title = "Services",
  about = "Runs, Torment unlocks and crafting that players offer, for gold or for things from the shop. You can put up your own, too.",
  icon = "INV_Misc_GroupLooking", place = 10.5,
  build = Build,
  refresh = Refresh,
  parts = function()
    local kinds = view.choice.buttons

    return { kinds = { kinds[1], kinds[#kinds] }, list = view.box, foot = view.foot, first = view.first, offer = view.offer, form = form.box,
      forming = form.open and true or false }
  end,
})

TP.Lines.services = function()
  local count = #TP.Posts(nil, "")

  return count > 0 and TP.Plural(count, "offer") or "Runs, crafts"
end
