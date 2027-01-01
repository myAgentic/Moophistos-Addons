-- "Send to /world": an ad in the server's world chat for what you offer or look for. One click, one line, and the button's tooltip shows it before. Between two of them there's a pause, because
-- nobody wants to read the same thing every minute, and Ebonhold doesn't allow spam. In the world chat everybody has to write in English. For things from the shop this line is what makes an
-- offer public, with its exact price, see Public.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local ceil, floor, max = math.ceil, math.floor, math.max
local format, gsub, lower, match, sub = string.format, string.gsub, string.lower, string.match, string.sub

local BYTES = 240                       -- so long can a line in the chat be. The game takes 255, but Ebonhold's world chat only let 244 through.
local PAUSE, SAME = 30, 180             -- seconds until your next ad, and until the same one again
local END = " (via Moophisto's Tradesman Panel)"

local said = {}                         -- kind and place of an offer -> { at, line }: when it was said last, and how
local last = -999
local newest                            -- kind and place of the last one
local buttons = {}                      -- those that count down: button -> true

-- the number of the world chat that you're in, or nil
local function World()
  local list, number = { GetChannelList() }, nil

  for index = 1, #list - 1 do
    local name = type(list[index]) == "number" and type(list[index + 1]) == "string" and lower(list[index + 1])

    -- there's one for each language, and these lines are in English
    if name and (name == "world" or name == "world-en" or name == "worlden") then
      return list[index]
    elseif name and match(name, "^world%-?%a%a?$") then
      number = number or list[index]
    end
  end

  return number
end

-- where an offer for things from the shop becomes public: the world chat, or without that the trade chat. The number and the name of it, or nil.
local function Public()
  local number = World()

  if number then
    return number, "world chat"
  end

  local list = { GetChannelList() }

  for index = 1, #list - 1 do
    local name = type(list[index]) == "number" and type(list[index + 1]) == "string" and lower(list[index + 1])

    if name and (match(name, "^trade") or match(name, "^handel") or match(name, "^commerce") or match(name, "^comercio")) then
      return list[index], "trade chat"
    end
  end
end

local function Gold(number)
  return TP.Number(number) .. "g"
end

-- the game's own link for a thing, so that everybody can look at it. Without one its name.
local function Thing(key)
  local link = not match(key, ":%-?[1-9]%d*$") and select(2, GetItemInfo(TP.Id(key)))

  return type(link) == "string" and link or format("[%s]", (TP.PeerName({ key = key })))
end

-- The line for one of your posts. kind: "service", "dp", "want", "item" or "vees". Nil and why not when it can't go out like that.
function TP.ShoutLine(kind, one)
  local text, more

  if kind == "vees" then
    local line = TP.VeesLine(one, BYTES)

    if not line then
      return nil, "You don't offer any affixes. Tick at least one of them first."
    end

    return #line + #END <= BYTES and line .. END or line
  elseif TP.AboutShop(one) and not TP.IsExact(one) then
    return nil, "That's about things from the shop, and for those Ebonhold's rules want the exact price in public. Put one in first."
  elseif kind == "service" and one.run and one.run.look then
    return nil, "A request for a run only goes on the list."
  elseif kind == "service" then
    text = (match(lower(one.text), "^wt[sb]%A") and "" or "WTS ") .. one.text
    more = one.dp and format("paid with things from Ebonhold's shop worth exactly %s DP%s", TP.Number(one.dp), one.each and " a slot" or "") or one.gold > 0 and Gold(one.gold) ..
      (one.each and " a slot" or "") or "ask me for the price"
  elseif kind == "dp" then
    if one.amount < 1 then
      return nil, "There are no DP left in this offer. Change it first."
    end

    -- the exact price for whatever somebody picks, also as two examples
    text = format("WTS items from Ebonhold's shop, you pick, up to %s DP", TP.Number(one.amount))
    more = format("%s for each DP%s, %s for all %s. You pay when we trade", Gold(one.price), one.amount > 10 and format(", so %s for a 10 DP item", Gold(10 * one.price)) or "",
      Gold(one.amount * one.price), TP.Number(one.amount))
  elseif kind == "want" then
    text, more = format("WTB from Ebonhold's shop: %s (%s DP)", TP.NameGoods(one.items, 4), TP.Number(one.dp)), format("I pay %s, that's %s for each DP", Gold(one.dp * one.price), Gold(one.price))
  else
    text = format("%s %s%s", one.want and "WTB" or "WTS", one.count > 1 and TP.Number(one.count) .. "x " or "", Thing(one.key))
    more = (one.gold > 0 and (one.want and "I pay " or "") .. Gold(one.gold) .. (one.count > 1 and " each" or "") or one.want and "tell me your price" or "make me an offer") ..
      ((one.text or "") ~= "" and ", " .. one.text or "")
  end

  text = format("%s - %s. Whisper me!", text, (gsub(more, "%.$", "")))

  -- a note can be in any language and as long as it wants, but a line can't
  if #text > BYTES then
    text = sub(text, 1, BYTES - 3)
    text = gsub(text, "[\192-\255][\128-\191]*$", "") .. "..."
  end

  return #text + #END <= BYTES and text .. END or text
