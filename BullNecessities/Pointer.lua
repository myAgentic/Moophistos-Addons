-- The pointer: one small strip that says what comes next, and Moophisto points to it. It's all that you need while you play. It can be moved
-- anywhere, made smaller, or hidden without switching anything off. Who points is in Figure.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local atan2, ceil, floor, max, min = math.atan2, math.ceil, math.floor, math.max, math.min
local find, format, gsub = string.find, string.format, string.gsub

local WIDE, HIGH, SMALL, LOW = 300, 48, 230, 40
local ROW, NOTE = 26, 14                -- what a row of buttons and a third line add to its height
local FRESH = 0.5                       -- seconds until a button with a new word takes a click, so that a double click doesn't hit what comes after
local PUSH = 9                          -- so much higher the small one is with a button in it
local CROSS = 18                        -- the cross that stops and closes
local ROUND, THICK = 8, 0.92            -- the corners of all of it, and how solid its ground is over the game
local STEP = 0.03                       -- seconds between two turns of the hand
local CHEER = 2.6                       -- and how long the thumb stays up
-- Big and small: where the point is that he turns around, his size as Figure.lua wants it, where the words begin, and how far he reaches to the left of the strip,
-- above it and below it
local FITS = {
  mini = { { -22, -44, 40, 66, 100, 60, 30 }, { -14, -36, 30, 50, 74, 43, 24 } },
  head = { { -36, -25, 200, 66, 136, 76, 78 }, { -26, -20, 148, 49, 100, 54, 56 } },
  hand = { { 14, -24, 96, 66, 36, 26, 26 }, { 12, -20, 74, 50, 26, 18, 18 } },
  horns = { { 20, -24, 84, 68, 24, 20, 20 }, { 17, -20, 66, 55, 18, 15, 15 } },
  arrow = { { 24, -24, 66, 62, 11, 11, 11 }, { 20, -20, 54, 50, 9, 9, 9 } },
}
local THERE = { seen = 9, learned = 20, area = 60, crowd = 45 }

local strip, soon, pin
local beside                            -- a smaller strip that hangs on the pointer, for what there is to do besides
local guide, sign                       -- who points, and the picture that's there instead when the hand alone has nothing to point at
local since = 0
local view                              -- what it shows
local extra                             -- and what's on the small one next to it, while he leads you
local mode
local closed = {}                       -- what somebody has closed with the cross, until something is started or the pointer is called back

-- Modes: "routes", "level", "farm", "portal", "nodes", "path", "zoo" or "lead". One at a time, because there's only one hand to point with.

function BN.Mode()
  return mode
end

local farewell = false                  -- has the first stop since the login said where the pointer goes?

-- what the chat says when something has been stopped
local function Farewell(open)
  local text = ""

  if open > 0 then
    text = format(" %s of the call board %s in your quest log.", BN.Plural(open, "contract"), open == 1 and "stays" or "stay")
  end

  if not farewell and not BN.opt.idle then
    farewell = true
    text = text .. " The pointer comes back with the next start, and the bull at the minimap opens the window."
  end

  if text ~= "" then
    BN.Say("Stopped." .. text)
  end
end

function BN.SetMode(name)
  local before, open = mode, BN.Routes.Run() and BN.Routes.Run().open or 0

  if mode ~= name then
    mode = name

    if name ~= "routes" then
      BN.Routes.End()
    end

    if name ~= "level" then
      BN.Level.End()
    end

    if name ~= "farm" then
      BN.Farm.End()
    end

    if name ~= "portal" then
      BN.Portals.End()
    end

    if name ~= "nodes" then
      BN.Nodes.Trip.End()
    end

    if name ~= "path" then
      BN.Path.End()
    end

    -- only hunters have that one
    if name ~= "zoo" and BN.Zoo then
      BN.Zoo.End()
    end

    if name ~= "lead" then
      BN.Lead.End()
    end
  end

  if BN.me then
    BN.me.mode = name
    BN.me.zone = name == "routes" and BN.Routes.Run() and BN.Routes.Run().zone.id or nil
  end

  if name then
    BN.CloseGuide()
    BN.opt.strip, BN.opt.begun, closed = true, true, {}
  elseif before then
    Farewell(before == "routes" and open or 0)
  end

  BN.Changed()
end

-- who points, and his line in FITS
local function Fits()
  local name = FITS[BN.opt.guide] and BN.opt.guide or "mini"

  return FITS[name][BN.opt.small and 2 or 1], name
end

-- how wide the strip is, and where its words begin
local function Room()
  local left = Fits()[4]

  return (BN.opt.small and SMALL or WIDE) + 10, left
end

