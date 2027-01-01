-- What's said in the Cowsino, at the right side of its page: one tab for everybody in it, and one for those at the same game. And the row of figures below a game, with everybody who's at its table.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Doll, Emote, Guests, Tokens, Wardrobe = BN.UI, BN.Casino, BN.Doll, BN.Emote, BN.Guests, BN.Tokens, BN.Wardrobe
local floor, max, min = math.floor, math.max, math.min
local format, gsub = string.format, string.gsub

local NAMES = { cowsino = "Everybody", roulette = "Roulette", blackjack = "Blackjack", craps = "Craps", slots = "Slots", poker = "Poker" }
local ROW, UNIT = 84, 37                -- the row with the figures: how high it is, and how big one of them
local SEATS = 8                         -- so many are in it
local LINE = 31                         -- somebody in the list of all who are here
local CLOSED = "Has closed the window, but is still in here."
local AT = { roulette = "At the roulette table", blackjack = "At the blackjack table", craps = "At the craps table", slots = "At the slots", poker = "At the poker table", bar = "At the bar", shop = "In the shop", wardrobe = "At the wardrobe",
  podium = "At the podium", desk = "At Moophisto's desk", jukebox = "At the jukebox", portal = "At the portal" }

local talk = {}                         -- the box
local room = "cowsino"                  -- what one reads in it right now
local near                              -- the game that you're at, or nil
local listed = false                    -- the list of all who are here takes the place of the talk
local unread = {}

local function Line(name, text)
  if not name then
    return format("|cffb8a8c0%s|r", text)
  end

  local title = Tokens.Of(name)

  -- little taurens for :) and the like. The small addon with only the timer and the Cowsino doesn't have them.
  if BN.Emojis and BN.opt.emojis then
    text = BN.Emojis.Dress(text, true)
  end

  return format("%s|Hplayer:%s|h|cff%s%s|r|h: %s", title and format("|cfffab8dc%s|r ", BN.Tongue(title)) or "", name, name == BN.name and "ffd473" or "9ad8ff", name, text)
end

local function Read()
  if talk.lines then
    talk.lines:Clear()

    for _, one in ipairs(Guests.Said(room)) do
      talk.lines:AddMessage(Line(one.name, one.text))
    end

    unread[room] = nil
  end
end

