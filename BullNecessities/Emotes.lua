-- Quick emotes: a narrow bar at the right side of Moo Chat, next to its small window and next to its page. A click on a word does the emote, to your target when you have one. The arrow next to it
-- opens the list of all emotes that the game knows, by the game's own words for them, and you pick what belongs there. The line above them folds the bar up to one small button, and that opens it again.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format, gsub, lower, sub, upper = string.format, string.gsub, string.lower, string.sub, string.upper

local WORD, ARROW, HIGH, GAP, EDGE = 64, 16, 20, 2, 4
local HEAD, SMALL = 16, 22              -- how high the line above them is, and how wide the button when it's folded up
local MOST = 16                         -- so many have a place
local SLOTS = 600                       -- the game has fewer than that, with holes in between
local FIRST = { "WAVE", "DANCE", "CHEER", "THANK", "LAUGH", "BOW", "FLEX", "MOO" }

local bars = {}
local names                             -- the game's name of an emote -> its word
local all                               -- all of them, by their words

local function Load()
  if names then
    return
  end

  names, all = {}, {}

  for index = 1, SLOTS do
    local token, word = _G["EMOTE" .. index .. "_TOKEN"], _G["EMOTE" .. index .. "_CMD1"]

    if type(token) == "string" and token ~= "UNUSED" and not names[token] then
      word = type(word) == "string" and gsub(word, "^/", "") or lower(token)
      names[token] = upper(sub(word, 1, 1)) .. sub(word, 2)
      all[#all + 1] = token
    end
  end

  -- without the game's list there are at least these
  for _, token in ipairs(all[1] and {} or FIRST) do
    names[token] = sub(token, 1, 1) .. lower(sub(token, 2))
    all[#all + 1] = token
  end

  table.sort(all, function(a, b) return names[a] < names[b] end)
end

-- the ones that you have on the bar
local function Mine()
  if type(BN.db.emotes) ~= "table" then
    BN.db.emotes = BN.Copy(FIRST)
  end

  return BN.db.emotes
end

-- the list for the dropdown. off: the first line takes the one off that's there.
local function Options(off)
  local list = { off and { "off", UI.EMBER .. BN.Tongue("Take it off") .. "|r" } or nil }

  Load()

  for _, group in ipairs({ { "They move:", _G.EmoteList }, { "With a voice:", _G.TextEmoteSpeechList }, { "All of them:", all } }) do
    local some = false

    for _, token in ipairs(type(group[2]) == "table" and group[2] or {}) do
      if names[token] then
        if not some then
          list[#list + 1], some = { "", UI.GOLD .. BN.Tongue(group[1]) .. "|r" }, true
        end

        list[#list + 1] = { token, names[token] }
      end
    end
  end

  return list
end

local function Put(index, token)
  local mine = Mine()

  if token == "off" then
    table.remove(mine, index)
  elseif names[token] then
    mine[index] = token
  end
end

local function Row(bar, index)
  local y = -EDGE - HEAD - GAP - (index - 1) * (HIGH + GAP)
  local row = {}

  row.drop = UI.Drop(bar, EDGE + WORD + 1, y, ARROW, function() return Options(true) end, function() return Mine()[index] end, function(token) Put(index, token) end, HIGH)
  row.word = UI.Button(bar, "", EDGE, y, WORD, function(_, which)
    if which == "RightButton" then
      row.drop:GetScript("OnClick")(row.drop)
    else
      DoEmote(Mine()[index])
    end
  end, "plain", HIGH)
  row.word:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(row.word, function() return names[Mine()[index] or ""] end, "Click: does it, to your target if you have one.\n\nRight-click, or the arrow: another emote here.")
  UI.Tip(row.drop, "Another emote", "Pick what this button does, or take it off.")
  bar.rows[index] = row

  return row
end

-- host: the window that it hangs on, or a function that says which one that is right now, down: how far below its upper edge. It goes away together with parent.
function BN.EmoteBar(parent, host, down)
  local bar = CreateFrame("Frame", nil, parent)

  bar:SetWidth(2 * EDGE + WORD + 1 + ARROW)
  bar:EnableMouse(true)
  bar.ground = UI.Fill(bar, 0.085, 0.065, 0.115, 0.96)
  bar.edge = UI.Edge(bar, 0.75)
  bar.rows = {}
  bar.more = UI.Drop(bar, EDGE, 0, WORD + 1 + ARROW, function() return Options() end, function() end, function(token) Put(#Mine() + 1, token) end, HIGH)
  UI.Tip(bar.more, "One more", "Pick an emote, and it gets a button of its own. Up to sixteen fit.")
  bar.fold = UI.Button(bar, "", EDGE, -EDGE, WORD + 1 + ARROW, function() BN.opt.emotefold = not BN.opt.emotefold end, "quiet", HEAD)
  bar.sign = UI.Art(bar.fold, "Minus", WORD + 1 + ARROW - 13, -3, 10, 10, "OVERLAY")
  bar.sign:SetVertexColor(0.95, 0.88, 0.8)
  UI.Tip(bar.fold, function() return BN.opt.emotefold and "Emotes" or "Fold it up" end, function()
    return BN.opt.emotefold and "Click: brings your quick emotes back." or "Only a small button stays, and a click on that brings them back."
  end)
  bars[#bars + 1] = bar

  -- at the right side. When that's off the screen it goes to the left one.
  function bar:Hang()
    local host = type(host) == "function" and host() or type(host) == "table" and host or nil

    if not host then
      return
    end

    local right, scale = host:GetRight(), host:GetEffectiveScale()
    local left = right ~= nil and right * scale + (self:GetWidth() + 3) * self:GetEffectiveScale() > UIParent:GetRight() * UIParent:GetEffectiveScale() + 1

    if left ~= self.left or host ~= self.host then
      self.left, self.host = left, host
      self:ClearAllPoints()

      if left then
        self:SetPoint("TOPRIGHT", host, "TOPLEFT", -3, down)
      else
        self:SetPoint("TOPLEFT", host, "TOPRIGHT", 3, down)
      end
    end
  end

  function bar:Refresh()
    UI.Show(self, BN.opt.emotes)

    if not BN.opt.emotes then
      return
    end

    Load()

    local mine, folded = Mine(), BN.opt.emotefold
    local wide = folded and SMALL or WORD + 1 + ARROW

    self.fold:Wide(wide, HEAD)
    self.fold:Words(folded and ":)" or "Emotes")
    UI.Show(self.sign, not folded)
    self:SetWidth(2 * EDGE + wide)

    for index = 1, math.max(#mine, #self.rows) do
      local row = self.rows[index] or Row(self, index)
      local word = names[mine[index] or ""]
      local there = mine[index] and not folded

      UI.Show(row.word, there)
      UI.Show(row.drop, there)
      row.word:Words(word or mine[index] or "")
    end

    UI.Show(self.more, #mine < MOST and not folded)
    self.more:ClearAllPoints()
    self.more:SetPoint("TOPLEFT", EDGE, -EDGE - HEAD - GAP - #mine * (HIGH + GAP))
    self.more:Words("Add")
    self:SetHeight(2 * EDGE + HEAD + (folded and 0 or (#mine + (#mine < MOST and 1 or 0)) * (HIGH + GAP)))
    self:Hang()
  end

  return bar
end

BN.View(function()
  for _, bar in ipairs(bars) do
    bar:Refresh()
  end
end)

-- the window can be pulled to the edge of the screen
BN.Start(function()
  BN.Every(0.3, function()
    for _, bar in ipairs(bars) do
      if bar:IsVisible() then
        bar:Hang()
      end
    end
  end)
end)
