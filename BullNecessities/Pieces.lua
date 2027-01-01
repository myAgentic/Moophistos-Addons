-- Long texts in several messages: where they're cut, and how many it takes. For Moo Chat and for what's said in the Cowsino.

local _, BN = ...

local find, gsub, sub = string.find, string.gsub, string.sub

local LONG = 240                        -- letters that fit into one message. The game takes 255, but Ebonhold's world chat only let 244 through.

local Pieces = {}

BN.Pieces = Pieces

-- what has to stay in one piece: links, codes like {echo:200523:2} or {star}, a letter that takes several bytes, and "||", which is how the game writes one stroke
local WHOLE = { "^||", "^|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", "^|H.-|h.-|h", "^{%a+[%d:]*}", "^%[%u%l+: [^%[%]]- #%w+%]", "^%[Moo: [^%[%]|#]+%]", "^%[Map: [^%[%]|#]+%]", "^[\192-\255][\128-\191]*" }

-- Cuts a text that's too long for one message, between two words. Only a word that doesn't fit into a message of its own is cut itself.
-- long: a shorter message, for a place with less room
local function Cut(text, long)
  local list = {}

  long = long or LONG
  text = strtrim(text)

  while #text > long do
    local at, space, gap = 1, nil, nil  -- where it is, the last space, and the last place between two letters

    while at <= long + 1 do
      local to

      if sub(text, at, at) == " " then
        space = at
      elseif find(text, "^[|{%[\192-\255]", at) then
        for _, whole in ipairs(WHOLE) do
          to = to or select(2, find(text, whole, at))
        end
      end

      gap = at > 1 and at or gap
      at = (to or at) + 1
    end

    local cut = space or gap or long + 1

    list[#list + 1] = strtrim(sub(text, 1, cut - 1))
    text = strtrim(sub(text, cut))
  end

  if text ~= "" then
    list[#list + 1] = text
  end

  return list
end

Pieces.Cut = Cut

-- how many messages it takes, and how many letters are in the last one. The game counts a link with the whole code behind it.
function Pieces.Measure(text, long)
  text = strtrim((gsub(text or "", "\n", " ")))

  if #text <= (long or LONG) then
    return text ~= "" and 1 or 0, #text
  end

  local list = Cut(text, long)

  return #list, #list[#list]
end
