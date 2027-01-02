-- What Moo's Piggy Bank does by itself. The switches for it stand in a fold below the views "Banks" and "Gold", the same ones in both. Shut, it says in one line what's on.
-- And the one question at your first bank: a single line above your bags, never a window. Nothing moves before you've said yes.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local HEAD = 20                         -- how high the line of the fold is
local STEP = 26

local open = false                      -- the same one for both views

-- Every switch: { option, words, tip, far = so far to the right, needs = the option that has to be on for it, belt = only with the Toolbelt's bank, number = the option of the number behind it, wide = of its words,
-- after = what stands behind the number }
local GOLD = {
  { "deposit", "Put gold away when a bank opens, keep", "Whenever you open a bank, what's more than that goes from this character into the Piggy Bank. All of your characters can take it out again.", number = "keep", wide = 190, after = "gold" },
  { "fill", "Get gold when I have less than", "Whenever you open a bank and this character has less than that, the Piggy Bank fills it up to what it should keep.", number = "fillat", wide = 190, after = "gold" },
  { "draw", "Pay the rest when I'm short", "You buy something and the gold on hand isn't enough: the missing part comes out of the Piggy Bank. At the auction house that needs the Toolbelt's bank, because it opens anywhere." },
  { "shut", "Close the bank when it's done", "After gold has moved by itself.", far = 18, needs = { "deposit", "fill" } },
  { "anywhere", "Open it after I've collected mail", "Your Toolbelt's bank opens for a moment, takes the gold, and closes again.", far = 18, needs = { "deposit" }, belt = true },
}
local THINGS = {
  { "match", "Put my things away, too", "Whenever you open a bank, everything in your bags of which a bank has some already goes to the rest of it. It's the same as the button \"Put my things away\"." },
  { "bulk", "Share things, too", "Whenever you open a bank, these go from your bags into the Piggy Bank for your other characters. It's the same as the button \"Share with my characters\"." },
  { "bulktomes", "Tomes that another one needs", "Tomes that this character knows already or can't learn, as long as another one of yours could still learn them.", far = 18, needs = { "bulk" } },
  { "bulkown", "Ebonhold's own items", "Tormented Cloth, Tormented Leather and everything else that only exists on Ebonhold. Not what's bound to this character.", far = 18, needs = { "bulk" } },
  { "bulkgoods", "Materials for contracts", "Cloth, leather, ore, herbs, meat, essences and the like, and whatever a profession contract on the call board has ever asked for.", far = 18, needs = { "bulk" } },
  { "onebag", "Show this at every bank", "In the place of the game's window and Ebonhold's two. The button \"The game's window\" still shows those." },
  { "bagkey", "Open it with my bag key", "The key that opens your backpack or all bags opens this window. In a fight it still opens the game's own bags, because there nobody but the game may use things for you." },
}

