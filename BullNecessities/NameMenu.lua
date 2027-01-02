-- A right-click on a name in Moo Chat: what the game's own menu has for a name in its chat, and "Invite to the guild" (Moophisto's wish, January 1, 2027). It's a menu of our own. One more line in the
-- game's would make all of its menus ours in the eyes of the game, and then it blocks things in them, like setting the focus.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local lower = string.lower

local spot                              -- a point at the cursor, where the menu opens
local about                             -- { name, key, line, forget }: who the menu is about

local function Ignored(name)
  for index = 1, GetNumIgnores and GetNumIgnores() or 0 do
    if lower(GetIgnoreName(index) or "") == lower(name) then
      return true
    end
  end

  -- or with another character of the same player
  return BN.People.Blocked(name)
end

-- is he in your own guild already?
local function Mate(name)
  local player = BN.Folk.Of(name, "guild")

  return player and player.kind == "guild" or false
end

local DO = {
  whisper = function(one) BN.OpenTalk(one.key or one.name, true) end,
  invite = function(one) BN.InvitePerson(one.name, one.key) end,
  recruit = function(one) GuildInvite(one.name) end,
  -- only the game itself may do that, with the button that lies on this line, see UI.Cover. During a fight that can't get there.
  target = function() BN.Say("The game doesn't let addons change your target during a fight.") end,
  ignore = function(one) AddIgnore(one.name) end,
  unignore = function(one)
    if BN.People.Blocked(one.name) then
      BN.People.Unblock(one.name)
    else
      DelIgnore(one.name)
    end
  end,
  lookup = function(one) BN.Lookup.Toggle(one.name) end,
  report = function(one)
    local dialog = StaticPopup_Show("CONFIRM_REPORT_SPAM_CHAT", one.name)

    if dialog then
      dialog.data = one.line
    end
  end,
  forget = function(one) one.forget() end,
}

-- name: the character. key: his talk, where the answer to an invitation stands, or nil. line: the game's number of the line that the name is in, or nil. forget: deletes the talk, or nil.
function BN.NameMenu(parent, name, key, line, forget)
  if not name or name == "" or lower(name) == lower(BN.name) then
    return
  end

  -- an old line has the character that he had then
  name = BN.People.Where(name) or name
  about = { name = name, key = key, line = line, forget = forget }

  local list = { { "", UI.GOLD .. name .. "|r" }, { "whisper", "Whisper" }, { "invite", "Invite to the group" } }

  if CanGuildInvite and CanGuildInvite() and not Mate(name) then
    list[#list + 1] = { "recruit", "Invite to the guild" }
  end

  list[#list + 1] = { "target", "Target", nil, nil, "/targetexact " .. name }
  list[#list + 1] = Ignored(name) and { "unignore", "Stop ignoring" } or { "ignore", "Ignore" }

  -- only for testers with a pass
  if BN.Lookup.May() then
    list[#list + 1] = { "lookup", "Look up" }
  end

  if line and CanComplainChat and CanComplainChat(line) and StaticPopupDialogs.CONFIRM_REPORT_SPAM_CHAT then
    list[#list + 1] = { "report", "Report spam" }
  end

  if forget then
    list[#list + 1] = { "forget", "Delete this talk" }
  end

  list[#list + 1] = { "", "Cancel" }

  if not spot then
    spot = CreateFrame("Frame", nil, UIParent)
    spot:SetWidth(1)
    spot:SetHeight(1)
    spot.set = function(what)
      if DO[what] then
        DO[what](about)
      end
    end
  end

  -- as big as the window that the click was in
  spot:SetParent(parent)
  spot:ClearAllPoints()

  local x, y = GetCursorPosition()
  local scale = spot:GetEffectiveScale()

  spot:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
  spot:Show()
  UI.Menu(spot, list, nil, 130)
end
