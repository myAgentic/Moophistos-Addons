-- Own windows in the place of Ebonhold's. It has one big window with seven tabs, and whoever opens the one with the Echoes, the skill tree, the looks or the prestige gets the one of this addon. A key
-- or a button that would close theirs closes ours, too. Each of them has a button that shows Ebonhold's own one, and the settings have a tick for each.

local _, BN = ...

local max, min = math.max, math.min

-- the number of the tab in Ebonhold's window -> the page here, and its option
local TABS = {
  [1] = { page = "echoes", opt = "ownechoes" },
  [2] = { page = "ash", opt = "ownash" },
  [3] = { page = "moomog", opt = "ownmog" },
  [4] = { page = "stable", tab = "mounts", opt = "ownstable" },
  [5] = { page = "stable", tab = "pets", opt = "ownstable" },
  [6] = { page = "stable", tab = "prestige", opt = "ownprestige", alone = "prestige" },
}
local NUMBER = { echoes = 1, tree = 2, looks = 3, mounts = 4, pets = 5, prestige = 6 }

-- the page here -> which window it takes the place of, see BN.Original
local WHAT = { echoes = "echoes", ash = "tree", moomog = "looks", prestige = "prestige", anvil = "anvil", friends = "friends", vendor = "vendor", belt = "rules" }

local placed = {}                       -- the pages that are open in the place of another window
local sorry = false                     -- has the chat said that one of them has a problem?
local theirs = false                    -- somebody wants to see Ebonhold's own one, until it closes
local anvil = {}                        -- the same for its anvil. hidden = it's open where nobody sees it, and that's where it was: { GetPoint }

local function Journal()
  local journal = _G.CollectionsJournal

  return type(journal) == "table" and type(journal.IsShown) == "function" and journal or nil
end

local function Selected(journal)
  return type(_G.PanelTemplates_GetSelectedTab) == "function" and BN.Call(_G.PanelTemplates_GetSelectedTab, journal) or nil
end

-- the window whose place a page has taken: Moo's Stable has three tabs, and each of them stands for another one
local function Whose(name)
  return name == "stable" and BN.Stable.Tab() or WHAT[name]
end

-- Whatever goes wrong with a page: nobody should stand there and see nothing. So the window comes back whose place it has taken.
local function Give(name)
  placed[name] = nil
  BN.ClosePage(name)
  BN.Original(Whose(name))

  if not sorry then
    sorry = true
    BN.Say("My own window has a problem here, so this is the usual one. \"Ideas or bugs?\" at the bottom of my window tells Moophisto about it.")
  end
end

-- opens a page in the place of another window
local function Open(name, more)
  placed[name] = true

  if not BN.Safe(BN.OpenPage, name, more) or not BN.PageThere(name) then
    Give(name)
  end
end

local function Turn()
  local journal = Journal()

  if theirs or not journal or not journal:IsShown() then
    return
  end

  local one = TABS[Selected(journal) or 0]

  if one and BN.HasPage(one.page) and BN.Does(one.opt) then
    if type(_G.HideUIPanel) == "function" then
      HideUIPanel(journal)
    end

    if journal:IsShown() then
      journal:Hide()
    end

    -- with Moo's Stable switched off the prestige has a window of its own
    local name = one.alone and not BN.Switch.May("stable") and one.alone or one.page

    if BN.PageOpen(name) and (name ~= "stable" or BN.Stable.Tab() == one.tab) then
      BN.ClosePage(name)
    else
      Open(name, one.tab)
    end
  end
end

-- The window of the Enchanted Anvil is one for itself. Next to a real anvil the server wants the talk with it to go on, and that ends when Ebonhold's window closes. So there it stays open, but
-- out of sight, for as long as the one of this addon is open.
local function Forge()
  local frame = _G.EbonholdExtractionFrame

  return type(frame) == "table" and type(frame.HookScript) == "function" and frame or nil
end

