-- "Ask for affixes": a question in the world chat or to your guild for the affixes that your build wants and you haven't learned. Somebody who knows one can engrave it on a piece of gear that isn't bound
-- to anybody yet. You take it out again at the anvil, and then you know it, too. So the question says that you bring the piece and the gold for the engraving, and what you pay on top, or that you'd like
-- to hear a price. One click, one line, and one sees it before. The same chat only gets the next one after a while, because Ebonhold doesn't allow spam. In the world chat everybody has to write in English.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, max = math.ceil, math.max
local concat = table.concat
local format, gsub, lower, match, sub, upper = string.format, string.gsub, string.lower, string.match, string.sub, string.upper

local WIDE, HIGH = 430, 436
local ROWS, LINE = 8, 20
local TOP = 5                           -- the highest rank of an affix, the only one that's worth asking for
local BYTES = 240                       -- so long can a line in the chat be. The game takes 255, but Ebonhold's world chat only let 244 through.
local PAUSE = { world = 180, guild = 60 }
local END = " (via Bull Necessities by Moophisto)"

-- The line, by what somebody offers. In the world chat it's this one, and the guild gets it in the language that's picked. The names come first: which class it's for, the affixes, the gold for the
-- engraving and what's paid on top.
local LINES = {
  [true] = "WTB V affixes for my %s build: %s. I bring the BoE, pay the %sg for engraving it and %sg on top for each one. Whisper me!",
  [false] = "WTB V affixes for my %s build: %s. I bring the BoE and pay the %sg for engraving it, or tell me your price. Whisper me!",
}

local window
local off = {}                          -- family -> true: no tick
local extra                             -- one that somebody has picked, and the build doesn't want it
local gold = ""
local chat = "world"
local sent = {}                         -- "world" or "guild" -> when the last one went out
local told                              -- what the line below the buttons says

-- the number of the world chat, the English one when there are several
local function World()
  local list, number = { GetChannelList() }, nil

  for index = 1, #list - 1 do
    local name = type(list[index]) == "number" and type(list[index + 1]) == "string" and lower(list[index + 1])

    if name and (name == "world" or name == "world-en" or name == "worlden") then
      return list[index]
    elseif name and match(name, "^world%-?%a%a?$") then
      number = number or list[index]
    end
  end

  return number
end

BN.WorldChat = World

-- "DEATHKNIGHT" is "Death Knight"
local function ClassName()
  return BN.class == "DEATHKNIGHT" and "Death Knight" or upper(sub(BN.class or "", 1, 1)) .. lower(sub(BN.class or "", 2))
end

