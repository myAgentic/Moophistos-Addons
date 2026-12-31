-- Messages from Moophisto, for those of his addons that stand alone: Moophisto's Tradesman Panel, Frostveil Finder and MooRanks. Bull Necessities by Moophisto and the Dungeon Lockout Countdown have the big version of it, and as long as one
-- of those is there, this one does nothing at all.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each of these addons, and the first one that loads does the work for all of them, or the newest one if they differ. The messages come through the hidden channel (Herd.lua). Behind the greeting stands
-- which ones are here already, and somebody who has the others says them. Each of them has his seal: it's checked here, and nobody else can make one.
--
-- A message must never get in the way of anything. So all that comes up is a small note, never during a fight or right after one, and when nobody clicks it, it goes away again.
--
-- store, one for each addon, in its settings: { bells = { [number] = { kind, till, aim, title, text, link, came, read, shown } }, off = true: no notes, at = { x, y } }

local CreateFrame = MooSize.Frame
local VERSION = 1

local old = _G.MooRing

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local ring = type(old) == "table" and old or { stores = {} }

_G.MooRing = ring
ring.version = VERSION

local byte, char, concat, find, format, gsub, match, rep, sub = string.byte, string.char, table.concat, string.find, string.format, string.gsub, string.match, string.rep, string.sub
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local band, bxor = bit.band, bit.bxor
local tonumber = tonumber

-- The seal: RSA with 1024 bits over SHA-256, written for this from the public descriptions of both (FIPS 180-4, RFC 8017). Here it can only be checked.

local WORD = 4294967296                 -- 2 ^ 32
local PIECE, PIECES = 16777216, 43      -- a big number is 43 pieces of 24 bits, the lowest one first
local BYTES = 128
-- Without s: a drunken character makes sh out of it
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"

local NUMBER =                          -- the public one
  "b205b13dd67ede2904606040f53870156a7a20185da0732d158adbecbed5cde1"
  .. "b8721ae46b6990e8e0b80a87ac5f6e1b767861c55afa06bd698212ff1e671052"
  .. "5d69fc83f0c9d16ba52dbca531d6376fe90b912fe4cdc9f66f4b1e07566a6e46"
  .. "e6ab60cde968f7bbf88a94cf015cd41412ce59457fd03e279e72366a81b2fadb"
local SQUARE =                          -- (2 ^ 1032) ^ 2, what's left of that behind the public one
  "4710b9fa7884ce4d3b14d07b18b8f50fde01df7bdda83f869c3b1f9c7bdef64b"
  .. "bc7d0eb91947b09cf27ebe16815767b20a203a3c0b94088ace34e219e47b80c1"
  .. "3a211f8e9c036a84cdfb4236759669bb6e9d87ff03adfd8f1ac2696754442ba1"
  .. "ac43364d6fe3d16a6ccf269a22de3c1f39e45aa4fa37ed122339afd1a4b87025"
local INVERSE = 15044269
local OPEN = "10000000000000001"        -- 65537, bit by bit

local ROUNDS = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2 }
local START = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }

local Seal = {}

-- SHA-256. The game's bit functions can give back negative numbers, so what comes out of them is brought back above zero.

local function Turn(x, down, up)
  local low = x % down

  return (x - low) / down + low * up
end

-- down and up are 2 ^ n and 2 ^ (32 - n)
local function Three(x, a, b, c, d, e, f)
  return bxor(bxor(Turn(x, a, b), Turn(x, c, d)) % WORD, e and Turn(x, e, f) or 0) % WORD
end