-- Everybody who's in the Cowsino right now: you first, then those who look at it, then those whose window is closed
local function Here()
  local list = { { name = BN.name, me = true, walker = BN.Floor.Me() } }

  for name, guest in pairs(Guests.All()) do
    list[#list + 1] = { name = name, away = guest.away, walker = guest.walker, debt = guest.debt }
  end

  table.sort(list, function(a, b)
    if a.me or b.me then
      return a.me and not b.me or false
    elseif (a.away ~= nil) ~= (b.away ~= nil) then
      return b.away ~= nil
    end

    return a.name < b.name
  end)

  return list
end

local function Where(one)
  if one.away then
    return BN.Speak("Window closed, %s", BN.Tongue(GetTime() - one.away < 60 and "just now" or BN.Long(GetTime() - one.away)))
  end

  return BN.Tongue(AT[one.walker.place or ""] or "Walking around")
end

-- a click in the list writes to somebody
local function Write(one)
  if one.me then
    return
  elseif BN.OpenTalk and BN.Switch.On("chat") and BN.opt.chat then
    BN.OpenTalk(one.name)
  else
    ChatFrame_SendTell(one.name, DEFAULT_CHAT_FRAME)
  end
end

local function Send(text)
  local word = Emote.Word(text)

  if word then
    Casino.Emote(word)
  elseif string.sub(text, 1, 1) == "/" then
    Guests.Note(room, BN.Tongue("In here only emotes work: /wave, /dance, /laugh, /cry, /sit and so on."))
  else
    Guests.Say(room, text)
  end
end

local function Count()
  local pieces, letters = BN.Pieces.Measure(talk.input:GetText(), Guests.LETTERS)

  BN.Verbatim(talk.count, pieces > 1 and format("%d x", pieces) or letters > Guests.LETTERS - 60 and tostring(Guests.LETTERS - letters) or "")
end

function Casino.Talk(frame, x, y, wide, high)
  local box = UI.Box(frame, x, y, wide, high, 0.8, 0.3)

  talk.box, talk.wide = box, wide
  talk.tabs = {}

  for index = 1, 3 do
    talk.tabs[index] = UI.Button(box, "", 6, -6, (wide - 14) / 2, function()
      listed = index == 3

      if not listed then
        room = index == 1 and "cowsino" or near or room
        Read()
      end

      BN.Changed()
    end, "quiet", 22)
  end

  UI.Tip(talk.tabs[3], "Who's here", "Everybody who's in the Cowsino right now, and what they're at. The small sleeping screen means that somebody has closed the window.")
  talk.list = UI.List(box, 4, -34, wide - 8, floor((high - 42) / LINE), LINE, function(row)
    row.dot = row:CreateTexture(nil, "ARTWORK")
    row.dot:SetPoint("TOPLEFT", 6, -8)
    row.dot:SetWidth(14)
    row.dot:SetHeight(14)
    row.name = UI.Line(row, "GameFontHighlight", 26, -3, wide - 48)
    row.where = UI.Line(row, "GameFontHighlightSmall", 26, -17, wide - 48)
    row.where:SetTextColor(0.72, 0.67, 0.74)
  end, function(row, one)
    row.dot:SetTexture(BN.ART .. (one.away and "Away" or "Dot"))
    row.dot:SetVertexColor(one.away and 1 or 0.45, one.away and 1 or 0.9, one.away and 1 or 0.5)
    BN.Verbatim(row.name, one.name)
    row.name:SetTextColor(one.me and 1 or one.away and 0.66 or 1, one.me and 0.83 or one.away and 0.62 or 1, one.me and 0.45 or one.away and 0.68 or 1)
    row.where:SetText(Where(one))
  end, Write)

  local lines = CreateFrame("ScrollingMessageFrame", nil, box)

  lines:SetPoint("TOPLEFT", 8, -34)
  lines:SetWidth(wide - 16)
  lines:SetHeight(high - 72)
  lines:SetFontObject(MooSize.Font("GameFontHighlightSmall"))
  lines:SetJustifyH("LEFT")
  lines:SetFading(false)
  lines:SetMaxLines(150)
  lines:EnableMouseWheel(true)
  lines:SetScript("OnMouseWheel", function(self, way)
    if way > 0 then
      self:ScrollUp()
    else
      self:ScrollDown()
    end
  end)
  lines:SetScript("OnHyperlinkClick", function(_, link, text, button) SetItemRef(link, text, button) end)

  if BN.Emojis then
    lines:SetScript("OnHyperlinkEnter", function(self, link) BN.Safe(BN.Emojis.Point, self, link) end)
    lines:SetScript("OnHyperlinkLeave", BN.Emojis.Unpoint)
  end

  talk.lines = lines
  talk.input = UI.Input(box, 6, -high + 28, wide - 46, 1000, "Say something", Count, function(text)
    text = strtrim(text)

    if text ~= "" then
      Send(text)
      talk.input:Write("")
      Count()
      talk.input:SetFocus()
    end
  end)
  talk.count = UI.Line(box, "GameFontDisableSmall", wide - 38, -high + 23, 32, "RIGHT")
  Read()

  return box
end

-- game: the one that's open, or nil on the floor
function Casino.At(game)
  game = NAMES[game or ""] and game or nil

  if near ~= game then
    near = game
    room = game or "cowsino"
    Read()
  end
end

-- shows the list of all who are here, or the talk again
function Casino.WhosHere(on)
  listed = on and true or false
  BN.Changed()
end

function Casino.TalkRefresh()
  local others = near and NAMES[near]
  local count = others and 3 or 2
  local wide = (talk.wide - 10 - 4 * count) / count

  for index, tab in ipairs(talk.tabs) do
    local at = index == 3 and count or index

    tab:Wide(wide, 22)
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", 6 + (at - 1) * (wide + 4), -6)
  end

  talk.tabs[1]:Words((unread.cowsino or 0) > 0 and (listed or room ~= "cowsino") and BN.Speak("%s (%d)", BN.Tongue(NAMES.cowsino), unread.cowsino) or NAMES.cowsino)
  talk.tabs[1]:Look(not listed and room == "cowsino" and "on" or "quiet")
  UI.Show(talk.tabs[2], others)

  if others then
    talk.tabs[2]:Words((unread[near] or 0) > 0 and (listed or room ~= near) and BN.Speak("%s (%d)", BN.Tongue(others), unread[near]) or others)
    talk.tabs[2]:Look(not listed and room == near and "on" or "quiet")
  end

  talk.tabs[3]:Words(BN.Speak("Here: %d", Guests.Count() + 1))
  talk.tabs[3]:Look(listed and "on" or "quiet")
  UI.Show(talk.lines, not listed)
  UI.Show(talk.input, not listed)
  UI.Show(talk.count, not listed)
  UI.Show(talk.list, listed)

  if listed then
    talk.list:Set(Here())
  end
end

Guests.On("chat", function(where, name, text)
  if where == room and talk.lines then
    talk.lines:AddMessage(Line(name, text))
  end

  if name and (where ~= room or listed) then
    unread[where] = (unread[where] or 0) + 1
    BN.Changed()
  end
end)

function Casino.TalkParts()
  return talk, function() return room end
end

-- The row with the figures

local rows = {}                         -- game -> { frame, seats = { { doll, name, title } } }

function Casino.Row(frame, place, x, y, wide)
  local row = UI.Box(frame, x, y, wide, ROW, 0.9, 0.3)
  local view = CreateFrame("ScrollFrame", nil, row)
  local child = CreateFrame("Frame", nil, view)

  view:SetPoint("TOPLEFT", 2, -2)
  view:SetWidth(wide - 4)
  view:SetHeight(ROW - 4)
  child:SetWidth(wide - 4)
  child:SetHeight(ROW - 4)
  view:SetScrollChild(child)

  -- a piece of the wall and of the boards
  for index = 1, 2 do
    local art = child:CreateTexture(nil, "BACKGROUND")

    art:SetTexture(BN.ART .. "Floor\\ground1")
    -- the second half the other way around, so that both meet without a seam
    art:SetTexCoord(index == 1 and 0.02 or 0.32, index == 1 and 0.32 or 0.02, 0.135, 0.255)
    art:SetPoint("TOPLEFT", (index - 1) * (wide - 4) / 2, 0)
    art:SetWidth((wide - 4) / 2)
    art:SetHeight(ROW - 4)
  end

  row.child, row.seats, row.place = child, {}, place

  for index = 1, SEATS do
    local at = (index - 0.5) * (wide - 4) / SEATS
    local seat = { doll = UI.Doll(child, at, -ROW + 14, UNIT) }

    seat.over = CreateFrame("Frame", nil, child)
    seat.over:SetPoint("BOTTOM", child, "BOTTOMLEFT", at, 0)
    seat.over:SetWidth((wide - 4) / SEATS)
    seat.over:SetHeight(12)
    seat.over:SetFrameLevel(child:GetFrameLevel() + 40)
    seat.name = UI.Line(seat.over, "GameFontHighlightSmall", 0, 0, (wide - 4) / SEATS, "CENTER")
    seat.away = seat.over:CreateTexture(nil, "OVERLAY")
    seat.away:SetTexture(BN.ART .. "Away")
    seat.away:SetWidth(20)
    seat.away:SetHeight(20)
    seat.away:SetPoint("BOTTOM", seat.over, "TOP", 22, ROW - 42)
    seat.doll:Do("hold")
    seat.doll:Hide()
    row.seats[index] = seat
    UI.Tip(seat.over, function() return seat.who end, function() return seat.who and (Guests.Get(seat.who) and Guests.Get(seat.who).away and CLOSED or Tokens.Of(seat.who)) end)
  end

  rows[place] = row

  return row
end

-- everybody who's at this game: you first, then the others, and at the end those who belong to the house
function Casino.RowRefresh(place)
  local row = rows[place]

  if not row then
    return
  end

  local names, house = { BN.name }, Casino.House(place)

  for name, guest in pairs(Guests.All()) do
    if guest.walker.place == place then
      names[#names + 1] = name
    end
  end

  table.sort(names, function(a, b) return a == BN.name and b ~= BN.name or b ~= BN.name and a < b end)

  for _, one in ipairs(house) do
    names[#names + 1] = one.name
    house[one.name] = one.letters
  end

  for index, seat in ipairs(row.seats) do
    local name = names[index]

    if seat.who ~= name then
      seat.who = name
      seat.doll:Feel(nil)
    end

    UI.Show(seat.doll, name)
    UI.Show(seat.over, name)
    UI.Show(seat.away, name and Guests.Get(name) and Guests.Get(name).away)

    if name then
      seat.doll:Letters(house[name] or name == BN.name and Wardrobe.Write(Casino.Looks()) or Wardrobe.Of(name))
      BN.Verbatim(seat.name, name)
      seat.name:SetTextColor(house[name] and 0.62 or name == BN.name and 1 or 0.86, house[name] and 0.86 or name == BN.name and 0.83 or 0.82, house[name] and 0.62 or name == BN.name and 0.45 or 0.88)
    end
  end
end

-- the figure of somebody in all of the rows feels something, or does something
function Casino.RowMood(name, which, seconds)
  for _, row in pairs(rows) do
    for _, seat in ipairs(row.seats) do
      if seat.who == name then
        seat.doll:Feel(which, seconds)

        if which == "win" or which == "hot" then
          seat.doll:Do("cheer", seconds)
          seat.doll:Jump(2)
        elseif which == "bust" or which == "loss" then
          seat.doll:Do("cry", which == "bust" and seconds or 1.2)
        end
      end
    end
  end
end

Guests.On("mood", function(guest, which) Casino.RowMood(guest.name, which, 5) end)
Guests.On("away", function() BN.Changed() end)
Guests.On("walk", function() BN.Changed() end)
Guests.On("emote", function(guest, which)
  for _, row in pairs(rows) do
    for _, seat in ipairs(row.seats) do
      if seat.who == guest.name then
        Emote.Do(seat.doll, which)
      end
    end
  end
end)

function Casino.Rows()
  return rows
end