-- What your build wants and you can't get at the anvil yet: { family, ... }. What you wear at rank V, or have in your bags, only has to be taken out.
function BN.MissingAffixes(build)
  local list, worn, bags = {}, BN.WornAffixes(), {}

  build = build or BN.Build()

  if not build or build.class ~= BN.class then
    return list
  end

  for _, piece in ipairs(BN.Belt.Salvage()) do
    bags[piece.family or 0] = piece.best or bags[piece.family or 0]
  end

  for _, family in ipairs(build.affixes) do
    if BN.Affix(family) and (BN.LearnedAffix(family) or 0) < TOP and (worn[family] and worn[family].rank or 0) < TOP and not bags[family] then
      list[#list + 1] = family
    end
  end

  return list
end

-- the gold for engraving one at rank V, from Ebonhold's own list
local function Engraving(families)
  local most = 0

  for _, family in ipairs(families) do
    most = max(most, tonumber(BN.Affix(family).ranks[TOP].applyCost) or 0)
  end

  return most > 0 and most / 10000 or 200
end

-- the names in one text. When there isn't room for all of them it says how many more there are.
local function Names(names, count)
  return concat(names, ", ", 1, count) .. (count < #names and format(", +%d", #names - count) or "")
end

-- The line for these affixes, and how many of them it names. offer: gold for each one, or nil. guild: in your own language
function BN.AffixLine(families, offer, guild)
  local names, form = {}, LINES[offer ~= nil]
  local costs = format("%d", Engraving(families))

  for index, family in ipairs(families) do
    names[index] = BN.Affix(family).name
  end

  local function Say(count)
    local list = Names(names, count)

    if offer then
      return guild and BN.Speak(form, BN.Tongue(ClassName()), list, costs, BN.Number(offer)) or format(form, ClassName(), list, costs, (gsub(BN.Number(offer), "%.", ",")))
    end

    return guild and BN.Speak(form, BN.Tongue(ClassName()), list, costs) or format(form, ClassName(), list, costs)
  end

  local count = #names

  while count > 1 and #Say(count) > BYTES do
    count = count - 1
  end

  local line = Say(count)

  return #line + #END <= BYTES and not guild and line .. END or line, count
end

-- the ones with a tick
local function Chosen()
  local list = {}

  for _, one in ipairs(window.items or {}) do
    if not off[one.family] then
      list[#list + 1] = one.family
    end
  end

  return list
end

local function Offer()
  local number = tonumber((gsub(gold, "%D", "")))

  return number and number > 0 and number or nil
end

local function Wait()
  return max(0, (sent[chat] or -999) + PAUSE[chat] - GetTime())
end

-- why it can't go out right now, or nil
local function Why(list)
  if #list == 0 then
    return "Nothing has a tick."
  elseif chat == "guild" and not IsInGuild() then
    return "You aren't in a guild."
  elseif chat == "world" and not World() then
    return "You aren't in the world chat. Type /join World, and try again."
  end
end

local function Send()
  local list = Chosen()

  if Why(list) or Wait() > 0 then
    return
  end

  local line = BN.AffixLine(list, Offer(), chat == "guild")

  if chat == "guild" then
    SendChatMessage(line, "GUILD")
  else
    SendChatMessage(line, "CHANNEL", nil, World())
  end

  sent[chat] = GetTime()
  told = chat == "guild" and "Your guild has it. Who can help writes back." or "The world chat has it. Who can help whispers you."
end

local function Color()
  local info = ChatTypeInfo and ChatTypeInfo[chat == "guild" and "GUILD" or "CHANNEL" .. (World() or 1)]

  return info and info.r or 1, info and info.g or 0.8, info and info.b or 0.8
end

-- what it costs at the auction house, as far as the panel has seen that
local function Price(family)
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.AffixPrice) == "function" and panel.AffixPrice(family) or nil
end

local function Items()
  local list, there, build = {}, {}, BN.Build()
  local goes = {}

  for slot, family in pairs(build and build.class == BN.class and BN.Gear.Plan(build) or {}) do
    goes[family] = slot
  end

  local function Put(family)
    local affix = BN.Affix(family)

    if affix and not there[family] then
      local price, sellers = Price(family), BN.AffixSellers(family)

      there[family] = true
      list[#list + 1] = { family = family, affix = affix, place = goes[family] and BN.Gear.PlaceName(goes[family]) or nil, price = price, sellers = sellers, tipTitle = affix.name,
        tip = affix.what .. (price and sellers[1] and "\n\n" .. BN.Speak("At the auction house from %s.", BN.Money(price)) or "") }
    end
  end

  if extra then
    Put(extra)
  end

  for _, family in ipairs(BN.MissingAffixes()) do
    Put(family)
  end

  return list
end

local function Refresh()
  if not window or not window:IsShown() then
    return
  end

  window.items = Items()
  window.list:Set(window.items, not BN.Build() and "Follow a build in By the Tomes, and I know what you need." or "Your build has everything it wants, or you know it already.")

  local list = Chosen()
  local why, wait = Why(list), Wait()
  local line, count = "", 0

  if #list > 0 then
    line, count = BN.AffixLine(list, Offer(), chat == "guild")
  end

  window.chat:Refresh()
  BN.Verbatim(window.line, line)
  window.line:SetTextColor(Color())
  window.more:SetText(count < #list and BN.Speak("%d of %d names fit into one line.", count, #list) or BN.Tongue("That's what goes out."))
  window.send:Words(wait > 0 and BN.Speak("Again in %s", BN.Clock(ceil(wait))) or chat == "guild" and "Ask my guild" or "Ask in /world")
  window.send:Usable(not why and wait <= 0)
  window.note:SetText(why and UI.EMBER .. BN.Tongue(why) .. "|r" or told and wait > 0 and UI.GREEN .. BN.Tongue(told) .. "|r" or "")
end

-- what a player takes for it
local function Asks(one)
  return one.gold > 0 and BN.Money(one.gold * 10000) or BN.Tongue("ask")
end

-- the tooltip of the button with a player who has it
local function About(item)
  local one = item.sellers[1]
  local text = one.gold > 0 and BN.Speak("Puts it onto your gear for %s and what the anvil takes.", Asks(one)) or BN.Tongue("Puts it onto your gear. You ask for the price.")

  text = text .. " " .. BN.Tongue(one.away and "Offline right now: your message goes out by itself when both of you are there." or "The whisper is ready in your chat, just press Enter.")

  for index = 2, math.min(#item.sellers, 6) do
    local other = item.sellers[index]

    text = text .. (index == 2 and "\n\n" .. BN.Tongue("Others who have it:") or "") .. "\n" .. other.who .. ": " .. Asks(other) .. (other.away and " " .. UI.GREY .. BN.Tongue("offline") .. "|r" or "")
  end

  return text
end

local function Build()
  window = UI.Popup("BullNecessitiesWanted", WIDE, HIGH)
  UI.Line(window, "GameFontNormalLarge", 20, -16, 300):SetText("Ask for affixes")

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -14, -12)
  UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)

  local text = UI.Label(window, "GameFontHighlightSmall", 20, -42, WIDE - 40)

  text:SetText("Your build wants these, and you haven't learned them at rank V. Somebody who knows one can engrave it on a BoE of yours. You take it out at the anvil, and then you know it, too.")
  text:SetHeight(38)

  local box = UI.Box(window, 18, -84, WIDE - 36, ROWS * LINE + 2)

  window.box = box
  window.list = UI.List(box, 1, -1, WIDE - 38, ROWS, LINE, function(row)
    row.tick = CreateFrame("Frame", nil, row)
    row.tick:SetPoint("TOPLEFT", 6, -3)
    row.tick:SetWidth(14)
    row.tick:SetHeight(14)
    UI.Fill(row.tick, 0.03, 0.02, 0.05, 0.9)
    UI.Edge(row.tick, 0.6)
    row.mark = UI.Art(row.tick, "Check", 0, 0, 14, 14, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, 150)
    row.place = UI.Line(row, "GameFontHighlightSmall", 182, -4, 80)
    row.price = UI.Line(row, "GameFontHighlightSmall", 264, -4, 112, "RIGHT")
    row.who = UI.Button(row, "", 252, -2, 134, function()
      local one = row.item and row.item.sellers[1]

      if one then
        BN.AskSeller(one.who, row.item.family)
      end
    end, "plain", 16)
    UI.Tip(row.who, function() return row.item and row.item.sellers[1] and BN.Speak("Whisper %s", row.item.sellers[1].who) end, function() return About(row.item) end)
  end, function(row, item)
    local one = item.sellers[1]
    UI.Show(row.mark, not off[item.family])
    row.name:SetText(BN.Kind(item.affix.sort, item.affix.name .. " V"))
    row.place:SetText(UI.GREY .. BN.Tongue(item.place or "") .. "|r")
    row.price:SetText(not one and item.price and UI.GREY .. BN.Speak("from %s", "|r" .. BN.Money(item.price)) or "")
    row.item = item
    UI.Show(row.who, one)

    if one then
      row.who:Words((one.away and UI.GREY or "") .. one.who .. ", " .. Asks(one) .. (one.away and "|r" or ""))
    end
  end, function(item)
    off[item.family] = not off[item.family] or nil
    PlaySound("igMainMenuOptionCheckBoxOn")
  end)

  local y = -84 - ROWS * LINE - 14

  UI.Line(window, "GameFontHighlight", 20, y - 3, 140):SetText("Gold for each one:")
  window.gold = UI.Input(window, 164, y, 80, 7, "", function(value) gold = value end, Send)
  window.gold:SetNumeric(true)
  UI.Line(window, "GameFontHighlightSmall", 252, y - 4, WIDE - 272):SetText(UI.GREY .. "Empty: they tell you a price.|r")
  UI.Line(window, "GameFontHighlight", 20, y - 30, 140):SetText("Who should see it?")
  window.chat = UI.Choice(window, 164, y - 27, { { "world", "World chat", 118, "Everybody on the server. Only English is allowed there, so the line is in English." }, { "guild", "My guild", 118,
    "Only your guild, in your language." } }, function() return chat end, function(value) chat = value end)

  local shows = UI.Box(window, 18, y - 58, WIDE - 36, 66)

  window.line = UI.Label(shows, "GameFontHighlightSmall", 8, -7, WIDE - 52)
  window.line:SetHeight(54)
  window.line:SetJustifyV("TOP")
  window.more = UI.Line(window, "GameFontDisableSmall", 20, y - 128, WIDE - 40, "RIGHT")
  window.send = UI.Button(window, "", 20, 36 - HIGH, 140, Send, "main", 24)
  UI.Tip(window.send, "Ask", "One click sends this line once. The same chat can have the next one in a while, because Ebonhold doesn't allow spam.")
  window.note = UI.Label(window, "GameFontHighlightSmall", 170, 36 - HIGH, WIDE - 194)
  window.note:SetHeight(24)
  window.note:SetJustifyV("MIDDLE")
end

-- family: one that somebody has clicked, then only this one has a tick
function BN.AskAffixes(family)
  if not window then
    Build()
  end

  off, extra, told = {}, family, nil

  if family then
    for _, other in ipairs(BN.MissingAffixes()) do
      off[other] = other ~= family or nil
    end
  end

  if chat == "world" and not World() and IsInGuild() then
    chat = "guild"
  end

  window:Show()
  Refresh()
end

function BN.AffixWindow()
  return window
end

BN.View(Refresh)
BN.Start(function()
  BN.Every(1, function()
    if window and window:IsShown() and Wait() > 0 or window and window.waits then
      window.waits = Wait() > 0
      Refresh()
    end
  end)
end)