local function Show(frame)
  if anvil.hidden then
    frame:SetClampedToScreen(true)
    frame:ClearAllPoints()
    frame:SetPoint(unpack(anvil.hidden))
    frame:SetAlpha(1)
    anvil.hidden = nil
  end
end

local function Hide(frame)
  if not anvil.hidden then
    local point, on, other, x, y = frame:GetPoint(1)

    anvil.hidden = { point or "CENTER", on or UIParent, other or "CENTER", x or 0, y or 40 }
    frame:SetAlpha(0)
    frame:SetClampedToScreen(false)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 1000, -1000)
  end
end

local function Anvil()
  local frame = Forge()

  anvil.theirs = true

  if not frame then
    BN.Call(type(_G.ExtractionUI) == "table" and _G.ExtractionUI.Toggle)
  elseif anvil.hidden then
    Show(frame)
    BN.ClosePage("anvil")
  elseif frame:IsShown() then
    frame:Hide()
  else
    frame:Show()
  end
end

-- The call board. Ebonhold has a big window and a small one for it, and makes them when they're needed for the first time. Contracts can be taken as long as you stand next to a board, so the talk with it
-- may end together with that window. The one of this addon is a tool with a window of its own, see Tools.lua.
local BOARDS = { "EbonholdCallboardFrame", "EbonholdCallboardCompactFrame" }
local board = { hooked = {} }           -- theirs = somebody wants to see Ebonhold's one, until it closes, hooked = which of the two tells when it closes

local function Board()
  local frame

  for _, name in ipairs(BOARDS) do
    local one = _G[name]

    if type(one) == "table" and one.HookScript and not board.hooked[name] then
      board.hooked[name] = true
      one:HookScript("OnHide", function() board.theirs = false end)
    end

    frame = frame or type(one) == "table" and one:IsShown() and one or nil
  end

  if not frame or board.theirs or not BN.Does("ownboard") then
    return
  end

  -- at a board out in the world it always opens. With the Toolbelt's, the same button once more closes it.
  local real = _G.GossipFrame ~= nil and _G.GossipFrame:IsShown()

  -- nobody has to see that it was there for a moment, and the others that have asked for this event should be done first
  frame:SetAlpha(0)
  BN.After(0.01, function()
    frame:SetAlpha(1)

    if board.theirs or not frame:IsShown() then
      return
    end

    frame:Hide()

    if not real and BN.Tools.ViewIsOut("board") then
      BN.Tools.CloseView("board")
    elseif not BN.Safe(BN.Tools.OpenView, "board") or not BN.Tools.ViewIsOut("board") then
      BN.Original("board")
    end
  end)
end

-- The game's window for friends, guild, chat channels and raid. Its first three pages have one of this addon, the other two stay.
local folk = false                      -- somebody wants to see the game's own one, until it closes
local FOLK = { "friends", "find", "guild" }

local function Friends()
  local frame = _G.FriendsFrame
  local view = type(frame) == "table" and frame:IsShown() and FOLK[Selected(frame) or 1]

  if folk or not view or not BN.Does("ownfriends") or not BN.HasPage("friends") then
    return
  end

  HideUIPanel(frame)

  if frame:IsShown() then
    frame:Hide()
  end

  -- the same key again closes it, and the one for the guild turns to that
  if BN.PageOpen("friends") and (not folk and BN.FriendsAt() == view or view == "friends") then
    BN.ClosePage("friends")
  else
    Open("friends", view ~= "friends" and view or nil)
  end
end

-- The game's window at a vendor. Everything else asks it whether a vendor is there, and closing it says goodbye to him. So it stays open, but out of sight and out of the places that the game
-- keeps for its windows.
local stall = { visit = 0, at = 0 }     -- hidden = it's open where nobody sees it, theirs = somebody wants to see the game's one, until it closes, coming = ours opens in a moment, at = when it
                                        -- has opened, tries = how often it has come back by itself, spot = where the game had its one, visit = a number for each vendor that opens or closes
