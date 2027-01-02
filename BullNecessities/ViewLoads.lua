-- The loadouts on the page My Echoes: which ones there are, what's in each of them, and one golden button to play another one. Below them are Ebonhold's wishlists.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Skin = MooSkin
local UI, Echoes, Loads = BN.UI, BN.Echoes, BN.Loads
local format = string.format
local max = math.max

local ROWS, LINE = 7, 58                -- the loadouts
local ICONS, ICON = 20, 19              -- the pictures on each of them
local SIDE = 304                        -- the one that's clicked
local ECHOES, STEP = 13, 20             -- its Echoes, as a list

local WHAT = "Every loadout is a set of Echoes of its own, with its own kept places, rerolls and choices that are still open. You can switch at any level. It takes a moment, and not during a fight. "
  .. "What you had stays there and waits for you."
local WISH = "A wishlist is only a list. Ebonhold's own window marks what's on the one that you've picked. By the Tomes does more for you: it takes the Echoes of the build that you follow."

local function Build(row)
  row.name = UI.Line(row, "GameFontNormal", 10, -5, 220)
  row.state = UI.Line(row, "GameFontHighlightSmall", 236, -6, row:GetWidth() - 236 - 16, "RIGHT")
  row.info = UI.Line(row, "GameFontHighlightSmall", 10, -21, row:GetWidth() - 26)
  Skin.Ink(row.info, "soft")
  row.icons = {}

  for index = 1, ICONS do
    row.icons[index] = UI.Icon(row, 10 + (index - 1) * (ICON + 3), -35, ICON)
  end
end

