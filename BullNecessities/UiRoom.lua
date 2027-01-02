-- MooUI: room for the chat. Many have a big chat in a lower corner, and then the bars and the health bar lie on it (Moophisto's own layout, December 31). One click looks where the chat is and how big, and moves
-- what's in its way: the bars stand next to it, your health bar and your target's come closer together, and what still doesn't fit goes a bit up. Whatever isn't in its way stays where it is.

local _, BN = ...

local My = BN.MooUI
local floor, max, min = math.floor, math.max, math.min

local EDGE, APART = 8, 4                -- room next to the chat, and between two pieces
local SPLIT = 10                        -- between the bars that stand next to each other, and between the two health bars
local OVER = { player = 38, target = 38, focus = 32 }           -- names and effects stand above their frames
local ROW = { "bar1", "bar2", "xp", "line", "bar3", "petbar", "stance" }
local EYES = { "player", "target", "targetcast", "effects", "procs", "focus", "focuscast", "pet", "tot", "cast", "swing", "points" }
local OTHERS = { "party", "menu" }
local HAIR = 3                          -- so little of one thing on another isn't worth a word

-- how far a piece reaches, counted from the middle of the screen: left, low, right, up
local function Around(id)
  local x, y, width, height = My.Where(id, My.At(id), My.Screen())
  local over = (OVER[id] or 0) * (My.At(id).size or 100) / 100

  return { x - width / 2, y - height / 2, x + width / 2, y + height / 2 + over, over = over }
end

local function Meet(a, b, room)
  room = room or 0

  return a[1] < b[3] + room and b[1] < a[3] + room and a[2] < b[4] + room and b[2] < a[4] + room
end

-- where a frame that isn't one of MooUI's is, in the same numbers, with some room around it
local function Lies(frame, side, below, above)
  local k = frame:GetEffectiveScale() / My.Root():GetEffectiveScale()
  local x, y = My.Root():GetCenter()

  return { (frame:GetLeft() - side) * k - x, (frame:GetBottom() - below) * k - y, (frame:GetRight() + side) * k - x, (frame:GetTop() + above) * k - y }
end

-- Where the chat is: Moo Chat's small window with its emotes, or the game's own with its tabs and the line to write in. nil when there's none. The second one is the button that's left of the emotes when they're folded up.
function My.ChatRegion()
  local moo, game = BN.ChatWindow(), _G.ChatFrame1
  local frame = moo or game and game:IsVisible() and game or nil

  if not frame or not frame:GetLeft() then
    return nil
  end

  local chat = Lies(frame, moo and 0 or 4, moo and 0 or 30, moo and 0 or 24)
  local emotes = moo and moo.emotes:IsVisible() and moo.emotes:GetLeft() and Lies(moo.emotes, 0, 0, 0) or nil

  if emotes and emotes[4] - emotes[2] > 60 then
    chat, emotes = { min(chat[1], emotes[1]), min(chat[2], emotes[2]), max(chat[3], emotes[3]), max(chat[4], emotes[4]) }, nil
  end

  return chat, emotes
end

local function There(id)
  return My.Frame(id) and not My.At(id).off
end

-- Everything that's switched on, also what only comes with a target or in a fight, for Moo Chat's first place: left, low, right, up, counted from the lower left corner of the screen, in the units of a frame
function My.Taken(frame)
  local wide, high = My.Screen()
  local k = My.Root():GetEffectiveScale() / frame:GetEffectiveScale()
  local list = {}

  for _, ids in ipairs({ ROW, EYES, OTHERS, My.Own.Names() }) do
    for _, id in ipairs(ids) do
      if There(id) and not My.At(id).fade then
        local at = Around(id)

        list[#list + 1] = { (at[1] + wide / 2) * k, (at[2] + high / 2) * k, (at[3] + wide / 2) * k, (at[4] + high / 2) * k }
      end
    end
  end

  return list
end

-- does anything lie on it that isn't hidden until the mouse is there?
function My.InTheWay()
  local chat = My.Built() and My.ChatRegion()

  for _, list in ipairs(chat and { ROW, EYES, OTHERS } or {}) do
    for _, id in ipairs(list) do
      if There(id) and not My.At(id).fade and Meet(Around(id), chat, -HAIR) then
        return true
      end
    end
  end

  return false
end

-- Does it. Returns whether anything has changed.
function My.MakeRoom()
  if InCombatLockdown() then
    BN.Say("Not in a fight. The game doesn't let anybody move these things then.")

    return false
  elseif not My.Built() then
    BN.OpenPage("mooui")

    return false
  end

  local chat, emotes = My.ChatRegion()

  if not chat then
    BN.Say("Open your chat first, and put it where you want to have it.")

    return false
  elseif not My.InTheWay() then
    BN.Say("Nothing of MooUI lies on your chat.")

    return false
  end

  -- With a chat at the right everything is the other way around: then x is counted from the right to the left.
  local wide, high = My.Screen()
  local way = chat[1] + chat[3] > 0 and -1 or 1
  local from = max(-wide / 2, way == 1 and chat[3] or -chat[1]) + EDGE
  local till = wide / 2 - APART
  local placed, new = { chat, emotes }, {}

  local function Size(id)
    local _, _, width, height = My.Where(id, My.At(id), wide, high)

    return width, height
  end

  local function Put(id, x, y)
    local width, height = Size(id)

    new[id] = { way * x, y }
    placed[#placed + 1] = { way * x - width / 2, y - height / 2, way * x + width / 2, y + height / 2 + Around(id).over }
  end

  -- The bars: all that stand at the lower edge begin next to the chat, the third one beside the others, or above them when there's no room
  local moves = false

  for _, id in ipairs(ROW) do
    local at = There(id) and Around(id)

    moves = moves or at and at[2] < 200 - high / 2 and Meet(at, chat, EDGE) or false
  end

  if moves then
    local first = Size("bar1")
    local lift, right = 0, from + first + SPLIT

    if from + first > till then
      BN.Say("Your chat is too wide for that. Make it narrower, and try it again.")

      return false
    end

    for _, id in ipairs(ROW) do
      local at = There(id) and Around(id)

      if at and at[2] < 200 - high / 2 then
        local width, height = Size(id)
        local y = (at[2] + at[4]) / 2 + lift

        if id == "bar3" and right + width > till then
          -- no room beside them: above the second one, and what stands there goes up as well
          local under = There("bar2") and "bar2" or "bar1"

          y = new[under][2] + select(2, Size(under)) / 2 + APART + height / 2
          lift = height + APART
          Put(id, from + width / 2, y)
        elseif id == "bar3" then
          Put(id, right + width / 2, y)
        elseif id == "line" and from + width > till then
          -- the longest one of all gets smaller letters
          My.At(id).size = max(50, floor((My.At(id).size or 100) * (till - from) / width))
          Put(id, from + Size(id) / 2, y)
        elseif id == "stance" then
          local beside = There("petbar") and new.petbar and from + Size("petbar") + SPLIT or from
          local fits = beside + width <= till

          Put(id, (fits and beside or from) + width / 2, y + (fits and 0 or height + APART))
        else
          Put(id, from + width / 2, y)
        end
      elseif at then
        placed[#placed + 1] = at
      end
    end
  else
    for _, id in ipairs(ROW) do
      placed[#placed + 1] = There(id) and Around(id) or nil
    end
  end

  -- What you look at in a fight. The two health bars come closer to each other as far as that goes, and only then all of it goes a bit to the side.
  local far = 0
  local near, other = Around("player"), Around("target")
  local begin = emotes and max(from, (way == 1 and emotes[3] or -emotes[1]) + EDGE) or from

  for _, id in ipairs({ "player", "procs", "target", "pet" }) do
    local at = There(id) and Around(id)

    -- a pet counts when it's below your health bar. One beside it finds another place, see below.
    if at and not (id == "pet" and at[1] < near[1] - 1) and at[2] < chat[4] + APART then
      far = max(far, begin - (way == 1 and at[1] or -at[3]))
    end
  end

  local closer = max(0, min(far, (other[1] - near[3] - SPLIT) / 2))
  local aside = far - closer
  local eyes = {}

  for _, list in ipairs({ EYES, OTHERS }) do
    for _, id in ipairs(list) do
      if There(id) then
        local at = Around(id)

        eyes[#eyes + 1] = { id = id, x = (at[1] + at[3]) / 2, y = (at[2] + at[4] - at.over) / 2, low = at[2], place = #eyes, eye = list == EYES }
      end
    end
  end

  -- from the lowest one up, so that whatever has to go up finds its place above those that are there already
  table.sort(eyes, function(a, b)
    if a.eye ~= b.eye then
      return a.eye
    elseif math.abs(a.low - b.low) > 0.5 then
      return a.low < b.low
    end

    return a.place < b.place
  end)

  for _, one in ipairs(eyes) do
    local width, height = Size(one.id)
    local over = Around(one.id).over
    local x, y = one.x, one.y

    if one.eye and far > 0 then
      -- a pet beside your health bar goes below it, because the chat is there now
      if one.id == "pet" and x + width / 2 < near[1] and way == 1 then
        x, y = near[1] + width / 2, near[2] - APART - height / 2
      end

      x = x + way * aside + (x < -1 and closer or x > 1 and -closer or 0)
    end

    x = max(width / 2 - wide / 2, min(wide / 2 - width / 2, x))

    local moved = math.abs(x - one.x) > 0.5 or math.abs(y - one.y) > 0.5
    local up = y

    -- as long as it lies on something
    for _ = 1, 40 do
      local hit

      for _, other in ipairs(placed) do
        if Meet({ x - width / 2, up - height / 2, x + width / 2, up + height / 2 + over }, other) then
          hit = other
        end
      end

      if not hit then
        break
      end

      up = hit[4] + APART + height / 2
    end

    if up + height / 2 + over > high / 2 then
      up = y
    end

    if moved or up ~= y then
      new[one.id] = { x, up }
    end

    placed[#placed + 1] = { x - width / 2, up - height / 2, x + width / 2, up + height / 2 + over }
  end

  for id, at in pairs(new) do
    My.To(id, at[1], at[2])
    My.Put(id)
  end

  return true
end