local LOOK, QUICK = 0.4, 0.5            -- seconds until it's looked at whether there's something to see, and what closes faster than this wasn't a hand

-- does something with the window that neither says goodbye to the vendor nor greets him again
local function Quietly(frame, run)
  local hide, show = frame:GetScript("OnHide"), frame:GetScript("OnShow")

  frame:SetScript("OnHide", nil)
  frame:SetScript("OnShow", nil)
  BN.Safe(run)
  frame:SetScript("OnHide", hide)
  frame:SetScript("OnShow", show)
end

-- Is a window there to be seen? Shown, not see-through, and a good part of it is on the screen.
local function Seen(frame)
  if type(frame) ~= "table" or not frame:IsVisible() then
    return false
  end

  local alpha, one = 1, frame

  while one do
    alpha, one = alpha * (one:GetAlpha() or 1), one:GetParent()
  end

  local left, low, right, top = MooSize.Rect(frame)

  return alpha > 0.15 and left ~= nil and min(right, UIParent:GetWidth()) - max(left, 0) > 60 and min(top, UIParent:GetHeight()) - max(low, 0) > 20
end

-- the game's window back to where it was
local function Back(frame)
  local spot = stall.spot

  frame:SetAlpha(1)

  if spot then
    stall.spot = nil
    frame:ClearAllPoints()
    frame:SetPoint(spot[1], spot[2], spot[3], spot[4], spot[5])
  end
end

-- The game opens your backpack with its own window. Ours has a list of what you have, so nobody needs it. When it was open before, it stays.
local function Backpack()
  local first = _G.ContainerFrame1

  if type(first) ~= "table" or first.backpackWasOpen then
    return
  end

  for index = 1, NUM_CONTAINER_FRAMES or 0 do
    local bag = _G["ContainerFrame" .. index]

    if bag and bag:IsShown() and bag:GetID() == 0 then
      bag:Hide()
    end
  end
end

local function Merchant()
  local frame = _G.MerchantFrame

  stall.coming = nil

  if stall.theirs or not frame:IsShown() then
    -- he's gone already, or another addon shows him in its own way
    frame:SetAlpha(1)
    return
  end

  if not stall.hidden then
    local point, on, other, x, y = frame:GetPoint(1)

    stall.spot = stall.spot or { point or "TOPLEFT", on or UIParent, other or "TOPLEFT", x or 16, y or -116 }
    stall.hidden = true
    Quietly(frame, function()
      HideUIPanel(frame)
      frame:SetClampedToScreen(false)
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 1000, -1000)
      frame:Show()
    end)
  end

  stall.at = GetTime()
  Backpack()
  Open("vendor")
end

local function Vendor()
  local frame = _G.MerchantFrame

  stall.theirs = true

  if stall.hidden then
    stall.hidden = nil
    Quietly(frame, function() frame:Hide() end)
    Back(frame)
    ShowUIPanel(frame)

    -- the game has no place for it, or another addon has put it away
    if stall.visit % 2 == 1 and not Seen(frame) then
      frame:SetAlpha(1)
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
      frame:Show()
    end
  end

  BN.ClosePage("vendor")
end

-- With a vendor there one of the two windows can always be seen, whatever has gone wrong or got in the way. First ours opens again, and when it was there but out of sight it comes to the middle of the
-- screen in its usual size. When that isn't enough it's the game's one.
local function Look(visit)
  BN.After(LOOK, function()
    local window = BN.WindowOf("vendor", true)

    if stall.visit ~= visit or stall.theirs or stall.coming or Seen(window) then
      return
    elseif stall.tries < 1 then
      stall.tries = stall.tries + 1

      if window then
        BN.ResetWindow("vendor")
      end

      Merchant()
      Look(visit)
      return
    end

    if MooHerd then
      local frame = _G.MerchantFrame

      MooHerd:Trouble(BN.LETTER, string.format("The vendor's window can't be seen: page %s, visible %s, the game's one %s, alpha %s", tostring(window ~= nil), tostring(window and window:IsVisible()),
        tostring(frame:IsShown()), tostring(frame:GetAlpha())))
    end

    stall.hidden = true
    Give("vendor")
  end)