-- what's on, in one line
local function Words()
  local list = {}

  for _, one in ipairs({
    { "deposit", format("gold over %s goes away", TP.Coins(TP.Keep())) }, { "fill", format("you get gold below %s", TP.Coins(TP.FillAt())) }, { "match", "your things are put away" }, { "bulk", "things are shared" },
    { "draw", "when you're short of gold, it pays the rest" }
  }) do
    if TP.opt[one[1]] then
      list[#list + 1] = one[2]
    end
  end

  return list
end

-- The fold in a view. page: what makes room for it while it's open. fold:Refresh(), fold:Show() for when the view comes up, fold.head = its line
function TP.ByItself(frame, page)
  local fold = { ticks = {}, numbers = {} }
  local head = CreateFrame("Button", nil, frame)
  local high = frame:GetHeight() - HEAD - 8
  local card = UI.Box(frame, 0, 0, TP.WIDE, high)

  fold.head, fold.card = head, card
  card:Hide()
  head:SetPoint("TOPLEFT", 0, -frame:GetHeight() + HEAD)
  head:SetWidth(540)
  head:SetHeight(HEAD)
  UI.Row(head, "HIGHLIGHT", HEAD, "veil")
  head.sign = UI.Art(head, "Chevron", 6, -5, 10, 10, "ARTWORK", "soft")
  head.name = UI.Label(head, "GameFontHighlightSmall", 22, -4, 50)
  head.name:SetText("By itself")
  head.words = MooSkin.Ink(UI.Label(head, "GameFontHighlightSmall", 76, -4, 456), "soft")
  head.words:SetHeight(13)
  head:SetScript("OnClick", function()
    open = not open
    TP.Changed()
  end)
  UI.Tip(head, "By itself", function()
    local list = Words()

    return (list[1] and "On right now:\n" .. table.concat(list, "\n") or "Nothing moves by itself right now.") .. "\n\nA click shows the switches."
  end)

  local function Column(list, x, title)
    UI.Label(card, "GameFontNormal", x, -12, 280):SetText(title)

    for index, one in ipairs(list) do
      local far, y = one.far or 0, -36 - (index - 1) * STEP
      local tick = UI.Tick(card, x + far, y, one.wide or 270 - far, one[2], function(on)
        TP.opt[one[1]] = on and true or false

        if one[1] == "onebag" then
          TP.HushBank()
        elseif one[1] == "bagkey" then
          TP.BagKey()
        end

        TP.Turn()
      end)

      tick.one, fold.ticks[one[1]] = one, tick
      UI.Tip(tick, one[2], function()
        return one[3] .. (one.belt and not TP.Owns("bank") and "\n\nYou need the Toolbelt's bank from Ebonhold's shop for it." or one.number == "keep" and TP.me.keep and format("\n\n%s has a number of its own: %s gold. It's under Gold.",
          TP.name, TP.Number(TP.me.keep)) or "")
      end)

      if one.number then
        fold.numbers[one.number] = UI.Count(card, x + 30 + one.wide, y - 1, 52, 6, function(text)
          local number = max(0, floor(tonumber(text) or 0))

          if text ~= "" and TP.opt[one.number] ~= number then
            -- "less than" can't be more than what stays
            TP.opt[one.number] = one.number == "fillat" and min(TP.me.keep or TP.opt.keep, number) or number
            TP.Turn()
          end
        end)
        UI.Label(card, "GameFontHighlightSmall", x + 90 + one.wide, y - 6, 30):SetText(one.after)
      end
    end
  end

  Column(GOLD, 14, "Gold")
  Column(THINGS, 366, "Things, and this window")
  MooSkin.Ink(UI.Label(card, "GameFontHighlightSmall", 14, -high + 34, TP.WIDE - 28), "soft"):SetText("What your quests and your queue need always stays in your bags, and so does everything that you've taken the tick off for.")

  function fold:Refresh()
    local words = Words()
    local line = table.concat(words, ", ", 1, min(3, #words)) .. (#words > 3 and format(", and %d more", #words - 3) or "")

    self.head.words:SetText(open and "" or words[1] and format("%s.", (line:gsub("^%l", string.upper))) or "Nothing moves by itself right now.")
    self.head.sign:SetTexture("Interface\\AddOns\\MoophistosTradesmanPanel\\" .. (open and "Down" or "Chevron"))
    UI.Show(self.card, open)
    UI.Show(page, not open)

    for option, tick in pairs(self.ticks) do
      local on = not tick.one.needs

      for _, other in ipairs(tick.one.needs or {}) do
        on = on or TP.opt[other]
      end

      on = on and (not tick.one.belt or TP.Owns("bank")) and true or false
      tick:SetChecked(TP.opt[option] and on)
      UI.Enable(tick, on)
      MooSkin.Ink(tick.label, on and "ink" or "faint")
    end
  end

  function fold:Show()
    self.numbers.keep:SetText(tostring(TP.opt.keep))
    self.numbers.fillat:SetText(tostring(min(TP.opt.keep, TP.opt.fillat or TP.opt.keep)))
  end

  function fold:Hide()
    for _, box in pairs(self.numbers) do
      box:ClearFocus()
    end
  end

  return fold
end

-- for a walkthrough, and for whoever wants it open
function TP.FoldByItself(on)
  open = on and true or false
  TP.Changed()
end

-- The question at the first bank

-- does it want an answer right now?
function TP.PiggyAsks()
  return not TP.opt.piggyasked and not TP.opt.deposit and TP.AtBank() and not TP.Visiting() and TP.HasWarband() and TP.realm.warband.open ~= false and TP.PiggyShows() == "banks"
end

function TP.PiggyQuestion(page, x, y)
  local ask = CreateFrame("Frame", nil, page)

  ask:SetPoint("TOPLEFT", x, y)
  ask:SetWidth(TP.WIDE - x)
  ask:SetHeight(22)
  ask.words = UI.Label(ask, "GameFontHighlightSmall", 0, -5, TP.WIDE - x - 116, "RIGHT")
  ask.words:SetHeight(13)
  ask.yes = UI.Quiet(UI.Push(ask, "Yes", TP.WIDE - x - 108, 0, 52, function()
    TP.opt.deposit, TP.opt.piggyasked = true, true
    TP.Tell(format("From now on gold over %s goes into the Piggy Bank whenever a bank opens. \"By itself\" has the switch for it.", TP.Coins(TP.Keep())))
    TP.Turn()
    -- it's for this visit, too
    TP.SettleAgain()
  end))
  UI.Tip(ask.yes, "Yes", "It goes from this character into the Piggy Bank, now and whenever you open a bank. All of your characters can take it out again.")
  ask.no = UI.Quiet(UI.Push(ask, "No", TP.WIDE - x - 52, 0, 52, function()
    TP.opt.piggyasked = true
    TP.Turn()
  end))
  UI.Tip(ask.no, "No", "Nothing moves by itself, and nobody asks again. \"By itself\" at the bottom has the switch for it.")
  ask:Hide()

  function ask:Look()
    local on = TP.PiggyAsks()

    UI.Show(self, on)

    if on then
      self.words:SetText(format("Should I put gold over %s away for you from now on?", TP.Coins(TP.Keep())))
    end
  end

  return ask
end
