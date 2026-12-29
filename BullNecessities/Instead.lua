-- Own windows in the place of Ebonhold's. It has one big window with seven tabs, and whoever opens the one with the Echoes, the skill tree, the looks or the prestige gets the one of this addon. A key
-- or a button that would close theirs closes ours, too. Each of them has a button that shows Ebonhold's own one, and the settings have a tick for each.

local _, BN = ...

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
local WHAT = { echoes = "echoes", ash = "tree", moomog = "looks", prestige = "prestige", anvil = "anvil", friends = "friends", vendor = "vendor" }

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
    local name = one.alone and not BN.Switch.On("stable") and one.alone or one.page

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

-- The game's window at a vendor. Everything else asks it whether a vendor is there, and closing it says goodbye to him. So it stays open, but out of sight and out of the place at the left that the game
-- keeps for its windows.
local stall = {}                        -- hidden = it's open where nobody sees it, theirs = somebody wants to see the game's one, until it closes

-- does something with the window that neither says goodbye to the vendor nor greets him again
local function Quietly(frame, run)
  local hide, show = frame:GetScript("OnHide"), frame:GetScript("OnShow")

  frame:SetScript("OnHide", nil)
  frame:SetScript("OnShow", nil)
  BN.Safe(run)
  frame:SetScript("OnHide", hide)
  frame:SetScript("OnShow", show)
end

local function Merchant()
  local frame = _G.MerchantFrame

  if stall.hidden or stall.theirs or not frame:IsShown() then
    return
  end

  stall.hidden = true
  Quietly(frame, function()
    HideUIPanel(frame)
    frame:SetClampedToScreen(false)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 1000, -1000)
    frame:Show()
  end)
  Open("vendor")
end

local function Vendor()
  local frame = _G.MerchantFrame

  stall.theirs = true

  if stall.hidden then
    stall.hidden = nil
    Quietly(frame, function() frame:Hide() end)
    frame:SetAlpha(1)
    ShowUIPanel(frame)
  end

  BN.ClosePage("vendor")
end

BN.On("MERCHANT_SHOW", function()
  local frame = _G.MerchantFrame

  if frame and BN.ready and not stall.theirs and BN.Does("ownvendor") and BN.HasPage("vendor") then
    -- the game isn't done with opening it yet, and nobody has to see that
    frame:SetAlpha(0)
    BN.After(0.01, Merchant)
  end
end)
BN.On("MERCHANT_CLOSED", function()
  stall.hidden, stall.theirs = nil, nil

  if _G.MerchantFrame then
    _G.MerchantFrame:SetAlpha(1)
  end

  if BN.ready then
    BN.ClosePage("vendor")
  end
end)

-- shows Ebonhold's own window. what: "echoes", "tree", "looks", "mounts", "pets", "prestige" or "anvil". Or the game's own one for "friends" and "vendor".
function BN.Original(what)
  if what == "anvil" then
    return Anvil()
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

  if type(_G.MerchantFrame) == "table" then
    -- whoever closes ours is done with the vendor
    BN.View(function()
      if stall.hidden and not BN.PageThere("vendor") then
        BN.Trader.Leave()
      end
    end)
  end

  if type(_G.FriendsFrame) == "table" and type(_G.ToggleFriendsFrame) == "function" then
    hooksecurefunc("ToggleFriendsFrame", Friends)
    _G.FriendsFrame:HookScript("OnHide", function() folk = false end)
  end
end)