end

BN.On("MERCHANT_SHOW", function()
  local frame = _G.MerchantFrame

  stall.visit = stall.visit + (stall.visit % 2 == 1 and 2 or 1)

  if frame and BN.ready and not stall.theirs and BN.Does("ownvendor") and BN.HasPage("vendor") then
    -- the game isn't done with opening it yet, and nobody has to see that
    stall.coming, stall.tries = true, 0
    frame:SetAlpha(0)
    BN.After(0.01, Merchant)
    Look(stall.visit)
  end
end)
BN.On("MERCHANT_CLOSED", function()
  local frame = _G.MerchantFrame

  stall.visit = stall.visit + (stall.visit % 2 == 1 and 1 or 2)
  stall.hidden, stall.theirs, stall.coming = nil, nil, nil

  if frame then
    frame:SetAlpha(1)

    if not frame:IsShown() then
      Back(frame)
    end
  end

  if BN.ready then
    BN.ClosePage("vendor")
  end
end)

-- shows Ebonhold's own window. what: "echoes", "tree", "looks", "mounts", "pets", "prestige", "anvil", "board", "rules" for the vendor or "loot". Or the game's own one for "friends" and "vendor".
function BN.Original(what)
  if what == "anvil" then
    return Anvil()
  elseif what == "board" then
    board.theirs = true
    BN.Tools.CloseView("board")
    BN.Call(BN.Part("CallboardUI", "Show"))

    return
  elseif what == "rules" or what == "loot" then
    if not BN.Belt.Theirs(what == "rules" and "vendor" or "loot") then
      BN.Say("Ebonhold's own window isn't there yet.")
    end

    return
  elseif what == "vendor" then
    return Vendor()
  elseif what == "friends" then
    folk = true
    BN.ClosePage("friends")
    ShowUIPanel(_G.FriendsFrame)

    return
  end

  local journal, number = Journal(), NUMBER[what]

  if journal and type(_G.CollectionsJournal_SetTab) == "function" then
    theirs = true

    if type(_G.ShowUIPanel) == "function" then
      ShowUIPanel(journal)
    else
      journal:Show()
    end

    BN.Call(_G.CollectionsJournal_SetTab, journal, number)
  elseif what == "tree" and type(_G.skillTreeFrame) == "table" then
    -- an older version has a window of its own for it
    theirs = true
    _G.skillTreeFrame:Show()
  else
    BN.Say("Ebonhold's own window isn't there yet.")
  end
end

-- Every window for itself: trouble with one of them doesn't stop the others.
BN.Start(function()
  -- a page that has been drawn with an error
  BN.View(function()
    for name in pairs(placed) do
      if not BN.PageThere(name) then
        placed[name] = nil
      elseif BN.PageBroken(name) then
        Give(name)
      end
    end
  end)
end)

BN.Start(function()
  local journal = Journal()

  if journal and type(_G.CollectionsJournal_SetTab) == "function" then
    hooksecurefunc("CollectionsJournal_SetTab", Turn)
    -- When it opens without saying which tab, it's the last one. That's only known a moment later, and until then nobody has to see it.
    journal:HookScript("OnShow", function(self)
      if not theirs then
        self:SetAlpha(0)
        BN.After(0.01, function()
          Turn()
          self:SetAlpha(1)
        end)
      end
    end)
    journal:HookScript("OnHide", function() theirs = false end)
  end
end)

BN.Start(function()
  local one = BN.Part("CallboardUI")

  if type(one) == "table" and type(one.Show) == "function" then
    hooksecurefunc(one, "Show", Board)
  end
end)