-- What it says when nothing is on: what you could do here
local function Idle()
  local zone = BN.zone
  local count = zone and BN.Board() and BN.Routes.Count(zone) or nil
  local some = count and count.left > 0
  local route = some and { "Start the route", function() BN.Routes.Begin(zone) end, "Moo's Routes: Moophisto points from one contract to the next." } or nil

  -- only what's switched on
  if not BN.Switch.On("routes") or not BN.Switch.On("level") then
    local two = not BN.Switch.On("routes") and BN.Switch.On("level") and { "Start Moovelong", function() BN.Level.Begin() end, "Moovelong: one step after the other, up to level 80." } or
      BN.Switch.On("routes") and route or nil

    return { title = "Grazing", line = "Nothing is on, pick what you want to do", button = two, other = { "All modules", function() BN.OpenPage() end, "Opens the window." }, sign = "Head" }
  elseif UnitLevel("player") < 80 then
    return { title = "Grazing", line = some and BN.Plural(count.left, "call board contract") .. (count.left == 1 and " waits here" or " wait here") or "Nothing is on, pick what you want to do", button = {
      "Start leveling", function() BN.Level.Begin() end, "Moovelong: one step after the other, up to level 80." }, other = route or { "Show builds", function()
        BN.OpenPage("tomes") end, "By the Tomes: which Echoes, talents and gear you want." }, sign = "Head" }
  elseif some then
    return { title = BN.Speak("%s in %s", BN.Tongue(BN.Plural(count.left, "contract")), zone.name), line = format("at the call board, %s ashes", BN.Number(count.ashes)), button = route, sign = "Head" }
  end

  return { title = "Grazing", line = "Nothing at the call board for this zone", button = { "Best zones", function() BN.OpenPage("routes", "zones") end,
    "Shows which zones still bring ashes." }, other = { "Start Moovelong", function() BN.Level.Begin() end, "Fills the contract bonus, then the Violet Hold and your offering." }, sign =
    "Head" }
end

-- where you go: the dungeon finder at work, or what you've started
local function Way()
  if BN.Finder.On() then
    return BN.Level.Show() or BN.Finder.Show()
  elseif mode == "routes" then
    return BN.Routes.Show()
  elseif mode == "level" then
    return BN.Level.Show()
  elseif mode == "farm" then
    return BN.Farm.Show()
  elseif mode == "portal" then
    return BN.Portals.Show()
  elseif mode == "nodes" then
    return BN.Nodes.Trip.Show()
  elseif mode == "path" then
    return BN.Path.Show()
  elseif mode == "zoo" then
    return BN.Zoo and BN.Zoo.Show()
  elseif mode == "lead" then
    return BN.Lead.Show()
  end
end

-- What it says, whether that matters even when nothing is on, and what there is to do besides. The way always stays on the pointer: a choice of Echoes, orbs that are spent, a skill tree to buy
-- back and talent points for your build hang below it meanwhile. Without a way they're on the pointer themselves.
local function View()
  if mode and UnitIsDeadOrGhost("player") then
    return BN.DeadView(), true
  end

  local way = Way()
  -- on the way to level 80 the tree is a step of its own
  local more = BN.Echoes.Show() or not (way and way.step == "tree") and BN.Tree.Show() or BN.Talents.Show()

  if way then
    return way, true, more
  elseif more then
    return more, true
  end

  -- what somebody wants to have in sight shows as long as nothing else does
  local pinned = not mode and BN.Today.Pinned()

  if pinned then
    return pinned, true
  end

  local idle = Idle()

  idle.idle = true

  return idle, mode ~= nil
end

-- what it is that shows, for the cross: another choice or another question isn't closed with this one, but the same one with another number is
local function Which(one)
  return one.idle and "idle" or one.pinned and "goal" or gsub(one.title or "", "%d+", "")
end

function BN.Target()
  return view and view.target or nil
end

-- Where he points: at the target, or along the road when a mountain is in between, see Ways.lua. Worked out four times a second.
local LOOKS = 0.25
local aim = { at = -99 }                -- { target, x, y, yards, how }

local function Aim(x, y, z, map, target, now)
  if aim.target ~= target or now - aim.at >= LOOKS then
    local before = aim.how

    aim.target, aim.at = target, now
    aim.x, aim.y, aim.yards, aim.how = BN.Ways.Aim(x, y, z, map, target)

    -- another word belongs to it now
    if aim.how ~= before then
      BN.Changed()
    end
  end

  return aim
end

-- "road" when he leads around something, "up" or "down" at a lift, or nil when it's straight on
function BN.AimHow()
  return view and view.target and GetTime() - aim.at < 1 and aim.how or nil
end

-- what lies behind the words shows when a click there would open something
local function Frame()
  local words = strip.words
  local lit = not BN.opt.lock and not UnitAffectingCombat("player") and MouseIsOver(words) and true or false

  if words.lit ~= lit then
    words.lit = lit
    UI.Show(words.ground, lit)
  end
end

