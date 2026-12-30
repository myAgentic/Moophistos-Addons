-- The page Player market: who wants what, who sells what, and your own posts

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, gsub = string.format, string.gsub

local view = { show = "all", words = "" }
local form = { want = true, ideas = {} }

local VEES = "Interface\\Icons\\Trade_Engraving"
local WTB, WTS = "|cff7fd6ffWTB|r", "|cffffc04aWTS|r"

-- in a list the book in front says that it's a tome
local function Short(name)
  return (gsub(name, "^Tome of Echo: ", ""))
end

local function Close()
  form.open = false

  for _, box in ipairs({ form.item, form.count, form.gold, form.note }) do
    box:ClearFocus()
  end
end

local function Pick(one)
  local gold, why = TP.PeerAdvice(one.key)

  form.key, form.name, form.quality = one.key, one.name, one.quality
  form.advice = TP.InShop(one.key) and "It's from Ebonhold's shop: the rules want an exact price in public, so your post goes into the world chat, too." or gold and format("About %s gold is fair, %s.", TP.Number(gold), why) or "I don't know what it usually costs. Without a number, people ask you."
  form.item:SetText(one.name)
  form.item:ClearFocus()

  if form.gold:GetText() == "" and gold and not form.want then
    form.gold:SetText(tostring(gold))
  end

  TP.Changed()
end

-- opens the form. want: true for "I want it", false for "I sell it". key: with this item in it already
local function Open(want, place, key)
  local post = place and TP.me.goods[place]

  form.open, form.place, form.key = true, place, nil
  form.want = post and post.want or not post and want or false
  form.item:SetText("")
  form.count:SetText(post and tostring(post.count) or "1")
  form.gold:SetText(post and post.gold > 0 and tostring(post.gold) or "")
  form.note:SetText(post and post.text or "")

  if post or key then
    local one = post or { key = key }
    local name, quality = TP.PeerName(one)

    Pick({ key = one.key, name = name, quality = quality })
  else
    form.item:SetFocus()
  end

  TP.Changed()
end

-- for buttons somewhere else: "Ask other players for it"
function TP.OpenPeer(want, key)
  TP.Go("peers")
  Open(want, nil, key)
end

function TP.ShowPeers(what)
  view.show, view.fresh = what or "all", true
  form.open = false
  TP.Changed()
end

local function Send()
  local place, why = TP.PutPeer(form.place, form.want, form.key, form.count:GetText(), form.gold:GetText(), form.note:GetText(), form.name)

  if not place then
    return TP.Tell(why, true)
  end

  Close()
  view.show, view.fresh = "mine", true

  if not TP.GoPublic("item", place) then
    return
  end

  TP.Tell(TP.Channel.Trouble() and "Saved, but nobody else sees it yet." or "Your post is on the list. When you log off it stays for three days, marked as offline.")
end

-- Opens the chat with a whisper that is ready to go out. When the player is offline it's a message for later, see Later.lua.
local function Whisper()
  local post = view.chosen
  local name = TP.PeerName(post)

  if post.vees then
    return TP.WhisperVees(post)
  elseif not TP.IsPublic(post) then
    return TP.Reach(post, format("Hi! %s is from Ebonhold's shop, and the rules want the exact price for that in /world first. Could you say it there? Then I can answer it.", name))
  end

  local link = select(2, GetItemInfo(TP.Link(post.key))) or "[" .. name .. "]"
  local price = post.gold > 0 and format(" for %s gold%s", TP.Number(post.gold), post.count > 1 and " each" or "") or ""

  TP.Reach(post, post.want and format("Hi! You're looking for %s? I have one%s. Where do we meet?", link, price ~= "" and ", yours" .. price or "") or
    format("Hi! Is %s still for sale%s?", link, price))
end