-- "42 Echoes, 6 of them kept, 3 choices wait, 12 of 30 souvenirs left"
local function Info(one)
  local parts = { BN.Tongue(BN.Plural(one.count, "Echo", "Echoes")) }

  if one.kept > 0 then
    parts[#parts + 1] = BN.Speak("%d of them kept", one.kept)
  end

  if one.draws > 0 then
    parts[#parts + 1] = BN.Speak(one.draws == 1 and "%d choice waits" or "%d choices wait", one.draws)
  end

  if one.left > 0 then
    parts[#parts + 1] = BN.Speak("%d of %d souvenirs left", one.left, one.all)
  end

  return table.concat(parts, ", ")
end

local function Paint(row, item)
  local one = item.one

  if item.title or one.cost then
    row.name:SetText(item.title or "One more loadout")
  else
    BN.Verbatim(row.name, one.name)
  end

  row.info:SetText(item.title and "Only lists: Ebonhold's own window marks what's on the one that you've picked." or one.cost and "For all of your characters. It's a set of Echoes of its own." or Info(one))

  if item.title then
    row.state:SetText("")
  elseif one.cost then
    row.state:SetText(one.cost > 0 and UI.WHITE .. BN.Speak("%s gold", BN.Number(one.cost)) .. "|r" or UI.GREEN .. BN.Tongue("free") .. "|r")
  elseif one.wish then
    row.state:SetText(one.active and UI.GREEN .. BN.Tongue("marked in Ebonhold's window") .. "|r" or UI.GREY .. BN.Tongue("wishlist") .. "|r")
  else
    row.state:SetText(one.active and UI.GREEN .. BN.Tongue("You're playing this one") .. "|r" or "")
  end

  for index, icon in ipairs(row.icons) do
    local echo = not item.title and one.echoes[index]

    UI.Show(icon, echo)

    if echo then
      icon:SetTexture(select(3, GetSpellInfo(echo.spellId)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      icon:SetVertexColor(echo.avoid and 0.5 or 1, echo.avoid and 0.35 or 1, echo.avoid and 0.35 or 1)
    end
  end
end

local function BuildEcho(row)
  row.icon = UI.Icon(row, 4, -2, 16)
  row.name = UI.Line(row, "GameFontHighlightSmall", 26, -4, row:GetWidth() - 26 - 66)
  row.lock = UI.Art(row, "Lock", row:GetWidth() - 62, -4, 12, 12, "OVERLAY")
  Skin.Fill(row.lock, "goldink")
  row.count = UI.Line(row, "GameFontHighlightSmall", row:GetWidth() - 48, -4, 34, "RIGHT")
end

local function PaintEcho(row, item)
  local name, _, icon = GetSpellInfo(item.spell)

  row.icon:SetTexture(icon)
  row.name:SetText(item.avoid and UI.EMBER .. BN.Speak("Never: %s", name or "?") .. "|r" or Echoes.Color(name or "?", item.quality))
  UI.Show(row.lock, item.locked)
  row.count:SetText(item.avoid and "" or item.stacks > 1 and "x" .. item.stacks or "")
end

function UI.Loads(parent, x, y, width, height)
  local view = CreateFrame("Frame", nil, parent)
  local left, at = width - SIDE - 8, width - SIDE
  local chosen                          -- the slot that you're looking at

  view:SetPoint("TOPLEFT", x, y)
  view:SetWidth(width)
  view:SetHeight(height)

  view.what = UI.Label(view, "GameFontHighlightSmall", 2, -2, left - 4)
  Skin.Ink(view.what, "soft")
  view.what:SetText(WHAT)
  view.what:SetHeight(38)
  view.list = UI.List(UI.Box(view, 0, -44, left, ROWS * LINE + 2, 0.9, 0.5), 1, -1, left - 2, ROWS, LINE, Build, Paint, function(item)
    chosen = item.one and item.one.slot or chosen
    view.name:ClearFocus()
  end)

  local card = UI.Box(view, at, 0, SIDE, 44 + ROWS * LINE + 2, 0.85, 0.55)

  view.card = card
  view.title = UI.Line(card, "GameFontNormalLarge", 12, -11, SIDE - 24)
  view.info = UI.Label(card, "GameFontHighlightSmall", 12, -33, SIDE - 24)
  Skin.Ink(view.info, "soft")
  view.info:SetHeight(39)
  view.info:SetJustifyV("TOP")
  view.echoes = UI.List(card, 8, -76, SIDE - 16, ECHOES, STEP, BuildEcho, PaintEcho)

  local low = -76 - ECHOES * STEP - 8
  local half = (SIDE - 30) / 2

  view.go = UI.Button(card, "", 12, low, SIDE - 24, function() view.go.run() end, "main", 28)
  view.name = UI.Input(card, 12, low - 36, half + 24, 24, "Another name")
  view.rename = UI.Button(card, "Rename it", 12 + half + 30, low - 36, half - 24, function()
    if view.item and Loads.Rename(view.item.slot, view.name:GetText()) then
      view.name:SetText("")
      view.name:ClearFocus()
    end
  end, "plain", 22)
  view.take = UI.Button(card, "Make it a build of mine", 12, low - 64, half + 24, function()
    local one = view.item
    local build = one and BN.FromEbonhold({ name = one.name, class = BN.class, echoes = one.echoes })

    if build and build.echoes[1] then
      BN.AddBuild(build)
      BN.Say(format("%s is one of your builds now, on the page By the Tomes.", build.name))
    end
  end, "plain", 24)
  UI.Tip(view.take, "Make it a build of mine", "It goes on the page By the Tomes, and there you can follow it: then its Echoes are taken for you.")
  view.drop = UI.Button(card, "Delete it", 12 + half + 30, low - 64, half - 24, function()
    local one = view.item

    UI.Ask("Delete this wishlist?", format("\"%s\" is gone for good then. Your Echoes and your builds stay.", one.name), "Delete it", function() Loads.Drop(one.slot) end, "Keep it", true)
  end, "quiet", 24)
  view.save = UI.Button(view, "My build as a wishlist", at, -44 - ROWS * LINE - 10, SIDE, function()
    local build = BN.Build()

    if build then
      Loads.Save(build)
    else
      BN.Say("Follow a build first.")
    end
  end, "quiet", 24)
  UI.Tip(view.save, "My build as a wishlist", "Ebonhold's own window marks its Echoes then, too. You don't need that as long as By the Tomes takes them for you.")

  function view:Refresh()
    local state = Loads.State()
    local list, item = {}, nil

    for _, one in ipairs(state and state.list or {}) do
      list[#list + 1] = { one = one, tip = one.cost and "Click it, and the button at the right opens it." or one.active and "Your Echoes of right now." or "Click it to see what's in it.",
        tipTitle = one.cost and "One more loadout" or one.name }
    end

    if state and state.wishes[1] then
      list[#list + 1] = { title = "Wishlists", tip = WISH, tipTitle = "Wishlists" }

      for _, one in ipairs(state.wishes) do
        list[#list + 1] = { one = one, tip = WISH, tipTitle = one.name }
      end
    end

    for _, one in ipairs(list) do
      if one.one and (one.one.slot == chosen or not chosen and one.one.active and not one.one.wish) then
        item = one
      end
    end

    item = item or list[1]
    self.list.selected = item
    self.list:Set(list, "The server hasn't said yet which loadouts you have. This takes a moment.")
    UI.Show(card, item and item.one)
    self.item = item and item.one
    UI.Show(self.save, state)

    if not self.item then
      return
    end

    local one, echoes = self.item, {}
    local why = Loads.No()

    for index, echo in ipairs(one.echoes) do
      echoes[index] = { spell = echo.spellId, echoid = echo.spellId, quality = echo.quality, stacks = echo.stacks or 1, yours = echo.stacks, locked = echo.locked, avoid = echo.avoid }
    end

    if one.cost then
      self.title:SetText("One more loadout")
    else
      BN.Verbatim(self.title, one.name)
    end

    self.echoes:Set(echoes, one.cost and "" or "There's no Echo in it yet.", self.last ~= one.slot)
    self.last = one.slot

    if one.cost then
      self.info:SetText(WHAT)
      self.go:Words(one.cost > 0 and BN.Speak("Open it for %s gold", BN.Number(one.cost)) or "Open it")
      self.go:Usable(true)
      self.go.run = function()
        UI.Ask("Open one more loadout?", format("It costs %s gold, and all of your characters have it then.", BN.Number(one.cost)), "Open it", function() Loads.Unlock(one.cost) end, "Not now", true)
      end
    elseif one.wish then
      self.info:SetText(Info(one) .. "\n" .. BN.Tongue(one.active and "Ebonhold's own window marks what's on it." or "It's only a list."))
      self.go:Words(one.active and "Don't mark it any more" or "Mark it in Ebonhold's window")
      self.go:Usable(true)
      self.go.run = function() Loads.Light(one.active and 0 or one.slot) end
    else
      self.info:SetText(Info(one) .. (one.draws > 0 and not one.active and "\n" .. BN.Tongue("The choices that wait come when you switch to it.") or "") .. (not one.active and why and "\n" .. UI.EMBER ..
        BN.Tongue(why) .. "|r" or ""))
      self.go:Words(one.active and "You're playing this one" or "Play this one")
      self.go:Usable(not one.active and not why)
      self.go.run = function()
        UI.Ask({ "loadout", format("Switch to %s?", one.name) }, "Your Echoes of right now stay in their loadout and wait for you there. Stand still, it takes a moment.", "Play this one", function() Loads.Switch(one.slot) end,
          "Not now")
      end
    end

    for _, part in ipairs({ self.name, self.rename }) do
      UI.Show(part, not one.cost)
    end

    UI.Show(self.take, not one.cost and one.echoes[1])
    UI.Show(self.drop, one.wish)
  end

  return view
end