-- turns whoever points
local function Turn(_, elapsed)
  since = since + elapsed

  if since < STEP then
    return
  end

  local now, target, step = GetTime(), view and view.target, since
  local x, y, z, map = BN.Here()
  local past = BN.CheerAge()

  since = 0
  Frame()

  if not target or not x or map ~= target.map then
    target = nil
    strip.far:SetText("")
  end

  local way = target and Aim(x, y, z, map, target, now)
  local yards = way and (way.how and way.yards or BN.Yards(x, y, target.x, target.y))
  -- high above it on a cliff isn't there yet
  local close = target and not way.how and yards <= (target.reach or THERE[target.how or "seen"] or 9)
  -- those without a head have nothing to show when there's nothing to point at
  local _, name = Fits()
  local alone = name ~= "mini" and name ~= "head"

  UI.Show(sign, alone and not target and past >= CHEER)

  if target then
    strip.far:SetText(close and "here" or BN.Number(yards >= 1000 and floor(yards / 100 + 0.5) * 100 or yards) .. " yd")
  end

  if past < CHEER then
    guide:Thumb(past, now)
  elseif not target then
    guide:Idle(now)
  elseif close then
    guide:Down(now)
  else
    -- along a road the place where he points can be right below your feet for a moment
    local dx, dy = (way.how and way.x or target.x) - x, (way.how and way.y or target.y) - y

    guide:Point(atan2(dy, dx) - GetPlayerFacing(), now, step)
  end
end

-- what's done for you on the way, and has nothing to do with it
local BESIDES = { echo = true, swap = true, talents = true, tree = true, tomes = true, sell = true, dust = true }

-- gold is only for what brings you on
local QUIET = { ["Another place"] = true, ["No, go on"] = true, Stop = true, ["Start over"] = true, ["Not yet"] = true, ["Not now"] = true, ["Skip it"] = true, ["Leave it on"] = true,
  ["Not here"] = true }

local function Press(button, action)
  if action and (not button.action or button.action[1] ~= action[1]) then
    button.since = GetTime()
    button:Words(action[1])
    button:Look(action[1] == "Really not here?" and "danger" or (button == strip.one or button == beside.one) and not QUIET[action[1]] and "main" or "quiet")
  end

  button.action = action
  UI.Show(button, action)
end

-- The cross in the corner, a quiet one that gets red under the mouse. list(): what it stops, see Switch.lua. after(): what it does then.
local function Cross(parent, list, after)
  local button = UI.Button(parent, "", 0, 0, CROSS, function(self)
    if GetTime() - (self.since or 0) >= FRESH then
      GameTooltip:Hide()
      BN.Halt.Run(list())

      if after then
        after()
      end
    end
  end, "quiet", CROSS)

  local cross = MooSkin.Fill(UI.Art(button, "Cross", 4, -4, CROSS - 8, CROSS - 8, "OVERLAY"), "soft")

  UI.Corner(button, -3, -3)
  button.back:Hide()
  UI.Tip(button, function() return not list()[1] and "Close" or after and "Stop and close" or "Stop" end, function()
    local words = BN.Halt.Words(list())

    if words == "" then
      return "Closes the pointer. It comes back when you start something, or with /bull show."
    end

    return BN.Speak("Stops: %s.", words) .. "\n\n" .. BN.Tongue("The module itself stays on. /bull stop ends everything at once, whatever it's from.")
  end)
  button:HookScript("OnEnter", function() MooSkin.Fill(cross, "bad") end)
  button:HookScript("OnLeave", function() MooSkin.Fill(cross, "soft") end)
  button:HookScript("OnHide", function() MooSkin.Fill(cross, "soft") end)

  return button
end

local function Stoppable(button, on)
  if on and not button:IsShown() then
    button.since = GetTime()
  end

  UI.Show(button, on)
end