function Seal.Hash(text)
  local state, w = { unpack(START) }, {}
  local long = #text

  text = text .. "\128" .. rep("\0", (55 - long) % 64)

  -- how many bits it has, in eight bytes
  local bits, tail = long * 8, {}

  for index = 8, 1, -1 do
    tail[index] = char(bits % 256)
    bits = (bits - bits % 256) / 256
  end

  text = text .. concat(tail)

  for at = 1, #text, 64 do
    for index = 1, 16 do
      local a, b, c, d = byte(text, at + index * 4 - 4, at + index * 4 - 1)

      w[index] = ((a * 256 + b) * 256 + c) * 256 + d
    end

    for index = 17, 64 do
      local one, two = w[index - 15], w[index - 2]
      local first = bxor(Three(one, 128, 33554432, 262144, 16384), (one - one % 8) / 8) % WORD
      local second = bxor(Three(two, 131072, 32768, 524288, 8192), (two - two % 1024) / 1024) % WORD

      w[index] = (w[index - 16] + first + w[index - 7] + second) % WORD
    end

    local a, b, c, d, e, f, g, h = unpack(state)

    for index = 1, 64 do
      local choice = bxor(g, band(e, bxor(f, g) % WORD) % WORD) % WORD
      local most = bxor(band(a, b) % WORD, band(c, bxor(a, b) % WORD) % WORD) % WORD
      local first = h + Three(e, 64, 67108864, 2048, 2097152, 33554432, 128) + choice + ROUNDS[index] + w[index]
      local second = Three(a, 4, 1073741824, 8192, 524288, 4194304, 1024) + most

      h, g, f, e, d, c, b, a = g, f, e, (d + first) % WORD, c, b, a, (first + second) % WORD
    end

    for index, value in ipairs({ a, b, c, d, e, f, g, h }) do
      state[index] = (state[index] + value) % WORD
    end
  end

  local out = {}

  for index, value in ipairs(state) do
    local d = value % 256
    local c = (value - d) / 256 % 256
    local b = (value - c * 256 - d) / 65536 % 256

    out[index] = char((value - b * 65536 - c * 256 - d) / 16777216, b, c, d)
  end

  return concat(out)
end

-- Big numbers

