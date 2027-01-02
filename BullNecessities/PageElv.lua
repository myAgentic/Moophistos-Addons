-- The page ElvUI: whether it's there, a switch for it, and what this addon adds to it: texts for its bars, and Torment and prestige on its frames. See Elv.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Elv = BN.UI, BN.Elvui

local WIDE = BN.WIDE
local LEFT = 236                        -- how wide the box at the left is
local FROM = LEFT + 16
local LINE = 28
local ADDRESS = "https://github.com/RosemyneH/ElvUI_Ebonhold"

-- one click for whoever doesn't want to think about it
local GOOD = { { "BN Torment", "RightChatDataPanel.left" }, { "BN Ashes", "RightChatDataPanel.middle" }, { "BN Lockout", "RightChatDataPanel.right" } }

local part = {}

local function Ask(on)
  UI.Ask(on and "Switch ElvUI on?" or "Switch ElvUI off?", "The game loads its interface again for that. It takes a few seconds, and nothing gets lost.", on and "Yes, switch it on" or "Yes, switch it off", function() Elv.Switch(on) end, "Not now")
end

local function Build(frame)
  local box = UI.Box(frame, 0, 0, LEFT, BN.HIGH)

  UI.Moo(box, 21, 12, -12, 48)
  part.title = UI.Line(box, "GameFontNormalLarge", 72, -16, LEFT - 84)
  part.state = UI.Line(box, "GameFontHighlight", 72, -38, LEFT - 84)
  part.about = MooSkin.Ink(UI.Label(box, "GameFontHighlightSmall", 12, -76, LEFT - 24), "soft")
  part.about.airy = true
  part.switch = UI.Button(box, "", 12, -BN.HIGH + 40, LEFT - 24, function()
    local state = Elv.State()

    if state == "none" then
      UI.CodeBox("Where ElvUI is", "Easiest with EbonForge: look for ElvUI_Ebonhold in its list, and click Install. Or copy this address into your browser with Ctrl-C. Close the game first, because it only finds new addons when it starts.", ADDRESS)
    else
      Ask(state == "off")
    end
  end, "main", 28)
  part.settings = UI.Button(box, "ElvUI's own settings", 12, -BN.HIGH + 76, LEFT - 24, Elv.Settings, "plain", 28)

  part.adds = UI.Line(frame, "GameFontNormalLarge", FROM, 0, WIDE - FROM)
  part.adds:SetText("What Bull Necessities adds to it")
  part.frames = UI.Tick(frame, "Torment and prestige of players on its frames", FROM, -28, WIDE - FROM, function(on) BN.opt.elvframes = on end)
  UI.Tip(part.frames, "Torment and prestige of players on its frames", "On the frames of your target, your focus and your group. It's known of everybody who has said something in a chat since you're here, and of everybody with this addon.")
  UI.Line(frame, "GameFontNormal", FROM, -68, 200):SetText("Texts for its bars")
  part.good = UI.Button(frame, "Put the best three there", WIDE - 172, -64, 172, function()
    for _, one in ipairs(GOOD) do
      Elv.Put(one[1], one[2])
    end
  end, "quiet", 22)
  UI.Tip(part.good, "Put the best three there", "Your Torment, your Soul Ashes and the lockout go below the right chat. What stood there comes back when you take them away again.")
  part.rows = {}

  for index, text in ipairs(Elv.TEXTS) do
    local row = CreateFrame("Frame", nil, frame)

    row:SetPoint("TOPLEFT", FROM, -92 - (index - 1) * LINE)
    row:SetWidth(WIDE - FROM)
    row:SetHeight(LINE)
    UI.Under(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -8, 146)
    row.name:SetText(text[2])
    row.says = UI.Line(row, "GameFontHighlightSmall", 158, -8, 104)
    row.place = UI.Drop(row, WIDE - FROM - 134, -4, 134, Elv.PLACES, function() return Elv.Place(text[1]) end, function(place) Elv.Put(text[1], place) end, 20)
    part.rows[index] = row
  end

  -- the whole line, because its list is only there with ElvUI
  part.place = part.rows[1]
  part.foot = UI.Label(frame, "GameFontHighlightSmall", FROM, -92 - #Elv.TEXTS * LINE - 8, WIDE - FROM)
  MooSkin.Ink(part.foot, "soft")
end

local SAYS = {
  on = "Everything of this addon works next to it: the bank and the vendor open in one window and not in two, Moo Chat can take the place of its chat, and all of our windows keep their letters.",
  off = "It's installed, but the game doesn't load it right now.",
  none = "ElvUI gives you other action bars, frames, bags and a chat, and hundreds of settings for them.\n\nIt belongs to its own makers, so it isn't in this addon. But it's free, and once it's there you switch it on and off here.",
}

local function Refresh()
  local state, version = Elv.State()

  part.title:SetText("ElvUI")
  part.state:SetText(state == "on" and (version and BN.Speak("%s is on", version) or "It's on") or state == "off" and "It's switched off" or "It isn't installed")
  MooSkin.Ink(part.state, state == "on" and "good" or state == "off" and "warn" or "soft")
  part.about:SetText(SAYS[state])
  part.switch:Words(state == "on" and "Switch it off" or state == "off" and "Switch it on" or "How to get it")
  -- gold is for the next step, and that's never to switch it off
  part.switch:Look(state == "on" and "quiet" or "main")
  UI.Show(part.settings, state == "on")
  part.frames:Set(BN.opt.elvframes)
  part.good:Usable(state == "on")

  for index, row in ipairs(part.rows) do
    local says = Elv.Says(Elv.TEXTS[index])

    row.says:SetText(says == "..." and "not known yet" or says)
    MooSkin.Ink(row.says, says == "..." and "faint" or "ink")
    row.place:Refresh()
    UI.Show(row.place, state == "on")
  end

  part.foot:SetText(state == "on" and "In ElvUI's settings they're in the lists for its texts, too: their names begin with BN." or "They work as soon as ElvUI is on.")
end

BN.Page({ name = "elv", title = "ElvUI", plain = "bars and frames", moo = 21, tip = "ElvUI next to Bull Necessities by Moophisto: a switch for it, your Torment, Soul Ashes, the lockout and more as texts for its bars, and the Torment of other players on its frames.",
  build = Build, refresh = Refresh, parts = function() return part end })

BN.Start(function()
  BN.Every(1, function()
    if BN.PageOpen("elv") then
      BN.Changed()
    end
  end)
end)
