local _, FF = ...

local floor, min = math.floor, math.min
local format, gmatch, lower, match = string.format, string.gmatch, string.lower, string.match

local LISTED = 6

-- a list to copy or to paste, one share code per line

local function Paste(text)
  local added, known = 0, 0

  for line in gmatch(text, "[^\r\n]+") do
    local zone, kind, px, py, z = FF.Read(line)

    zone = zone or px and FF.zone

    if zone then
      local _, fresh = FF.Put(zone, kind or "g", px, py, z, "shared")

      added, known = added + (fresh and 1 or 0), known + (fresh and 0 or 1)
    end
  end

  if added + known == 0 then
    return "No spot found in this text. One per line, like: " .. FF.TAG .. ";Bloodmyst Isle;Gift;52.70;53.20;14"
  end

  FF.Say("%d added, %d already known.", added, known)

  if added > 0 then
    FF.Tell()
    FF.Tick()
  end

  return nil
end

function FF.OpenList()
  local lines = {}

  for id, list in pairs(FF.db.spots) do
    for code in pairs(list) do
      local spot = FF.Find(id, code)

      if spot and spot.source ~= "noted" then
        lines[#lines + 1] = FF.Encode(spot)
      end
    end
  end

  table.sort(lines)
  FF.ShowWindow(format("Your list, %d spots", #lines),
    "Ctrl+C copies it. To add spots, paste them over it and press Add. Everyone in the channel gets them too.",
    table.concat(lines, "\n"), Paste)
end

function FF.AddHere(kind)
  local x, y, z, m = FF.Here()
  local zone = x and FF.ZoneOf(m, x, y)

  if not zone then
    FF.Say("your position can't be read here.")
    return
  end

  local px, py = FF.Percent(zone, x, y)
  local spot, fresh = FF.Put(zone, kind, px, py, z, "mine", UnitName("player"), time())

  if fresh then
    FF.Share(spot)
    FF.Announce(spot, UnitName("player"), true)
    FF.Say("%s added at %s.", FF.NAMES[kind], FF.Where(spot))
  else
    FF.Say("that one is already on the list.")
  end
end

local function Describe(entry)
  local spot = entry.spot
  local name = entry.count > 1 and entry.count .. " " .. FF.NAMES[spot.kind] .. "s" or FF.NAMES[spot.kind]

  return format("%s: %s%s, %d yd", FF.Where(spot), name, spot.source == "seen" and " in sight of here" or "",
    floor(entry.yards + 0.5))
end

local function Print(entries)
  for index = 1, min(#entries, LISTED) do
    FF.Say(Describe(entries[index]))
  end
end

local function Scan()
  FF.UpdateZone()

  local x, y, _, m = FF.Here()
  local zone = FF.zone

  if not x or not zone then
    FF.Say("I can't tell where you are. Step outside and close the map, then try again.")
    return
  end

  local entries = FF.List(m, x, y, zone)
  local known = 0

  for _, entry in ipairs(entries) do
    known = known + entry.count
  end

  if known == 0 then
    FF.Say("%s: none known here that you haven't opened. New finds by other players show up by themselves.", zone[2])
  else
    FF.Say("%s: %d known here that you haven't opened.", zone[2], known)
    Print(entries)
  end

  FF.ShowArrow(true)
end

local function Toggle(key, name, set)
  return function()
    local on = not FF.db[key]

    if set then
      set(on)
    else
      FF.db[key] = on
    end

    FF.Say("%s %s.", name, on and "on" or "off")
  end
end

local COMMANDS = {
  scan = Scan,
  skip = FF.Skip,
  arrow = Toggle("arrow", "arrow", function(on) FF.ShowArrow(on) end),
  reset = function()
    FF.Reset()
    FF.Say("skipped spots are back. Opened ones stay hidden.")
    FF.Tick()
  end,
  list = function()
    local x, y, _, m = FF.Here()
    local entries = x and FF.List(m, x, y) or {}

    if #entries == 0 then
      FF.Say("nothing left that I know of on this continent.")
    else
      Print(entries)
    end
  end,
  status = function()
    local opened, known = FF.CountOpened()

    FF.Say("%s. %d exact spots known.", (FF.SharingState()), known)
    FF.Say("opened with this addon: %d Gifts and %d Presents.", opened.g, opened.p)
  end,
  add = function(rest)
    if rest == "" or lower(rest) == "gift" or lower(rest) == "present" then
      FF.AddHere(lower(rest) == "present" and "p" or "g")
      return
    end

    local problem = Paste(rest)

    if problem then
      FF.Say(problem)
    end
  end,
  remove = function()
    local x, y, _, m = FF.Here()
    local spot = x and FF.Nearest(m, x, y, 30, FF.Left)

    if spot then
      FF.Say("removed from your list: %s.", FF.Where(spot))
      FF.Forget(spot)
      FF.Tick()
    else
      FF.Say("nothing on the list within 30 yards of you.")
    end
  end,
  undo = FF.Unmark,
  import = FF.OpenList,
  export = FF.OpenList,
  say = function(rest) FF.Talk(rest) end,
  map = Toggle("map", "map pins", FF.SetMap),
  chat = Toggle("chat", "the Frostveil channel in chat"),
  share = Toggle("share", "live sharing", function(on) FF.SetSharing(on) end),
  popup = Toggle("popup", "pop-ups"),
  sound = Toggle("sound", "sound"),
  button = Toggle("button", "minimap button", function(on) FF.SetButton(on) end),
  help = function()
    FF.Say("/fv opens the window, /frostveil turns the arrow on or off, /fv scan shows what's in your zone.")
    FF.Say("skip, reset, undo, list, status, add, add present, remove, export, say <text>")
    FF.Say("on or off: arrow, share, chat, popup, sound, map, button")
  end,
}

local function Run(message, plain)
  local command, rest = match(message or "", "^%s*(%S*)%s*(.-)%s*$")
  local run = command == "" and plain or COMMANDS[lower(command)] or COMMANDS.help

  run(rest)
end

function FF.WindowCommand(message)
  Run(message, FF.TogglePanel)
end

function FF.ArrowCommand(message)
  Run(message, COMMANDS.arrow)
end

SLASH_FROSTVEILFINDER1, SLASH_FROSTVEIL1 = "/fv", "/frostveil"
SlashCmdList.FROSTVEILFINDER, SlashCmdList.FROSTVEIL = FF.WindowCommand, FF.ArrowCommand