local function BuildForm(page)
  local box = UI.Box(page, 0, 0, TP.WIDE, 318, 0.92)

  form.box = box
  form.title = UI.Label(box, "GameFontNormalLarge", 16, -14, 400)
  form.kinds = UI.Choice(box, 440, -12, { { true, "I want it", 108 }, { false, "I sell it", 108 } }, function() return form.want end, function(want) form.want = want end)
  UI.Label(box, "GameFontNormalSmall", 16, -46, 300):SetText("Which item?")
  form.item = UI.Input(box, 22, -62, 296, 60, "Type its name, or click it with Shift", function(text)
    if text ~= form.name then
      form.key, form.name = nil, nil
    end
  end)
  form.square = UI.Square(box, 330, -56, 32)
  UI.Label(box, "GameFontNormalSmall", 380, -46, 80):SetText("How many?")
  form.count = UI.Count(box, 386, -62, 44, 4, function() end)
  UI.Label(box, "GameFontNormalSmall", 460, -46, 200):SetText("Gold for each")
  form.gold = UI.Count(box, 466, -62, 70, 6, function() end)
  form.fair = UI.Label(box, "GameFontHighlightSmall", 16, -90, 640)
  form.hint = UI.Label(box, "GameFontNormalSmall", 16, -112, 500)
  form.list = UI.List(box, 10, -128, 420, 8, 17, { { 26, 270 }, { 300, 110, "RIGHT" } }, function(row, one)
    row.icon:SetTexture(TP.Icon(one.key))
    row.text[1]:SetText(TP.Colored(Short(one.name), one.quality))
    row.text[2]:SetText(one.have and UI.GREEN .. format("you have %s|r", TP.Number(one.have)) or one.worth > 0 and one.worth < 1e11 and UI.GREY .. "about " .. TP.Coins(one.worth) .. "|r" or "")
  end, function(one) Pick(one) end)
  UI.Label(box, "GameFontNormalSmall", 446, -112, 220):SetText("A note, if you like")
  form.note = UI.Input(box, 452, -128, 206, TP.PEER_LETTERS, "For example: mats are fine, too", function() end)
  form.about = UI.Label(box, "GameFontHighlightSmall", 446, -160, 214)
  form.send = UI.Push(box, "", 14, -280, 180, Send)
  UI.Quiet(UI.Push(box, "Cancel", 200, -280, 110, Close))
  form.left = UI.Label(box, "GameFontHighlightSmall", 324, -285, 340)
end

local OPTIONS = { { "all", "All", 40 }, { "you", "For you", 66 }, { "want", "WTB: wanted", 88 }, { "sell", "WTS: for sale", 92 }, { "mine", "Mine", 46 } }