BN.Start(function()
  local forge = Forge()

  if forge then
    forge:HookScript("OnShow", function(self)
      if anvil.theirs or not BN.Does("ownanvil") then
        return
      elseif BN.PageOpen("anvil") then
        -- the same button again
        BN.ClosePage("anvil")
        self:Hide()
      elseif BN.Belt.Owns("anvil") then
        -- it works anywhere
        self:Hide()
        Open("anvil")
      else
        Hide(self)
        Open("anvil")
      end
    end)
    forge:HookScript("OnHide", function(self)
      local was = anvil.hidden

      anvil.theirs = false
      Show(self)

      if was then
        BN.ClosePage("anvil")
      end
    end)
    -- whoever closes this one is done with the anvil, too
    BN.View(function()
      if anvil.hidden and not BN.PageThere("anvil") and forge:IsShown() then
        forge:Hide()
      end
    end)
  end
end)

BN.Start(function()
  if type(_G.MerchantFrame) == "table" then
    -- Whoever closes ours is done with the vendor. When the next one is there already, ours is only about to open again. And when it closes at once, without a click on its cross, that was something else.
    BN.View(function()
      if not stall.hidden or stall.coming or BN.PageThere("vendor") then
        return
      elseif GetTime() - stall.at < QUICK and not BN.ClosedByHand("vendor", stall.at) then
        Look(stall.visit)
      else
        BN.Trader.Leave()
      end
    end)
  end
end)

-- "/who" brings the list of this addon, with a bull for everybody who has it (Moophisto's wish, December 31, 2026). Whoever keeps the game's window has the bulls in there.
local function Who()
  local words = type(SlashCmdList) == "table" and SlashCmdList.WHO

  if type(words) ~= "function" then
    return
  end

  SlashCmdList.WHO = function(text, ...)
    if folk or not BN.Does("ownfriends") or not BN.HasPage("friends") then
      return words(text, ...)
    end

    text = strtrim(text or "")
    BN.SearchPlayers(text ~= "" and text or BN.Call(_G.WhoFrame_GetDefaultWhoCommand) or "80")
  end

  -- the game keeps the ones that have been used in a list of its own
  for index = 1, 9 do
    local tag = _G["SLASH_WHO" .. index]

    if tag and type(_G.hash_SlashCmdList) == "table" then
      _G.hash_SlashCmdList[strupper(tag)] = nil
    end
  end
end

local BULL = " |T" .. BN.ART .. "Bull:11:11:0:0|t"

local function Rows()
  for index = 1, tonumber(_G.WHOS_TO_DISPLAY) or 17 do
    local button, label = _G["WhoFrameButton" .. index], _G["WhoFrameButton" .. index .. "Name"]
    local name = button and button.whoIndex and GetWhoInfo(button.whoIndex)

    if name and label then
      local _, _, rank = BN.NameTip.Prestige(name)
      local picture = rank and BN.NameTip.Picture(rank)

      -- the column is narrow, so the number of the prestige is in the tooltip
      if picture or BN.Folk.Uses(name) then
        label:SetText((picture and "|T" .. picture .. ":13:13:0:0|t " or "") .. name .. (BN.Folk.Uses(name) and BULL or ""))
      end

      if not button.moorank then
        button.moorank = true
        button:HookScript("OnEnter", function(self)
          local who = self.whoIndex and GetWhoInfo(self.whoIndex)

          if who and select(3, BN.NameTip.Prestige(who)) then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(who, 1, 0.82, 0.4)
            GameTooltip:AddLine(BN.NameTip.Says(who), 1, 1, 1, 1)
            GameTooltip:Show()
          end
        end)
        button:HookScript("OnLeave", function() GameTooltip:Hide() end)
      end
    end
  end
end

BN.Start(function()
  if type(_G.FriendsFrame) == "table" and type(_G.ToggleFriendsFrame) == "function" then
    hooksecurefunc("ToggleFriendsFrame", Friends)
    _G.FriendsFrame:HookScript("OnHide", function() folk = false end)
  end

  Who()

  if type(_G.WhoList_Update) == "function" then
    hooksecurefunc("WhoList_Update", function()
      BN.Folk.Roll()
      BN.Safe(Rows)
    end)
  end
end)
