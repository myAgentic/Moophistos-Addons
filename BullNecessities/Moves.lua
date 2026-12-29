-- What a figure in the Cowsino can do on a click or with a word like /dance: how it stands, how it looks, and for how long. The pictures are in Doll.lua.

local _, BN = ...

local Emote = {}

BN.Emote = Emote

-- name -> { what the button says, how it stands, how it feels, seconds, what it says }. No seconds: until it does something else.
Emote.LIST = {
  wave = { "Wave", "wave", "good", 3 },
  cheer = { "Cheer", "cheer", "win", 3.5 },
  dance = { "Dance", "dance", "laugh" },
  laugh = { "Laugh", "laugh", "laugh", 4 },
  cry = { "Cry", "cry", "cry", 5 },
  rage = { "Rage", "rage", "rage", 4 },
  flex = { "Flex", "flex", "good", 4 },
  clap = { "Clap", "clap", "win", 3.5 },
  love = { "Love", "clap", "love", 4 },
  think = { "Think", "idle", "think", 5 },
  bow = { "Bow", "bow", "good", 3.2 },
  sit = { "Sit", "sit", false },
  sleep = { "Sleep", "sleep", "sleep" },
  moo = { "Moo!", "cheer", "laugh", 2, "Mooo!" },
}
-- the order of the buttons
Emote.ORDER = { "wave", "cheer", "dance", "laugh", "clap", "flex", "love", "think", "bow", "cry", "rage", "sit", "sleep", "moo" }

-- a figure does it. quiet: without what it says
function Emote.Do(doll, which)
  local one = Emote.LIST[which]

  if not one then
    return
  end

  doll:Do(one[2], one[4])

  if one[3] then
    doll:Feel(one[3], one[4])
  else
    doll:Feel(nil)
  end
end

-- "/dance" -> "dance", or nil
function Emote.Word(text)
  local word = string.lower(string.match(text or "", "^/(%a+)%s*$") or "")

  return Emote.LIST[word] and word or nil
end