local function Read(bytes)
  local list = {}

  bytes = rep("\0", PIECES * 3 - #bytes) .. bytes

  for index = 1, PIECES do
    local a, b, c = byte(bytes, (PIECES - index) * 3 + 1, (PIECES - index) * 3 + 3)

    list[index] = (a * 256 + b) * 256 + c
  end

  return list
end

local function Bytes(list)
  local out = {}

  for index = 1, PIECES do
    local value = list[PIECES + 1 - index]
    local c = value % 256
    local b = (value - c) / 256 % 256

    out[index] = char((value - b * 256 - c) / 65536, b, c)
  end

  return sub(concat(out), -BYTES)
end

local function Hex(text)
  return Read((gsub(text, "%x%x", function(two) return char(tonumber(two, 16)) end)))
end

local number, square, one

-- a times b, what's left of it behind the public number. Both, and what comes out, are 2 ^ 1032 times as big as they mean, that's Montgomery's way, and it spares the long division.
local function Times(a, b)
  local sum, n, first = {}, number, number[1]

  for index = 1, PIECES + 1 do
    sum[index] = 0
  end

  for index = 1, PIECES do
    local by = b[index]
    local value = sum[1] + a[1] * by
    local fit = value % PIECE * INVERSE % PIECE
    local over = (value + fit * first) / PIECE

    for at = 2, PIECES do
      value = sum[at] + a[at] * by + fit * n[at] + over

      local low = value % PIECE

      sum[at - 1] = low
      over = (value - low) / PIECE
    end

    value = sum[PIECES + 1] + over

    local low = value % PIECE

    sum[PIECES] = low
    sum[PIECES + 1] = (value - low) / PIECE
  end

  -- once more than it should be?
  local more = sum[PIECES + 1] > 0

  if not more then
    more = true

    for index = PIECES, 1, -1 do
      if sum[index] ~= n[index] then
        more = sum[index] > n[index]
        break
      end
    end
  end

  if more then
    local lent = 0

    for index = 1, PIECES do
      local value = sum[index] - n[index] - lent

      lent = value < 0 and 1 or 0
      sum[index] = value + lent * PIECE
    end
  end

  sum[PIECES + 1] = nil

  return sum
end

-- base to the power of bits, a text of 0 and 1. rest(): called after every step.
local function Power(base, bits, rest)
  if not number then
    number, square, one = Hex(NUMBER), Hex(SQUARE), Read("\1")
  end

  local by = Times(base, square)
  local value = Times(one, square)

  for index = 1, #bits do
    value = Times(value, value)

    if byte(bits, index) == 49 then
      value = Times(value, by)
    end

    if rest then
      rest()
    end
  end

  return Times(value, one)
end

-- what the seal stands for: the text's hash, and in front of it always the same up to the full length
local function Mark(text)
  local mark = "MooBell1" .. Seal.Hash(text)

  return "\0\1" .. rep("\255", BYTES - 3 - #mark) .. "\0" .. mark
end

function Seal.Check(text, seal)
  return type(text) == "string" and type(seal) == "string" and #seal == BYTES and byte(seal) < tonumber(sub(NUMBER, 1, 2), 16) and Bytes(Power(Read(seal), OPEN)) == Mark(text)
end


local places

function Seal.Unpack(text)
  local out = {}

  if not places then
    places = {}

    for index = 1, #ABC do
      places[byte(ABC, index)] = index - 1
    end
  end

  for at = 1, #text, 4 do
    local value, count = 0, 0

    for index = at, at + 3 do
      local place = index <= #text and places[byte(text, index)]

      if index <= #text and not place then
        return nil
      end

      value, count = value * 64 + (place or 0), count + (place and 1 or 0)
    end

    if count < 2 then
      return nil
    end

    local c = value % 256
    local b = (value - c) / 256 % 256

    out[#out + 1] = sub(char((value - b * 256 - c) / 65536, b, c), 1, count - 1)
  end

  return concat(out)
end

-- The messages

local START = 1767225600                -- 2026 began then. The number of a message is how many minutes later it was written.
local BETWEEN = "\1"
local MOST = 14                         -- longer than so many lines no message is
local STALE = 150                       -- seconds until the first line of one isn't worth waiting for the others any more
local WRONG = 3                         -- whoever has said so many false ones isn't listened to any more
local KEEP, OLD = 8, 45 * 86400         -- so many stay, and for how long after their time
local LOGINS = 3                        -- the note comes with so many logins at the most
local CALM, INSIDE, ARRIVED = 5, 20, 20 -- seconds after a fight, in a dungeon or raid, and after a loading screen
local STAY, COMES, GOES = 25, 0.25, 0.8 -- seconds that the note stays, until it's all there, and until it's gone
local ICON = "Interface\\Icons\\INV_Misc_Bell_01"
local LISTEN = { "BullNecessities", "DungeonLockoutCountdown" }     -- these do all of it themselves

local parts, wrong, had = {}, {}, {}
local foughtAt, worldAt = -99, 0
local awake                             -- nobody else does it, so it's up to this one
local wakesAt                           -- when that gets decided: a moment after the login, when all addons have their settings
local note, page, now

local function Store()
  return ring.stores[1]
end

-- all addons with this file know the same, so that it stays when one of them is taken out
local function Same()
  for index = 2, #ring.stores do
    ring.stores[index].bells, ring.stores[index].off, ring.stores[index].at = Store().bells, Store().off, Store().at
  end
end

local function Split(text)
  local list, at = {}, 1

  while true do
    local to = find(text, BETWEEN, at, true)

    list[#list + 1] = sub(text, at, to and to - 1 or nil)

    if not to then
      return list
    end

    at = to + 1
  end
end

-- One that's here in full. Returns nil when it's none of his.
local function Take(raw)
  local bytes = Seal.Unpack(raw) or ""

  if #bytes <= BYTES or not Seal.Check(sub(bytes, 1, -BYTES - 1), sub(bytes, -BYTES)) then
    return nil
  end

  local list, bells = Split(sub(bytes, 1, -BYTES - 1)), Store().bells
  local number, till = tonumber(list[3]), tonumber(list[4])

  if list[1] ~= "1" or not number or not till or till < time() or bells[number] then
    return false
  end

  for _, one in pairs(bells) do
    if one.kind == "x" and tonumber(one.title) == number then
      return false                      -- he has taken it back
    end
  end

  bells[number] = { kind = list[2], till = till, aim = list[5] or "", title = list[6] or "", text = list[2] == "m" and list[7] or "", link = list[2] == "m" and list[8] or "", came = time() }

  if list[2] == "x" then
    bells[tonumber(list[6]) or 0] = nil
  end

  return true
end

local function Heard(rest, sender)
  local number, index, count, piece = match(rest, "^(%d+);(%d+)%.(%d+);([^;]+);")

  number, index, count = tonumber(number), tonumber(index), tonumber(count)

  if not number or index < 1 or index > count or count > MOST or (wrong[sender] or 0) >= WRONG or Store().bells[number] then
    return
  end

  local key = sender .. ":" .. number
  local one = parts[key]

  if not one or one.count ~= count or index == 1 or GetTime() - one.at > STALE then
    one = { count = count, pieces = {}, at = GetTime() }
    parts[key] = one
  end

  one.pieces[index] = piece

  for at = 1, count do
    if not one.pieces[at] then
      return
    end
  end

  parts[key] = nil

  if Take(concat(one.pieces)) == nil then
    wrong[sender] = (wrong[sender] or 0) + 1
  end
end

-- Behind the greeting: the numbers of those that are here, and the 0 at the end says that this is all. Whoever has more says them.
local function Mine()
  local list = {}

  for number, one in pairs(Store().bells) do
    list[#list + 1] = one.till > time() and number or nil
  end

  table.sort(list, function(a, b) return a > b end)
  list[#list + 1] = 0

  return "b" .. concat(list, ".")
end

-- the ones to read, the newest first. What's only for players with an old version of the big addon isn't one of them.
local function List()
  local list = {}

  for number, one in pairs(Store() and Store().bells or {}) do
    if one.kind == "m" and one.aim == "" then
      list[#list + 1] = { number = number, one = one }
    end
  end

  table.sort(list, function(a, b) return a.number > b.number end)

  return list
end

local function Tidy()
  local list = {}

  for number, one in pairs(Store().bells) do
    if type(one) ~= "table" or type(one.till) ~= "number" or one.till < time() and (one.kind ~= "m" or time() - one.till > OLD) then
      Store().bells[number] = nil
    elseif one.till < time() then
      list[#list + 1] = number
    end
  end

  table.sort(list, function(a, b) return a > b end)

  for index = KEEP + 1, #list do
    Store().bells[list[index]] = nil
  end
end

-- What one sees of it

local function Edge(frame, alpha)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local line = frame:CreateTexture(nil, "BORDER")

    line:SetTexture(0.91, 0.6, 0.27, alpha)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
  end
end

local function Label(parent, font, x, y, width)
  local label = MooSize.Text(parent, font)

  label:SetPoint("TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")

  return label
end

local function Button(parent, text, x, y, width, run)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)
  button:SetText(text)
  button:SetScript("OnClick", run)

  return button
end

local function Window(name, width, height, strata)
  local window = CreateFrame("Frame", name, UIParent)

  window:SetWidth(width)
  window:SetHeight(height)
  window:SetFrameStrata(strata)
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function(self) self:StartMoving() end)
  window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  window:Hide()

  local back = window:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.075, 0.06, 0.09, 0.97)
  back:SetAllPoints()
  Edge(window, 0.95)

  local art = window:CreateTexture(nil, "ARTWORK")

  art:SetTexture(ICON)
  art:SetPoint("TOPLEFT", 8, -8)
  art:SetWidth(30)
  art:SetHeight(30)

  return window
end

local function Away()
  now = nil

  if note then
    note:Hide()
  end
end

local function Show(number)
  local list = List()
  local at = 1

  for index, one in ipairs(list) do
    at = one.number == number and index or at
  end

  if not list[1] then
    DEFAULT_CHAT_FRAME:AddMessage("|cffffb347[Moophisto]|r There's no message from Moophisto right now.")
    return
  elseif not page then
    page = Window("MooRingPage", 420, 200, "FULLSCREEN_DIALOG")
    page:SetPoint("CENTER", 0, 60)
    tinsert(type(UIMenus) == "table" and UIMenus or UISpecialFrames, "MooRingPage")
    page.head = Label(page, "GameFontNormalSmall", 48, -10, 260)
    page.title = Label(page, "GameFontNormalLarge", 48, -23, 340)
    page.text = Label(page, "GameFontHighlight", 18, -56, 384)
    page.link = CreateFrame("EditBox", "MooRingLink", page, "InputBoxTemplate")
    page.link:SetWidth(376)
    page.link:SetHeight(20)
    page.link:SetAutoFocus(false)
    page.link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    page.link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    page.link:SetScript("OnTextChanged", function(self)
      -- it's only there to be copied
      if self.text and self:GetText() ~= self.text then
        self:SetText(self.text)
        self:HighlightText()
      end
    end)
    page.done = Button(page, "Got it", 18, -60, 110, function() page:Hide() end)
    page.older = Button(page, "Older", 134, -60, 80, function() Show(page.older.to) end)
    page.notes = CreateFrame("CheckButton", "MooRingNotes", page, "UICheckButtonTemplate")
    page.notes:SetWidth(22)
    page.notes:SetHeight(22)
    page.notes:SetScript("OnClick", function(self) ring:Set(self:GetChecked() and true or false) end)
    page.words = Label(page, "GameFontHighlightSmall", 0, 0, 160)
    page.words:SetText("Tell me about new ones")

    local close = CreateFrame("Button", nil, page, "UIPanelCloseButton")

    close:SetPoint("TOPRIGHT", 0, 0)
  end

  local one = list[at].one

  one.read = one.read or time()
  page.head:SetText("Message from Moophisto, " .. date("%B %d", START + list[at].number * 60))
  page.title:SetText(one.title)
  page.text:SetText(one.text)
  page.older.to = list[at + 1] and list[at + 1].number

  local y = -56 - ceil(page.text:GetHeight()) - 12

  if one.link ~= "" then
    page.link.text = one.link
    page.link:SetText(one.link)
    page.link:ClearAllPoints()
    page.link:SetPoint("TOPLEFT", 24, y)
    page.link:Show()
    y = y - 30
  else
    page.link:Hide()
  end

  for x, piece in pairs({ [18] = page.done, [134] = page.older, [230] = page.notes }) do
    piece:ClearAllPoints()
    piece:SetPoint("TOPLEFT", x, y)
  end

  page.words:ClearAllPoints()
  page.words:SetPoint("TOPLEFT", 254, y - 5)
  page.notes:SetChecked(ring:On())

  if page.older.to then
    page.older:Show()
  else
    page.older:Hide()
  end

  page:SetHeight(34 - y)
  page:Show()
  Same()
end

local function Live(self, elapsed)
  now.age = now.age + elapsed

  -- it's being read
  if MouseIsOver(self) and now.age > COMES then
    now.age = min(now.age, STAY)
  end

  if now.age < COMES then
    self:SetAlpha(now.age / COMES)
  elseif now.age < STAY then
    self:SetAlpha(1)
  elseif now.age < STAY + GOES then
    self:SetAlpha(1 - (now.age - STAY) / GOES)
  else
    Away()
  end
end

local function Note(number, one)
  if not note then
    note = Window("MooRingNote", 330, 46, "DIALOG")

    local at = Store().at

    note:SetPoint("TOP", UIParent, "TOP", type(at) == "table" and tonumber(at[1]) or 0, type(at) == "table" and tonumber(at[2]) or -110)
    note:SetScript("OnDragStop", function(self)
      self:StopMovingOrSizing()

      local middle, top, k = self:GetCenter(), self:GetTop(), self:GetEffectiveScale() / UIParent:GetEffectiveScale()

      Store().at = { floor(middle * k - UIParent:GetWidth() / 2 + 0.5), floor(top * k - UIParent:GetHeight() + 0.5) }
      Same()
    end)
    note.head = Label(note, "GameFontNormalSmall", 46, -8, 190)
    note.title = Label(note, "GameFontHighlight", 46, -23, 190)
    note.title:SetHeight(14)
    note.head:SetText("Message from Moophisto")
    note.read = Button(note, "Read", 240, -12, 52, function()
      local this = now and now.number

      Away()
      Show(this)
    end)

    local close = CreateFrame("Button", nil, note, "UIPanelCloseButton")

    close:SetPoint("RIGHT", 4, 0)
    close:SetScript("OnClick", function()
      if now then
        now.one.read = time()
        Same()
      end

      Away()
    end)
    note:SetScript("OnUpdate", Live)
  end

  now = { number = number, one = one, age = 0 }
  note.title:SetText(one.title)
  note:SetAlpha(0)
  note:Show()
end

-- once a second: is there something, and is it a good moment?
local function Look()
  if UnitAffectingCombat("player") then
    foughtAt = GetTime()

    -- a fight puts both away. The note comes back afterwards, and what's in the window can be read again.
    if note and note:IsShown() then
      had[now.number] = nil
      Away()
    end

    if page and page:IsShown() then
      page:Hide()
    end

    return
  end

  if now or not ring:On() or page and page:IsShown() or GetTime() - foughtAt < (IsInInstance() and INSIDE or CALM) or GetTime() - worldAt < ARRIVED or UnitExists("boss1") then
    return
  end

  for _, item in ipairs(List()) do
    local one = item.one

    if not one.read and one.till > time() and not had[item.number] and (one.shown or 0) < LOGINS then
      had[item.number], one.shown = true, (one.shown or 0) + 1
      Same()
      Note(item.number, one)
      PlaySound("igQuestLogOpen")

      return
    end
  end
end

-- For the addons

-- their settings are here: store is a table of its own in there
function ring:Join(store)
  if type(store.bells) ~= "table" then
    store.bells = {}
  end

  self.stores[#self.stores + 1] = store

  local first = self.stores[1]

  if store ~= first then
    -- what one of them knows and the other doesn't, because they weren't always there together
    for number, one in pairs(store.bells) do
      local mine = first.bells[number]

      if not mine then
        first.bells[number] = one
      elseif type(one) == "table" and type(mine) == "table" then
        mine.read = mine.read or one.read
      end
    end

    first.off, first.at = first.off or store.off, first.at or store.at
    Same()
  end
end

-- should the note come up?
function ring:On()
  return Store() ~= nil and not Store().off
end

function ring:Set(on)
  if Store() then
    Store().off = not on or nil
    Same()
  end
end

-- "/mtp bell" and the like: what he has written lately
function ring:Open()
  for _, name in ipairs({ "BULLNECESSITIES", "DUNGEONLOCKOUT" }) do
    if not awake and type(SlashCmdList[name]) == "function" then
      return SlashCmdList[name]("bell")
    end
  end

  Show()
end

-- for the checks
function ring:Frames()
  return note, page, awake
end

local frame = ring.frame or CreateFrame("Frame")
local since = 0

ring.frame = frame
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function(_, event)
  worldAt = GetTime()
  wakesAt = wakesAt or event == "PLAYER_LOGIN" and GetTime() + 2 or nil
end)

local function Wake()
  if awake or not Store() or type(MooHerd) ~= "table" or type(MooHerd.Greet) ~= "function" then
    return
  end

  for _, name in ipairs(LISTEN) do
    if IsAddOnLoaded(name) then
      return
    end
  end

  awake = true
  Tidy()
  Same()
  MooHerd:Listen("bell", Heard)
  MooHerd:Greet(Mine, function() end)
end

frame:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed

  if since < 1 then
    return
  end

  since = 0

  if wakesAt and GetTime() >= wakesAt then
    wakesAt = nil
    Wake()
  elseif awake then
    Look()
  end
end)
