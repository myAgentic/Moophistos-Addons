-- On the page Player market: the box for V affixes. With yours in it you offer all of them with one click, and with somebody else's you see which ones he knows. See Vees.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, gsub = string.format, string.gsub

local CHECK = "|TInterface\\AddOns\\MoophistosTradesmanPanel\\Check:14|t"
local box = { say = true }              -- open, post = the offer of somebody else, chosen = the affix that's picked in there

-- Opens the chat with a whisper that's ready to go out: the affix that somebody has picked, or what your build wants
function TP.WhisperVees(post, family)
  local names, list = {}, TP.VeesOf(post)

  for _, affix in ipairs(list) do
    if family and affix.family == family or not family and TP.BuildWants(affix.key) == "new" and TP.AffixSuits(affix, TP.me.class) then
      names[#names + 1] = affix.name
    end
  end

  local more = #names - 3

  for index = #names, 4, -1 do
    names[index] = nil
  end

  local what = table.concat(names, ", ") .. (more > 0 and format(" and %d more", more) or "")
  local price = post.gold > 0 and format(" for %s gold%s", TP.Number(post.gold), (#names > 1) and " each" or "") or ""

  TP.Reach(post, #names == 0 and "Hi! You put V affixes onto gear? I'd like this one: " or format("Hi! You put V affixes onto gear? I'd like %s%s. I bring the gear and what the anvil takes. %s", what, price,
    price == "" and "What do you want for it?" or "Where do we meet?"))
end

local function Close()
  box.open, box.post, box.chosen = false, nil, nil
  box.gold:ClearFocus()
  box.note:ClearFocus()
  TP.Changed()
end

function TP.VeesOpen()
  return box.open and true or false
end

TP.CloseVees = Close

-- your own ones, for sale
function TP.OpenVees()
  TP.Go("peers")

  local mine = TP.me.vees

  box.open, box.post, box.fresh = true, nil, true
  box.gold:SetText(mine and mine.gold > 0 and tostring(mine.gold) or "")
  box.note:SetText(mine and mine.text or "")
  TP.Changed()
end

-- those of somebody else
function TP.ShowVees(post)
  box.open, box.post, box.chosen, box.fresh = true, post, nil, true
  TP.Changed()
end

-- what the line would be with what's typed in right now
local function Draft()
  return TP.VeesPost(box.gold:GetText(), TP.CleanPeer(box.note:GetText()))
end

local function Offer()
  local ok, why = TP.PutVees(box.gold:GetText(), box.note:GetText())

  if not ok then
    return TP.Tell(why, true)
  end

  local post = TP.VeesPost()

  Close()
  TP.ShowPeers("mine")

  -- the same click says it in the world chat, too, as long as there's a tick for it
  if box.say and TP.ShoutWait("vees", post) <= 0 and TP.CanShout("vees", post) then
    TP.Shout("vees", post)
  else
    TP.Tell(TP.Channel.Trouble() and "Saved, but nobody else sees it yet." or "Your V affixes are on the list. When you log off they stay for three days, marked as offline.")
  end
end

local function Pick(affix)
  if box.post then
    box.chosen = affix
  else
    TP.SkipVee(affix, not (TP.me.vees and TP.me.vees.skip[affix.family]))
  end
end

function TP.BuildVees(page)
  local frame = UI.Box(page, 0, 0, TP.WIDE, 372, 0.92)

  box.frame = frame
  box.title = UI.Label(frame, "GameFontNormalLarge", 16, -14, 640)
  box.about = UI.Label(frame, "GameFontHighlightSmall", 16, -38, 640)
  box.head = UI.Label(frame, "GameFontNormalSmall", 16, -82, 280)
  box.auction = UI.Label(frame, "GameFontNormalSmall", 296, -82, 100, "RIGHT")
  box.auction:SetText("Auction house")
  box.list = UI.List(frame, 10, -98, 404, 15, 17, { { 26, 18 }, { 46, 168 }, { 216, 88 }, { 306, 80, "RIGHT" } }, function(row, affix)
    local skip = not box.post and TP.me.vees and TP.me.vees.skip[affix.family]
    local price = TP.Price(affix.key)

    row.icon:SetTexture((affix.icon or "") ~= "" and affix.icon or "Interface\\Icons\\Trade_Engraving")
    row.text[1]:SetText(box.post and "" or skip and "" or CHECK)
    row.text[2]:SetText(skip and UI.GREY .. affix.name .. "|r" or box.post and TP.AffixName(affix) or affix.name)
    row.text[3]:SetText(UI.GREY .. (TP.AffixClass(affix) or "everybody") .. "|r")
    row.text[4]:SetText(price and price.low and UI.GREY .. TP.Coins(price.low) .. "|r" or "")
    affix.tip = TP.AffixWords(affix)
  end, function(affix) Pick(affix) end)

  -- the right side, for yours
  local mine = CreateFrame("Frame", nil, frame)

  mine:SetPoint("TOPLEFT")
  mine:SetWidth(TP.WIDE)
  mine:SetHeight(372)
  box.mine = mine
  UI.Label(mine, "GameFontNormalSmall", 432, -82, 220):SetText("Gold for each")
  box.gold = UI.Count(mine, 438, -98, 70, 6, function() end)
  box.free = UI.Label(mine, "GameFontHighlightSmall", 524, -101, 140)
  box.free:SetText(UI.GREY .. "Empty: they ask you|r")
  UI.Label(mine, "GameFontNormalSmall", 432, -128, 220):SetText("A note, if you like")
  box.note = UI.Input(mine, 438, -144, 220, TP.PEER_LETTERS, "For example: evenings, in Dalaran", function() end)
  box.world = UI.Tick(mine, 428, -168, 210, "Say it in /world, too", function(on) box.say = on end)
  box.line = UI.Label(mine, "GameFontHighlightSmall", 432, -196, 232)
  box.send = UI.Push(mine, "", 430, -302, 236, Offer)
  box.cancel = UI.Quiet(UI.Push(mine, "Cancel", 430, -332, 110, Close))

  -- and for somebody else's
  local theirs = CreateFrame("Frame", nil, frame)

  theirs:SetPoint("TOPLEFT")
  theirs:SetWidth(TP.WIDE)
  theirs:SetHeight(372)
  box.theirs = theirs
  box.name = UI.Label(theirs, "GameFontNormal", 432, -98, 232)
  box.what = UI.Label(theirs, "GameFontHighlightSmall", 432, -118, 232)
  box.ask = UI.Push(theirs, "", 430, -302, 236, function() TP.WhisperVees(box.post, box.chosen and box.chosen.family) end)
  UI.Quiet(UI.Push(theirs, "Back", 430, -332, 110, Close))
end

-- what the walkthrough can point at, see Tours.lua
function TP.VeesParts(parts)
  local mine = box.open and not box.post

  parts.veeing, parts.veegold, parts.veesend = mine and true or false, mine and box.gold or nil, mine and box.send or nil

  return parts
end

-- Is one of them at the auction house right now? Then the last column has something in it.
local function Prices(list)
  for _, affix in ipairs(list or {}) do
    local price = TP.Price(affix.key)

    if price and price.low then
      return true
    end
  end

  return false
end

-- draws the box. Returns true as long as it's open: then nothing else of the page is there.
function TP.RefreshVees()
  UI.Show(box.frame, box.open)

  if not box.open then
    return false
  end

  UI.Show(box.mine, not box.post)
  UI.Show(box.theirs, box.post)

  if box.post then
    local post = box.post
    local list, wanted = TP.VeesOf(post)
    local anvil = TP.VeesAnvil(list)

    box.chosen = box.chosen or wanted > 0 and list[1] or nil
    box.title:SetText(format("%s: %s", post.who, TP.Plural(post.count, "V affix", "V affixes")))
    box.about:SetText(format("%s%s, plus %s for the anvil. You bring gear that isn't bound to you, a cheap piece is enough as long as the anvil takes it, and get it back with the affix on it. At your anvil you take the affix out again, and then you know it, too.",
      post.gold > 0 and format("%s gold for each", TP.Number(post.gold)) or "Ask for the price", post.text ~= "" and format(" (\"%s\")", post.text) or "", anvil and TP.Coins(anvil) or "what it takes"))
    box.head:SetText(wanted > 0 and UI.GREEN .. (wanted == 1 and "One of them is for your build, it comes first" or format("%d of them are for your build, they come first", wanted)) .. "|r" or "Pick the one that you want")
    box.list.selected = box.chosen
    box.list:Set(list, box.fresh)
    UI.Show(box.auction, Prices(list))
    box.name:SetText(box.chosen and TP.AffixName(box.chosen) or "")
    box.what:SetText(box.chosen and TP.AffixWords(box.chosen) or "")
    box.ask:SetText(post.away and TP.ReachWords(post) or format("Whisper %s", post.who))
  else
    local list, count = TP.MyVees(true)
    local all = list and #list or 0
    local line = list and count > 0 and TP.VeesLine(Draft(), 240)
    local wait = TP.me.vees and TP.me.vees.posted and TP.ShoutWait("vees", TP.VeesPost()) or 0

    box.title:SetText("Sell your V affixes")
    box.about:SetText(not list and "The game hasn't said yet which affixes you know. That takes a moment after you log in." or all == 0 and "This character doesn't know an affix at rank V yet. The anvil takes one out of a piece of gear, and then you know it."
      or format("You know %s. The anvil puts one onto gear that isn't bound to anybody yet, as often as you like. The buyer brings the gear and pays you, takes it out again, and then he knows it, too. Everybody with this panel sees your offer.",
      TP.Plural(all, "affix at rank V", "affixes at rank V")))
    box.head:SetText(all > 0 and (count == all and "All of them are for sale. A click takes one out." or format("%d of %d are for sale. A click puts one in or takes it out.", count, all)) or "")
    box.list.selected = nil
    box.list:Set(list or {}, box.fresh)
    UI.Show(box.auction, Prices(list))
    box.world:SetChecked(box.say)
    box.line:SetText(line and (box.say and (wait > 0 and UI.ORANGE .. format("The same offer was just in there. In %d seconds it can go out again, with the button on your post.|r", math.ceil(wait)) or UI.GREY .. line .. "|r")
      or UI.GREY .. "Only on the list, not in the world chat.|r") or "")
    box.send:SetText(TP.me.vees and TP.me.vees.posted and TP.me.vees.on and "Change it" or count == 1 and "Put it up for sale" or format("Put all %d up for sale", count or 0))
    UI.Enable(box.send, (count or 0) > 0)
  end

  box.fresh = false

  return true
end
