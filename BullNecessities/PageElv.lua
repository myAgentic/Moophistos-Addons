-- The page ElvUI: whether it's there, a switch for it, and what this addon adds to it: texts for its bars, and Torment and prestige on its frames. See Elv.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Elv = BN.UI, BN.Elvui

local WIDE = BN.WIDE
local LEFT = 236                        -- how wide the box at the left is
local FROM = LEFT + 14
local LINE = 27
local ADDRESS = "https://github.com/RosemyneH/ElvUI_Ebonhold"

-- one click for whoever doesn't want to think about it
local GOOD = { { "BN Torment", "RightChatDataPanel.left" }, { "BN Ashes", "RightChatDataPanel.middle" }, { "BN Lockout", "RightChatDataPanel.right" } }

local part = {}

local function Ask(on)
  UI.Ask(on and "Switch ElvUI on?" or "Switch ElvUI off?", "The game loads its interface again for that. It takes a few seconds, and nothing gets lost.", on and "Yes, switch it on" or "Yes, switch it off", function() Elv.Switch(on) end, "Not now")
end

local function Build(frame)
  local box = UI.Box(frame, 0, 0, LEFT, BN.HIGH)

  UI.Moo(box, 21, 12, -12, 56)
  part.title = UI.Line(box, "GameFontNormalLarge", 78, -18, LEFT - 88)
  part.state = UI.Line(box, "GameFontHighlight", 78, -42, LEFT - 88)
  part.about = UI.Label(box, "GameFontHighlightSmall", 12, -82, LEFT - 24)
  part.switch = UI.Button(box, "", 12, -BN.HIGH + 70, LEFT - 24, function()
    local state = Elv.State()

    if state == "none" then
      UI.CodeBox("Where ElvUI is", "Easiest with EbonForge: look for ElvUI_Ebonhold in its list, and click Install. Or copy this address into your browser with Ctrl-C. Close the game first, because it only finds new addons when it starts.", ADDRESS)
    else
      Ask(state == "off")
    end
  end, "main", 26)
  part.settings = UI.Button(box, "ElvUI's own settings", 12, -BN.HIGH + 38, LEFT - 24, Elv.Settings, "plain", 24)

  part.adds = UI.Line(frame, "GameFontNormalLarge", FROM, -4, WIDE - FROM)
  part.adds:SetText("What Bull Necessities adds to it")
  part.frames = UI.Tick(frame, "Torment and prestige of players on its frames", FROM, -30, WIDE - FROM, function(on) BN.opt.elvframes = on end)
  UI.Tip(part.frames, "Torment and prestige of players on its frames", "On the frames of your target, your focus and your group. It's known of everybody who has said something in a chat since you're here, and of everybody with this addon.")
  UI.Line(frame, "GameFontNormal", FROM, -62, 200):SetText("Texts for its bars")
  part.good = UI.Button(frame, "Put the best three there", WIDE - 172, -57, 172, function()
    for _, one in ipairs(GOOD) do
      Elv.Put(one[1], one[2])
    end
  end, "quiet", 22)
  UI.Tip(part.good, "Put the best three there", "Your Torment, your Soul Ashes and the lockout go below the right chat. What stood there comes back when you take them away again.")
  part.rows = {}

  for index, text in ipairs(Elv.TEXTS) do
    local row = CreateFrame("Frame", nil, frame)

    row:SetPoint("TOPLEFT", FROM, -84 - (index - 1) * LINE)
    row:SetWidth(WIDE - FROM)
    row:SetHeight(LINE - 3)
    UI.Fill(row, 0.1, 0.078, 0.13, index % 2 == 1 and 0.75 or 0.45)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -6, 146)
    row.name:SetText(text[2])
    row.says = UI.Line(row, "GameFontHighlightSmall", 156, -6, 106)
    row.says:SetTextColor(1, 0.83, 0.45)
    row.place = UI.Drop(row, WIDE - FROM - 134, -2, 132, Elv.PLACES, function() return Elv.Place(text[1]) end, function(place) Elv.Put(text[1], place) end, 20)
    part.rows[index] = row
  end

  part.place = part.rows[1].place
  part.foot = UI.Label(frame, "GameFontHighlightSmall", FROM, -84 - #Elv.TEXTS * LINE - 8, WIDE - FROM)
  part.foot:SetTextColor(0.72, 0.67, 0.74)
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
  part.state:SetTextColor(state == "on" and 0.56 or 0.98, state == "on" and 0.88 or 0.62, state == "on" and 0.6 or 0.36)
  part.about:SetText(SAYS[state])
  part.switch:Words(state == "on" and "Switch it off" or state == "off" and "Switch it on" or "How to get it")
  UI.Show(part.settings, state == "on")
  part.frames:Set(BN.opt.elvframes)
  part.good:Usable(state == "on")

  for index, row in ipairs(part.rows) do
    row.says:SetText(Elv.Says(Elv.TEXTS[index]))
    row.place:Refresh()
    row.place:Usable(state == "on")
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