end

local function Key(kind, one)
  return kind .. (one.place or "")
end

-- can a post like this one be said right now? Returns that, or false and why not.
function TP.CanShout(kind, one)
  local line, why = TP.ShoutLine(kind, one)

  if not line then
    return false, why
  elseif not World() and not (TP.AboutShop(one) and Public()) then
    return false, "You aren't in the world chat. Type /join World, and try again."
  end

  return true
end

-- seconds until this one can be said, 0 when it's now. The same words once more take longer than new ones.
function TP.ShoutWait(kind, one)
  local before = said[Key(kind, one)]

  -- the one with the affixes has other names in it each time, and it's the same offer all the same
  return max(0, last + PAUSE - GetTime(), before and (kind == "vees" or before.line == TP.ShoutLine(kind, one)) and before.at + SAME - GetTime() or 0)
end

-- says it. Returns whether that has worked.
function TP.Shout(kind, one)
  local line = TP.ShoutLine(kind, one)
  local ok, why = TP.CanShout(kind, one)
  local number, where = World(), "world chat"

  if not number and TP.AboutShop(one) then
    number, where = Public()
  end

  if TP.ShoutWait(kind, one) > 0 then
    return false
  elseif not ok then
    TP.Tell(why, true)
    return false
  end

  SendChatMessage(line, "CHANNEL", nil, number)
  last, newest = GetTime(), Key(kind, one)
  said[newest] = { at = last, line = line }

  if kind == "vees" then
    TP.VeesSaid((select(2, TP.VeesLine(one, BYTES))))
  end

  TP.Await(kind, one, line, where)

  return true
end

-- the server hasn't taken the last one, so that can go out again as soon as anything can
function TP.ShoutAgain()
  if newest then
    said[newest] = nil
  end
end

-- What's written on the button. As long as a post about the shop hasn't been said, that's what puts it on the list.
local function Label(wait, one)
  return wait > 0 and format("Again in %d:%02d", floor(ceil(wait) / 60), ceil(wait) % 60) or one and not TP.IsPublic(one) and "Say it in /world" or "Send to /world"
end

local clock = CreateFrame("Frame")
local since = 0

clock:Hide()
clock:SetScript("OnUpdate", function(self, elapsed)
  since = since + elapsed

  if since < 0.25 then
    return
  end

  local busy = false

  since = 0

  for button in pairs(buttons) do
    local shout = button.shout
    local wait = shout and TP.ShoutWait(shout[1], shout[2]) or 0

    if shout and button:IsVisible() then
      button:SetText(Label(wait, shout[2]))
      TP.UI.Enable(button, wait <= 0)
    end

    busy = busy or wait > 0
    buttons[button] = wait > 0 and true or nil
  end

  if not busy then
    self:Hide()
  end
end)

-- Makes a button the one that sends this post, as long as the page shows it. Call it whenever the page draws itself, also without a post when the button does something else now.
function TP.DressShout(button, kind, one)
  button.shout = kind and { kind, one } or nil

  if not button.shouts then
    button.shouts = true

    -- what will be said, before anybody clicks
    if button.SetMotionScriptsWhileDisabled then
      button:SetMotionScriptsWhileDisabled(true)
    end

    button:HookScript("OnEnter", function(self)
      if self.shout then
        local line, why = TP.ShoutLine(self.shout[1], self.shout[2])

        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local public = TP.IsPublic(self.shout[2])

        GameTooltip:SetText(public and "Send to /world" or "Say it in /world")
        GameTooltip:AddLine(line or why, 1, 1, 1, 1)
        GameTooltip:AddLine(public and "One click sends this line to the world chat, once. The same one can go out again after three minutes, because Ebonhold doesn't allow spam." or
          "One click sends this line to the world chat, and then your post is on the list. Ebonhold's rules want things from the shop to be offered in public, with their exact price.", 0.75, 0.72, 0.7, 1)
        GameTooltip:Show()
      end
    end)
    button:HookScript("OnLeave", function() GameTooltip:Hide() end)
  end

  if button.shout then
    local wait = TP.ShoutWait(kind, one)

    button:SetText(Label(wait, one))
    TP.UI.Enable(button, wait <= 0)

    if wait > 0 then
      buttons[button] = true
      clock:Show()
    end
  end
end