local function Build(page)
  local top = CreateFrame("Frame", nil, page)

  top:SetPoint("TOPLEFT")
  top:SetWidth(TP.WIDE)
  top:SetHeight(24)
  view.top = top
  view.input = UI.Input(top, 8, -2, 102, 30, "Search", function(text) view.words = text end)
  view.choice = UI.Choice(top, 117, -2, OPTIONS, function() return view.show end, function(show) view.show, view.fresh = show, true end)
  view.want = UI.Quiet(UI.Push(top, "I want", 480, -1, 54, function() Open(true) end))
  view.sell = UI.Quiet(UI.Push(top, "I sell", 537, -1, 48, function() Open(false) end))
  view.vees = UI.Push(top, "My V affixes", 588, -1, 88, function() TP.OpenVees() end)
  UI.Tip(view.want, "WTB: I want something", format("Asks everybody with this panel for it: a rare tome, for example. It stays for three days after you've logged off. You can have %d posts.", TP.PEER_PLACES))
  UI.Tip(view.vees, "WTS: all V affixes that I know", "Puts all of them up for sale at once: you put one onto the gear of somebody else, as often as you like, and he takes it out again and knows it, too. One more click says it in the world chat.")
  UI.Tip(view.sell, "WTS: I sell something", "Offers something to everybody with this panel, without the auction house and its fee.")

  local box = UI.Box(page, 0, -30, TP.WIDE, 224)

  view.box = box

  for _, one in ipairs({ { "What", 10, 200 }, { "How many", 296, 56, "RIGHT" }, { "Gold for each", 358, 90, "RIGHT" }, { "Player", 462, 90 }, { "Posted", 582, 80 } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  view.list = UI.List(box, 1, -23, TP.WIDE - 2, 11, 18, { { 24, 34 }, { 60, 232 }, { 295, 56, "RIGHT" }, { 357, 90, "RIGHT" }, { 461, 114 }, { 581, 76 } }, function(row, post)
    local name, quality = TP.PeerName(post)
    local fit = TP.PeerFits(post)

    row.icon:SetTexture(post.vees and VEES or TP.Icon(post.key))
    row.text[1]:SetText(post.want and WTB or WTS)
    row.text[2]:SetText(TP.Colored(Short(name), quality) .. (fit and (post.vees and UI.GREEN .. format("  %d for your build|r", fit) or post.want and UI.GREEN .. "  you have it|r" or UI.GREEN .. "  on " .. fit .. "|r") or ""))
    row.text[3]:SetText(TP.Number(post.count))
    row.text[4]:SetText(TP.PeerPrice(post))

    local bad = not post.mine and select(2, TP.Reviews(post.who)) or 0

    row.text[5]:SetText(post.mine and UI.GREEN .. "You|r" or (post.away and UI.GREY .. post.who .. "|r" or post.who) .. (bad > 0 and format("%s %d bad|r", UI.RED, bad) or ""))
    row.text[6]:SetText(post.away and UI.GREY .. "offline|r" or post.mine and not post.on and UI.GREY .. "Off|r" or not TP.IsPublic(post) and UI.ORANGE .. "not public|r" or TP.Ago(post.since))
  end, function(post, which)
    view.chosen = post

    if which == "RightButton" and not post.mine then
      Whisper()
    end
  end)
  view.none = UI.Label(box, "GameFontHighlightSmall", 80, -84, TP.WIDE - 160, "CENTER")

  local foot = UI.Box(page, 0, -260, TP.WIDE, 112)

  view.foot = foot
  view.square = UI.Square(foot, 10, -10, 40)
  view.text = UI.Label(foot, "GameFontNormal", 62, -9, 440)
  view.text:SetHeight(14)
  view.what = UI.Label(foot, "GameFontHighlightSmall", 62, -27, 440)
  view.first = UI.Push(foot, "", 520, -8, 146, function()
    local post = view.chosen

    if post.mine and post.vees then
      TP.SwitchVees(not post.on)
    elseif post.mine then
      TP.SwitchPeer(post.place, not post.on)

      if not post.on then
        TP.GoPublic("item", post.place)
      end
    else
      Whisper()
    end
  end)
  view.second = UI.Quiet(UI.Push(foot, "", 520, -36, 146, function()
    local post = view.chosen

    if post.vees and post.mine then
      TP.OpenVees()
    elseif post.vees then
      TP.ShowVees(post)
    elseif post.mine then
      Open(nil, post.place)
    else
      TP.BuyThis((TP.PeerName(post)))
    end
  end))
  view.third = UI.Quiet(UI.Push(foot, "", 520, -64, 146, function()
    if view.chosen.mine and view.chosen.vees then
      TP.DropVees()
    elseif view.chosen.mine then
      TP.DropPeer(view.chosen.place)
    else
      TP.HidePlayer(view.chosen.who)
      TP.Tell(format("You don't see posts from %s any more, until you log out.", view.chosen.who))
    end
  end))
  view.shout = UI.Push(foot, "Send to /world", 520, -8, 146, function() TP.Shout(view.chosen.vees and "vees" or "item", view.chosen) end)
  BuildForm(page)
  TP.BuildVees(page)

  -- an item that's clicked with Shift while the cursor is in the line for it
  if ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", function(link)
      local key = form.open and form.item:HasFocus() and type(link) == "string" and TP.Key(link)

      if key then
        local name, quality = TP.PeerName({ key = key })

        Pick({ key = key, name = name, quality = quality })
      end
    end)
  end
end

local function RefreshForm()
  local vees = TP.RefreshVees()

  UI.Show(form.box, form.open and not vees)
  UI.Show(view.top, not form.open and not vees)
  UI.Show(view.box, not form.open and not vees)

  if not form.open then
    return
  end

  local used, text = TP.PeerCount(), form.item:GetText()

  form.title:SetText(form.place and "Change your post" or form.want and "What do you want?" or "What do you sell?")
  form.kinds:Refresh()
  form.square.link = form.key and TP.Link(form.key) or nil
  form.square.icon:SetTexture(form.key and TP.Icon(form.key) or nil)
  form.fair:SetText(form.key and form.advice or "")
  form.hint:SetText(form.key and "Something else?" or text ~= "" and "Click the right one" or form.want and "From your wishlist" or "The best things in your bags")
  form.list:Set(TP.PeerIdeas(form.want, form.key and "" or text))
  form.about:SetText(form.want and "Everybody with this panel sees that you want it, and whoever has one gets told.\n\nYou meet and trade, or it comes by mail with cash on delivery. No fee for anybody."
    or "Everybody with this panel sees it, and whoever has it on the wishlist gets told.\n\nYou meet and trade, or you send it by mail with cash on delivery. You keep the auction house's 15%.")
  form.send:SetText(form.place and "Change it" or form.want and "Post the request" or "Post the offer")
  UI.Enable(form.send, form.key and (form.place or used < TP.PEER_PLACES or TP.MyPeer(form.key, form.want)))
  form.left:SetText(not form.place and used >= TP.PEER_PLACES and UI.ORANGE .. format("You have %d posts already, that's the most.|r", TP.PEER_PLACES) or
    format("When you log off it stays for three days, marked as offline. %d of %d posts used.", used, TP.PEER_PLACES))
end

-- what the auction house would say to this price
local function Compare(post)
  local fair = TP.Fair(post.key)
  local sale = TP.Price(post.key)

  if not fair then
    return "At the auction house I've never seen one."
  end

  return format("At the auction house it usually costs %s%s.", TP.Coins(fair), sale and sale.low and sale.count and sale.count > 0 and format(", the lowest was %s", TP.Coins(sale.low)) or "")
end

-- the first of the affixes that somebody offers, as many as fit into a line
local function Names(post)
  local list, names = post.mine and TP.MyVees() or TP.VeesOf(post), ""

  for index, affix in ipairs(list or {}) do
    local text = names .. (index > 1 and ", " or "") .. gsub(affix.name, " V$", "")

    if #text > 62 then
      return names .. format(" and %d more", #list - index + 1)
    end

    names = text
  end

  return names
end

local function Refresh()
  TP.Channel.Want()

  local posts, chosen = TP.Peers(view.show ~= "all" and view.show or nil, view.words), nil

  for _, post in ipairs(posts) do
    if view.chosen and post.who == view.chosen.who and post.place == view.chosen.place then
      chosen = post
    end

    if not post.tip then
      post.tip = not post.mine and (post.away and "Right-click: leave a message" or "Right-click: whisper") or nil
    end
  end

  view.chosen = chosen or posts[1]
  view.list.selected = view.chosen
  view.list:Set(posts, view.fresh)
  view.fresh = false
  view.choice:Refresh()

  local state, trouble = TP.Channel.State(), TP.Channel.Trouble()

  view.none:SetText(#posts > 0 and "" or view.words ~= "" and "Nobody has posted anything like that." or view.show == "mine" and "You have no posts yet. Press I want, I sell, or My V affixes." or view.show
    == "you" and "Nothing for you right now. Requests for things that you have show up here, and offers from your wishlist." or trouble or state == "wait"
    and "Getting the list. Right after you log in this can take half a minute." or state == "asked" and "Asking everybody who has this panel. That takes a few seconds."
    or "Nobody has posted anything yet. Be the first one!")
  RefreshForm()

  local post = view.chosen

  UI.Show(view.foot, post and not form.open and not TP.VeesOpen())

  if not post or form.open or TP.VeesOpen() then
    return
  end

  local name, quality = TP.PeerName(post)
  local fit, good, bad = TP.PeerFits(post), 0, 0

  if not post.mine then
    good, bad = TP.Reviews(post.who)
  end

  view.square.link = not post.vees and TP.Link(post.key) or nil
  view.square.icon:SetTexture(post.vees and VEES or TP.Icon(post.key))
  view.text:SetText((post.want and WTB or WTS) .. "  " .. TP.Colored(name, quality) .. (not post.vees and post.count > 1 and "  x" .. TP.Number(post.count) or ""))
  view.what:SetText(format("%s%s%s\n%s\n%s", post.mine and (post.on and (not TP.IsPublic(post) and UI.ORANGE .. (TP.IsExact(post)
    and "Not on the list yet: the rules want it in the world chat with its exact price first.|r" or "Not on the list: it's from the shop, and the rules want an exact price. Click Change it.|r")
    or trouble and UI.ORANGE .. "Yours. Nobody else sees it yet. " .. trouble .. "|r" or "Yours, on the list.")
    or "Yours, but it isn't on the list right now.") or format("%s %s, %s.", post.who, post.want and "wants it" or post.vees and "puts them onto your gear" or "sells it", post.gold == 0 and "ask for the price" or TP.PeerPrice(post, true)) .. (post.away and " " .. UI.ORANGE .. TP.AwayWords(post) .. "|r" or not TP.IsPublic(post)
    and " " .. UI.ORANGE .. "Its price wasn't in the world chat yet.|r" or ""),
    post.text ~= "" and format(" \"%s\"", post.text) or "", fit and UI.GREEN .. (post.vees and (fit == 1 and " One is for your build." or format(" %d are for your build.", fit)) or post.want and (TP.PeerOwner(post) and format(" %s has it.", TP.PeerOwner(post)) or format(" You have %s.", TP.Number(fit))) or " It's on " .. fit .. ".") .. "|r" or "", post.vees and Names(post) or Compare(post), post.mine and ""
    or UI.GREY .. (good + bad > 0 and format("Reviews: %d good, %s. ", good, bad > 0 and format("%s%d bad|r%s", UI.RED, bad, UI.GREY) or "none bad") or "No reviews yet. ")
    .. "Trade face to face, or by mail with cash on delivery.|r"))
  UI.Show(view.shout, post.mine)
  UI.Halves(view.first, view.second, post.mine and -36, 520, -8, -36, 146)
  TP.DressShout(view.shout, post.mine and (post.vees and "vees" or "item"), post)
  UI.Look(view.first, post.mine and "quiet" or "main")
  UI.Look(view.third, post.mine and "danger" or "quiet")
  view.first:SetText(not post.mine and (TP.IsPublic(post) and TP.ReachWords(post) or "Ask for it in /world") or post.on and "Pause it" or "List it")
  view.second:SetText(post.mine and "Change it" or post.vees and "Show all of them" or "At the auction house")
  UI.Enable(view.second, post.mine or post.vees or TP.AtAuction())
  view.third:SetText(post.mine and "Delete it" or "Hide this player")
end

TP.Page({
  name = "peers", title = "Player market", line = "WTB and WTS",
  about = "Rare tomes and other things that players want from each other or sell to each other, without the auction house.",
  icon = "INV_Misc_GroupLooking", place = 10.4,
  build = Build,
  refresh = Refresh,
  hide = function()
    if form.open then
      Close()
    end

    if TP.VeesOpen() then
      TP.CloseVees()
    end
  end,
  parts = function()
    local kinds = view.choice.buttons

    return TP.VeesParts({ kinds = { kinds[1], kinds[#kinds] }, list = view.box, foot = view.foot, first = view.first, want = view.want, sell = view.sell, vees = view.vees, form = form.box, item = form.item,
      send = form.send, forming = form.open and true or false })
  end,
  news = function()
    local count = #TP.Peers("you", "")

    return count > 0 and UI.GREEN .. count .. "|r" or ""
  end,
})

TP.Lines.peers = function()
  local yours, all = #TP.Peers("you", ""), #TP.Peers(nil, "")

  return yours > 0 and UI.GREEN .. format("%d for you|r", yours) or all > 0 and TP.Plural(all, "post") or "WTB and WTS"
end
