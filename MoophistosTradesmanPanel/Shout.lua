-- "Send to /world": an ad in the server's world chat for what you offer or look for. One click, one line, and the button's tooltip shows it before. Between two of them there's a pause, because
-- nobody wants to read the same thing every minute, and Ebonhold doesn't allow spam. In the world chat everybody has to write in English, and an offer for things from the shop needs its exact
-- price.

local _, TP = ...

local ceil, floor, max = math.ceil, math.floor, math.max
local format, gsub, lower, match, sub = string.format, string.gsub, string.lower, string.match, string.sub

local BYTES = 255                       -- so long can a line in the chat be
local PAUSE, SAME = 30, 180             -- seconds until your next ad, and until the same one again
local END = " (via Moophisto's Tradesman Panel)"

local said = {}                         -- kind and place of an offer -> when it was said
local last = -999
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

local function Gold(number)
  return TP.Number(number) .. "g"
end

-- the game's own link for a thing, so that everybody can look at it. Without one its name.
local function Thing(key)
  local link = not match(key, ":%-?[1-9]%d*$") and select(2, GetItemInfo(TP.Id(key)))

  return type(link) == "string" and link or format("[%s]", (TP.PeerName({ key = key })))
end

local function InShop(key)
  for _, good in ipairs(TP.Goods()) do
    if good.item == TP.Id(key) then
      return true
    end
  end

  return false
end

-- The line for one of your posts. kind: "service", "dp", "want" or "item". Nil and why not when it can't go out like that.
function TP.ShoutLine(kind, one)
  local text, more

  if kind == "service" then
    text, more = (match(lower(one.text), "^wt[sb]%A") and "" or "WTS ") .. one.text, one.gold > 0 and Gold(one.gold) .. (one.each and " a slot" or "") or "ask me for the price"
  elseif kind == "dp" then
    if one.amount < 1 then
      return nil, "There are no DP left in this offer. Change it first."
    end

    text, more = format("WTS %s DP", TP.Number(one.amount)), format("%s for each, %s for all of them. You pick from Ebonhold's shop, and you pay when we trade", Gold(one.price),
      Gold(one.amount * one.price))
  elseif kind == "want" then
    text, more = format("WTB from the DP shop: %s (%s DP)", TP.NameGoods(one.items, 4), TP.Number(one.dp)), one.price > 0 and format("I pay %s", Gold(one.dp * one.price)) or
      "tell me your price"
  else
    if not one.want and one.gold == 0 and InShop(one.key) then
      return nil, "That's from the shop, and for those Ebonhold wants to see the exact price in public. Put one into your post first."
    end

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

-- seconds until this one can be said, 0 when it's now
function TP.ShoutWait(kind, one)
  return max(0, last + PAUSE - GetTime(), (said[Key(kind, one)] or -999) + SAME - GetTime())
end

-- says it. Returns whether that has worked.
function TP.Shout(kind, one)
  local line, why = TP.ShoutLine(kind, one)
  local number = World()

  if TP.ShoutWait(kind, one) > 0 then
    return false
  elseif not line then
    TP.Tell(why, true)
    return false
  elseif not number then
    TP.Tell("You aren't in the world chat. Type /join World, and try again.", true)
    return false
  end

  SendChatMessage(line, "CHANNEL", nil, number)
  last, said[Key(kind, one)] = GetTime(), GetTime()
  TP.Tell("Sent to the world chat. So that nobody takes it for spam, the same one can go out again in three minutes.")

  return true
end

-- what's written on the button
local function Label(wait)
  return wait <= 0 and "Send to /world" or format("Again in %d:%02d", floor(ceil(wait) / 60), ceil(wait) % 60)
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
      button:SetText(Label(wait))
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
        GameTooltip:SetText("Send to /world")
        GameTooltip:AddLine(line or why, 1, 1, 1, 1)
        GameTooltip:AddLine("One click sends this line to the world chat, once. The same one can go out again after three minutes, because Ebonhold doesn't allow spam.", 0.75, 0.72, 0.7, 1)
        GameTooltip:Show()
      end
    end)
    button:HookScript("OnLeave", function() GameTooltip:Hide() end)
  end

  if button.shout then
    local wait = TP.ShoutWait(kind, one)

    button:SetText(Label(wait))
    TP.UI.Enable(button, wait <= 0)

    if wait > 0 then
      buttons[button] = true
      clock:Show()
    end
  end
end