-- everything that stands on the pointer and on the strip below it: nothing goes on where nobody sees it any more
local function AtWork()
  local list = BN.Halt.Way()

  for _, one in ipairs(BN.Halt.Orbs()) do
    list[#list + 1] = one
  end

  return list
end

-- After the stop most of the time nothing is left to show. What still would show, like a pinned goal, goes away, too.
local function Close()
  local one, matters = View()

  if matters or BN.opt.idle or not BN.opt.begun then
    closed[Which(one)] = true
    BN.Say("The pointer is closed. It comes back when you start something, or with /bull show.")
    BN.Changed()
  end
end

function BN.ShowPointer()
  BN.opt.strip, closed = true, {}
  BN.Changed()
end

-- /bull show, its key, and a right-click on the bull at the minimap
function BN.TogglePointer()
  if BN.opt.strip and next(closed) and not strip:IsShown() then
    closed = {}
  else
    BN.opt.strip, closed = not BN.opt.strip, {}
  end

  BN.Changed()
end

local function Place()
  local at = BN.opt.at

  strip:ClearAllPoints()

  if type(at) == "table" and at[1] then
    strip:SetPoint(at[1], UIParent, at[2], at[3], at[4])
  else
    strip:SetPoint("TOP", UIParent, "TOP", 0, -86)
  end
end

local function Layout()
  local small, fit, name = BN.opt.small, Fits()
  local wide, x = Room()

  strip:SetWidth(wide)
  strip:SetScale(BN.opt.scale / 100)
  -- locked: a click goes through it to the world, but its buttons still work
  strip:EnableMouse(not BN.opt.lock)
  beside:EnableMouse(not BN.opt.lock)
  soon:SetScale(BN.opt.scale / 100)

  for _, art in ipairs({ guide, sign }) do
    art:ClearAllPoints()
    art:SetPoint("CENTER", strip, "TOPLEFT", fit[1], fit[2])
  end

  -- whoever has picked an arrow wants no Moophisto there either: two plain rings, like the place on the ground
  local bare = name == "horns" or name == "arrow"

  sign:SetTexture(BN.ART .. (bare and "Spot" or "Head"))
  sign:SetTexCoord(bare and 0.15 or 0, bare and 0.85 or 1, bare and 0.15 or 0, bare and 0.85 or 1)
  sign:SetVertexColor(1, bare and 0.86 or 1, bare and 0.4 or 1)
  sign:SetWidth(small and 26 or 34)
  sign:SetHeight(small and 26 or 34)
  guide:SetFrameLevel(strip:GetFrameLevel() + 2)
  guide:Wear(name, fit[3])
  strip.hide.sign:SetTexture(BN.ART .. (small and "Down" or "Minus"))
  -- he looks out at the left, and it can be dragged there, too
  strip:SetHitRectInsets(min(0, fit[1] - (small and 28 or 38)), 0, 0, 0)
  -- and none of him leaves the screen
  strip:SetClampRectInsets(-fit[5], 0, fit[6], -fit[7])

  strip.title:ClearAllPoints()
  strip.title:SetPoint("TOPLEFT", x, small and -6 or -8)
  strip.far:ClearAllPoints()
  strip.far:SetPoint("TOPLEFT", x, small and -23 or -26)
  strip.note:ClearAllPoints()
  strip.note:SetPoint("TOPLEFT", x, -40)
end

-- The first of these texts that fits, or else the last one, because a shorter sentence is better than smaller letters. own: it's a name out of the game, which
-- stays the way it is in every language.
local function Fit(label, width, own, ...)
  for index = 1, select("#", ...) do
    local text = select(index, ...)

    if text then
      if own then
        BN.Verbatim(label, text)
      else
        label:SetText(text)
      end

      if BN.FullWidth(label) <= width then
        return
      end
    end
  end
end

-- One or two buttons below the words. The small pointer only has room for one, in place of its second line, and only for one that brings you on.
local function Buttons(small, x, high, one, two)
  Press(strip.one, one)
  Press(strip.two, not small and two or nil)
  strip.one:ClearAllPoints()

  if small then
    strip.one:SetPoint("TOPRIGHT", -8, -25)
    strip.one:Wide(92, 20)
  else
    strip.one:SetPoint("TOPLEFT", x, 2 - high)
    strip.one:Wide(112, 20)
    strip.two:ClearAllPoints()
    strip.two:SetPoint("TOPLEFT", one and x + 118 or x, 2 - high)
  end

  return not small and (one or two) and ROW or 0
end

-- What there is to do besides, below the pointer, or above it when that's the edge of the screen
local function Besides(small, x)
  UI.Show(beside, extra)

  if not extra then
    return
  end

  local wide = strip:GetWidth() - x + 10
  local room = wide - 20
  local one, two = extra.button, not small and extra.other or nil
  local color, words = extra.late and UI.EMBER or UI.GREY, extra.line or ""
  local _, low = MooSize.Rect(strip)

  one = not (small and one and QUIET[one[1]]) and one or nil
  beside:SetWidth(wide)

  -- with a way on the pointer your orbs are down here
  local stops = BN.Halt.Way()[1] ~= nil and BN.Halt.Orbs()[1] ~= nil
  local head = room - (stops and CROSS - 4 or 0)

  Stoppable(beside.stop, stops)
  beside.title:SetWidth(head)
  beside.line:SetWidth(room)
  Fit(beside.title, head, extra.own, extra.title or "", extra.brief or false)
  Fit(beside.line, room, false, color .. words .. "|r", extra.less and color .. extra.less .. "|r" or false)
  Press(beside.one, one)
  Press(beside.two, two)
  beside.one:ClearAllPoints()
  beside.one:SetPoint("TOPLEFT", 10, small and -25 or -38)
  beside.one:Wide(small and 100 or 112, 19)
  beside.two:ClearAllPoints()
  beside.two:SetPoint("TOPLEFT", one and 128 or 10, -38)
  UI.Show(beside.line, not small or not one)
  beside:SetHeight(small and (one and 48 or 40) or (one or two) and 63 or 39)
  beside.above = low and low < 130 or false
  beside:ClearAllPoints()

  if beside.above then
    beside:SetPoint("BOTTOMLEFT", strip, "TOPLEFT", x - 10, 3)
  else
    beside:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", x - 10, -3)
  end
end

-- Where the bar goes: below the pointer, or above it when that's the edge of the screen. With the window open it hangs below that one, so that it
-- never lies behind it.
local function Hang()
  local to = BN.OverviewShown() and _G.BullNecessitiesWindow or strip:IsShown() and BN.WindowOver(strip) or strip
  local _, low = MooSize.Rect(to)
  local more = to == strip and extra and beside:GetHeight() + 3 or 0

  soon:ClearAllPoints()

  if to == strip and not strip:IsShown() then
    soon:SetPoint("TOP", UIParent, "TOP", 0, -60)
  elseif low and low < 50 then
    soon:SetPoint("BOTTOM", to, "TOP", 0, 4 + (beside.above and more or 0))
  else
    soon:SetPoint("TOP", to, "BOTTOM", 0, -4 - (beside.above and 0 or more))
  end
end

-- Is the window in front of it, with Moophisto on top? Then only half of it would look out behind him, so it steps aside until the window closes.
-- above: how far something stands out on top of the window. A folded one is out of the way because somebody wants to see the pointer.
local function Below(window, above)
  if not window or not window:IsShown() or window.folded or not strip:GetLeft() or not window:GetLeft() then
    return false
  end

  local left, low, right, top = MooSize.Rect(strip)
  local one, two, three, four = MooSize.Rect(window)

  return right > one and left < three and low < four + above and top > two
end

-- The first card is about everything, and it has the same buttons. So he waits until it's gone.
local function Covered()
  return BN.GuideOpen() or strip:GetLeft() and BN.WindowOver(strip, 150) ~= nil or Below(_G.FrostveilFinderPanel, 0)
end

-- A mistake in the words must never hide the bar that counts down, because that one has the No.
local function Words()
  local one, matters, more

  if BN.Safe(function() one, matters, more = View() end) then
    return one, matters, more
  end

  return { title = "One moment", sign = "Head" }, true
end

local function Draw()
  if not strip then
    return
  end

  local matters

  view, matters, extra = Words()

  local small = BN.opt.small
  local now = BN.SoonNow()
  -- when nothing is on it's out of your way, but not before you've started something for the first time
  local on = BN.opt.strip and (matters or not now and (BN.opt.idle or not BN.opt.begun)) and not closed[Which(view)]

  UI.Show(strip, on and not Covered())

  if on then
    local how = BN.AimHow()
    -- whom you're after matters more than why he points along the road. The tooltip has that, too.
    local note = (how == "up" or how == "down") and (how == "up" and "Take the lift up" or "Take the lift down") or view.note or view.who or how == "road" and aim.yards > 250 and not (view.button and view.button[1] == "Teleport")
      and "Take the road, a mountain is in the way" or nil
    local wide, x = Room()
    local far = view.target and BN.Far(view.target) and 48 or 0
    local room = wide - x - 10
    local high = small and LOW or HIGH + (note and NOTE or 0)
    -- While something counts down, the only button is the one that says no. A trip can also begin right away, with the button that's there for it, and what happens besides
    -- doesn't change anything about your way.
    local free = not now or now.keep or view ~= nil and BESIDES[now.key] and mode ~= nil
    local one, two = free and view.button or nil, free and view.other or nil

    one = not (small and one and QUIET[one[1]]) and one or nil

    local head = room - CROSS - 16

    strip.title:SetWidth(head)
    Fit(strip.title, head, view.own, view.title or "", view.brief or false)
    strip.line:ClearAllPoints()
    strip.line:SetPoint("TOPLEFT", x + far, small and -23 or -26)
    strip.line:SetWidth(room - far)
    -- and it needs some room below the name
    high = small and one and high + PUSH or high

    -- the number of the bonus is never cut off
    local color, words = view.late and UI.EMBER or UI.GREY, view.line or ""
    local bonus = view.bonus and UI.GOLD .. format("  bonus +%d%%|r", view.bonus) or ""
    local number = view.bonus and UI.GOLD .. format("  +%d%%|r", view.bonus) or ""

    Fit(strip.line, room - far, false, color .. words .. "|r" .. bonus, view.less and color .. view.less .. "|r" .. bonus or false, color .. (view.less or words) .. "|r" .. number,
      color .. (view.less or words) .. "|r")
    strip.note:SetWidth(room)
    strip.note:SetText(note and UI.WHITE .. note .. "|r" or "")
    UI.Show(strip.note, not small and note)
    UI.Show(strip.line, not small or not one)
    strip:SetHeight(high + Buttons(small, x, high, one, two))
    strip.words:ClearAllPoints()
    strip.words:SetPoint("TOPLEFT", x - 5, -3)
    strip.words:SetWidth(wide - x - 1)
    -- the small one has its button where the second line would be
    strip.words:SetHeight(small and one and 17 or high - 7)
    strip.bar:SetWidth(max(1, (wide - 2 * ROUND) * min(1, view.bar or 0)))
    UI.Show(strip.bar, view.bar and view.bar > 0)
    Besides(small, x)
  end

  UI.Show(soon, now)

  if now then
    -- one that can't happen yet says what it's waiting for
    local why, asks = now.stuck or now.why, now.asks
    local high = why and 46 or 34

    Hang()
    soon.why:SetText(why or "")
    soon:SetHeight(high + (asks and 22 or 0))
    soon.no:ClearAllPoints()
    UI.Show(soon.yes, asks)
    UI.Show(soon.never, asks and now.never)
    soon.no:Words(asks and now.later and now.later[1] or "No")
    UI.Show(soon.bar, not asks)
    UI.Show(soon.rest, not asks)

    if asks then
      -- it needs your click, so both buttons are below the words
      soon.yes:Usable(not now.stuck)
      soon.yes:ClearAllPoints()
      soon.yes:SetPoint("TOPLEFT", 10, 4 - high)
      soon.yes:Wide(now.never and 84 or 112, 20)
      soon.no:SetPoint("TOPLEFT", now.never and 99 or 128, 4 - high)
      soon.no:Wide(now.never and 116 or 112, 20)
      soon.never:ClearAllPoints()
      soon.never:SetPoint("TOPLEFT", 220, 4 - high)
    else
      soon.no:SetPoint("TOPLEFT", 210, -4)
      soon.no:Wide(84, 21)
    end
  end
end

-- "Leaving in 4": the number and the bar run down together
local function Fill()
  local now, part = BN.SoonNow(), BN.SoonPart()

  soon.bar:SetWidth(max(1, (WIDE - 20) * part))

  if now then
    -- it stands still while it has to wait, and doesn't look like a countdown then
    local dull = now.stuck and true or false

    if soon.dull ~= dull then
      soon.dull = dull
      MooSkin.Fill(soon.bar, dull and "faint" or "gold")
    end

    local words = BN.Tongue(now.text)

    -- some are questions already
    soon.text:SetText((now.stuck or now.asks and find(words, "%?$")) and words or now.asks and BN.Speak("%s?", words) or BN.Speak("%s in %s s", words, UI.GOLD .. max(1, ceil(part * now.seconds))) .. "|r")
  end
end

local function Build()
  strip = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesPointer", UIParent))
  strip:SetFrameStrata("MEDIUM")
  strip:SetMovable(true)
  strip:EnableMouse(true)
  strip:RegisterForDrag("LeftButton")
  MooSkin.Fill(UI.Soft(strip, nil, ROUND), "ground", THICK)
  UI.Edge(strip)
  strip:SetClampedToScreen(true)
  sign, guide = UI.Art(strip, "Head", 0, 0, 34), UI.Figure(strip)
  strip.far = UI.Line(strip, "GameFontHighlightSmall", 56, -26, 48)
  strip.title = UI.Line(strip, "GameFontHighlight", 56, -8, 230)
  strip.line = UI.Line(strip, "GameFontHighlightSmall", 56, -26, 230)
  strip.note = UI.Line(strip, "GameFontHighlightSmall", 56, -40, 230)
  -- how much is done is green, like everywhere. Gold is the bar that runs down.
  strip.bar = MooSkin.Fill(strip:CreateTexture(nil, "ARTWORK"), "good")
  strip.bar:SetPoint("BOTTOMLEFT", ROUND, 1)
  strip.bar:SetHeight(2)

  -- Only a click on the words opens something. Who just misses a button doesn't want a window, and a soft ground shows how far the words go while the mouse is there. It takes no mouse itself, so that the pointer can be dragged
  -- there, too.
  strip.words = CreateFrame("Frame", nil, strip)
  strip.words:SetFrameLevel(strip:GetFrameLevel() + 1)
  -- only the ground is hidden: the game doesn't know where the mouse is on a hidden frame
  strip.words.ground = MooSkin.Fill(UI.Soft(strip.words, nil, 5), "veil")
  strip.words.ground:Hide()

  for _, name in ipairs({ "one", "two" }) do
    strip[name] = UI.Button(strip, "", 56, -46, 112, function(self)
      if self.action and GetTime() - (self.since or 0) >= FRESH then
        self.action[2]()
      end
    end, name == "one" and "main" or "quiet", 20)
    UI.Tip(strip[name], function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
    -- what the game only does with a click on a button of its own
    UI.Cover(strip[name], function() return strip[name].action and strip[name].action.macro end, function() BN.Changed() end)
  end

  beside = CreateFrame("Frame", "BullNecessitiesBeside", strip)
  beside:EnableMouse(true)
  beside:Hide()
  MooSkin.Fill(UI.Soft(beside, nil, ROUND), "ground", THICK)
  UI.Edge(beside)
  beside.title = UI.Line(beside, "GameFontHighlight", 10, -7, 230)
  beside.line = UI.Line(beside, "GameFontHighlightSmall", 10, -23, 230)
  UI.Tip(beside, function() return extra and extra.title end, function() return extra and extra.line end)

  for _, name in ipairs({ "one", "two" }) do
    beside[name] = UI.Button(beside, "", 10, -38, 112, function(self)
      if self.action and GetTime() - (self.since or 0) >= FRESH then
        self.action[2]()
      end
    end, name == "one" and "main" or "quiet", 19)
    UI.Tip(beside[name], function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
  end

  strip.hide = CreateFrame("Button", nil, strip)
  strip.hide:SetPoint("TOPRIGHT", -CROSS - 5, -4)
  strip.hide:SetWidth(14)
  strip.hide:SetHeight(14)
  strip.hide.sign = MooSkin.Fill(UI.Art(strip.hide, "Minus", 2, -2, 10), "soft")
  strip.hide:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(strip.hide, function() return BN.opt.small and "Open it again" or "Fold it up" end, "Click: makes the pointer small, or big again.\nRight-click: hides it. Nothing is switched off by that, and a right-click on " ..
    "the bull at the minimap or /bull show brings it back.")
  strip.hide:SetScript("OnClick", function(_, which)
    GameTooltip:Hide()

    if which ~= "RightButton" then
      BN.opt.small = not BN.opt.small
      BN.LayoutPointer()
      BN.Changed()
      return
    end

    BN.opt.strip = false
    BN.Say("The pointer is hidden, everything goes on. /bull show brings it back.")
    BN.Changed()
  end)

  strip.stop = Cross(strip, AtWork, Close)
  beside.stop = Cross(beside, BN.Halt.Orbs)
  beside.stop:Hide()

  local dragged

  strip:SetScript("OnUpdate", Turn)
  strip:SetScript("OnDragStart", function()
    dragged = true
    strip:StartMoving()
  end)
  strip:SetScript("OnDragStop", function()
    strip:StopMovingOrSizing()

    local point, _, other, x, y = strip:GetPoint()

    BN.opt.at = { point, other, x, y }
  end)
  strip:SetScript("OnMouseDown", function() dragged = nil end)
  -- Not during a fight, so that a click that was meant for the world doesn't open a window
  strip:SetScript("OnMouseUp", function(_, which)
    if dragged or UnitAffectingCombat("player") or which == "LeftButton" and not MouseIsOver(strip.words) then
      return
    elseif view and view.click then
      view.click(which)
    elseif which == "LeftButton" then
      BN.OpenPage(mode or "routes")
    end
  end)
  UI.Tip(strip, function() return view and view.title end, function()
    if view and view.click then
      return (view.line or "") .. "\n\n" .. BN.Tongue("Your goal. Click: shows the best ways to it. Right-click: takes it off your screen.")
    end

    return (view and view.line and view.line .. "\n\n" or "") .. (BN.AimHow() == "road" and BN.Tongue("Take the road, a mountain is in the way") .. "\n\n"
      or view and view.target and BN.Ways.Flies(view.target.map) and BN.Tongue("Straight through the air. On a mount that only walks he leads you along the ground.") .. "\n\n" or "") .. "The ring shows how you walk: gold is the right way, red the wrong one, green means that you're there.\n\nClick on the words: opens the window. Drag: moves it. In the settings you can lock it or make it small."
  end)

  -- What is about to happen by itself. It's on top of everything, and it shows even when the pointer is hidden.
  soon = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesSoon", UIParent))
  soon:SetFrameStrata("FULLSCREEN_DIALOG")
  soon:SetClampedToScreen(true)
  soon:SetWidth(WIDE)
  soon:SetHeight(34)
  soon:EnableMouse(true)
  MooSkin.Fill(UI.Soft(soon, nil, ROUND), "card")
  UI.Edge(soon, 1)
  soon.rest = MooSkin.Fill(soon:CreateTexture(nil, "BORDER"), "sunk")
  soon.bar = MooSkin.Fill(soon:CreateTexture(nil, "ARTWORK"), "gold")

  -- what's left of the time, in its groove
  for _, bar in ipairs({ soon.rest, soon.bar }) do
    bar:SetPoint("BOTTOMLEFT", 10, 4)
    bar:SetWidth(WIDE - 20)
    bar:SetHeight(3)
  end

  soon.text = UI.Line(soon, "GameFontHighlight", 10, -7, 196)
  soon.why = UI.Line(soon, "GameFontHighlightSmall", 10, -24, 280)
  MooSkin.Ink(soon.why, "soft")
  soon.no = UI.Button(soon, "No", 210, -4, 84, function() BN.SayNo() end, "plain", 21)
  soon.yes = UI.Button(soon, "Yes", 10, -42, 112, function() BN.SayYes(true) end, "main", 20)
  soon.never = UI.Button(soon, "Never", 220, -42, 74, function() BN.SayNever() end, "quiet", 20)
  soon:SetScript("OnUpdate", Fill)
  UI.Tip(soon, function() return BN.SoonNow() and BN.SoonNow().text end, function()
    local now = BN.SoonNow()
    local what = BN.SoonAsks() and "It only happens with your Yes." or "It happens when the bar is empty. The bar waits while your mouse is here."

    return now and now.more and now.more .. "\n\n" .. BN.Tongue(what) or what
  end)
  -- an Echo shows the game's own tooltip, and what else was offered
  soon:HookScript("OnEnter", function(self)
    local now = BN.SoonNow()

    if now and now.spell then
      UI.SpellTip(self, now.spell, (now.more and now.more .. "\n" or "") .. BN.Tongue("The bar waits while your mouse is here."))
    end
  end)
  -- some questions only wait a while
  local function Later()
    return BN.SoonAsks() and BN.SoonNow().later
  end

  UI.Tip(soon.no, function() return Later() and Later()[1] or "No" end, function() return Later() and Later()[2] or "It won't happen." end)
  UI.Tip(soon.yes, "Yes", "Does it now.")
  UI.Tip(soon.never, "Never", "This popup doesn't come again. What it was for stays on the page Toolbelt under Vendor, and there you can switch the popup on again.")
  -- the game wants a click of yours for some things, and that has to land on a button of its own
  UI.Cover(soon.yes, function()
    local now = BN.SoonNow()

    return now and now.macro and now.macro()
  end, function()
    local now = BN.SoonNow()

    if now and now.clicked then
      now.clicked()
    end
  end)

  for _, frame in ipairs({ soon, soon.no, soon.yes, soon.never }) do
    frame:HookScript("OnEnter", function() BN.HoldSoon(true) end)
    frame:HookScript("OnLeave", function() BN.HoldSoon(false) end)
  end

  soon:SetScript("OnHide", function() BN.HoldSoon(false) end)
  soon:Hide()

  -- the place on the world map
  pin = CreateFrame("Frame", nil, WorldMapButton)
  pin:SetWidth(22)
  pin:SetHeight(22)
  pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + 20)
  UI.Art(pin, "Here", 0, 0, 22)
  pin:Hide()
end

local function Pin()
  local target = view and view.target
  local zone = target and WorldMapFrame:IsShown() and BN.ZoneOnMap()

  if zone and zone.map == target.map then
    local px, py = BN.Percent(zone, target.x, target.y)

    if px > 0 and px < 100 and py > 0 and py < 100 then
      pin:ClearAllPoints()
      pin:SetPoint("CENTER", WorldMapButton, "TOPLEFT", px / 100 * WorldMapButton:GetWidth(), -py / 100 * WorldMapButton:GetHeight())
      pin:Show()
      return
    end
  end

  pin:Hide()
end

-- /bull next, or the key for it
function BN.SkipNow()
  if mode == "routes" then
    BN.Routes.Next()
  elseif BN.Target() and BN.Target().camp and BN.Rounds.Skip() then
    -- the next group of the camp that you're in
  elseif mode == "level" then
    BN.Level.Skip()
  elseif mode == "farm" then
    BN.Farm.Next()
  elseif mode == "portal" then
    BN.Portals.Next()
  elseif mode == "nodes" then
    BN.Nodes.Trip.Next()
  elseif mode == "lead" and BN.Lead.Spot() and BN.Lead.Spot().on then
    BN.Lead.Spot().on()
  end

  BN.Changed()
end

function BN.LayoutPointer()
  Layout()
  Draw()
end

local before = "mini"                   -- the look that /bull arrow brings back

-- a simple arrow instead of Moophisto, or him again
function BN.SwapGuide()
  local _, name = Fits()

  if name == "horns" or name == "arrow" then
    BN.opt.guide = before
    BN.Say("Moophisto points again.")
  else
    before, BN.opt.guide = name, "horns"
    BN.Say("An arrow points now. /bull arrow brings Moophisto back, and the settings have a plain one, too.")
  end

  BN.LayoutPointer()
  BN.Changed()
end

function BN.ResetPointer()
  BN.opt.at, BN.opt.strip, closed = nil, true, {}
  Place()
  BN.Changed()
end

BN.Start(function()
  Build()
  Place()
  Layout()
  BN.View(Draw)
  BN.Every(0.4, Pin)

  -- goes on with what was on at the last logout
  BN.After(4, function()
    local strip = BN.opt.strip

    -- its module has been switched off, maybe on another character
    if BN.me.mode and not BN.Switch.On(BN.me.mode) or BN.me.mode == "frost" then
      BN.me.mode = nil
    end

    if BN.me.mode == "level" then
      BN.Level.Begin()
    elseif BN.me.mode == "routes" and BN.ZONES[BN.me.zone or 0] then
      BN.Routes.Begin(BN.ZONES[BN.me.zone])
    elseif BN.me.mode == "farm" then
      BN.Farm.Resume()
    elseif BN.me.mode == "portal" then
      BN.Portals.Resume()
    elseif BN.me.mode == "nodes" then
      BN.Nodes.Trip.Begin()
    elseif BN.me.mode == "path" then
      BN.Path.Begin()
    elseif BN.me.mode == "zoo" and BN.Zoo then
      BN.Zoo.Resume()
    end

    -- only a start of your own brings a hidden pointer back
    BN.opt.strip = strip
    BN.Changed()
  end)
end)
