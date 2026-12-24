local _, FF = ...

local floor, min = math.floor, math.min
local find, format, gmatch, lower, match = string.find, string.format, string.gmatch, string.lower, string.match

local LISTED = 6
local PLACE = "the Frostveil Finder post on Discord, #addons"

-- Import and export. A code holds what didn't come with the addon, so it catches people up on everything found since.

local function Export()
  local list = {}

  for _, spots in pairs(FF.spots) do
    for _, spot in ipairs(spots) do
      if spot.code and spot.source ~= "noted" and not spot.given and not FF.Rejected(spot) then
        list[#list + 1] = spot
      end
    end
  end

  table.sort(list, function(one, other) return one.key < other.key end)

  return FF.Pack(list), #list
end

function FF.OpenExport(part)
  local codes, all = Export()
  local code = codes[part or 1]

  if not code then
    FF.ShowWindow("Export", "Nothing to export yet: everything on your list came with the addon. Open a Gift that nobody "
      .. "has listed, or import a code, and it will be in here.", "")
    return
  end

  local note = "Press Ctrl+C to copy it, then paste it as a reply in " .. PLACE .. "."
  local name = format("%d %s", all, all == 1 and "find" or "finds")
  local following

  if #codes > 1 then
    part = part or 1
    name = format("%s, part %d of %d", name, part, #codes)
    note = note .. " Every part is a reply of its own."
    following = part % #codes + 1
  end

  FF.ShowWindow("Export: " .. name, note, format("Frostveil Finder code, %s. To add it: /fv import\n%s", name, code[1]),
    following and format("Show part %d", following), following and function() FF.OpenExport(following) end)
end

-- Takes export codes, share codes and typed lines. Returns what happened, and whether there was anything in it.
local function Import(text)
  local new, known = 0, 0

  local function Take(zone, kind, px, py, z)
    if zone then
      local _, news = FF.Take(zone, kind or "g", px, py, z)

      new, known = new + (news and 1 or 0), known + (news and 0 or 1)
    end
  end

  local good, bad, rest = FF.Unpack(text, Take)

  for line in gmatch(rest, "[^\r\n]+") do
    if good + bad > 0 then
      -- somebody copied the talk around the codes as well, so only real share codes count
      Take(FF.Decode(match(line, FF.TAG .. ";.*") or ""))
    else
      local zone, kind, px, py, z = FF.Read(line)

      -- two bare numbers are a spot in this zone, but "12/24" is a date
      Take(zone or px and not find(line, "%d/%d") and FF.zone, kind, px, py, z)
    end
  end

  local broken = bad > 0 and format("%s cut off or changed. Copy it again, from FVC1 to the very end.",
    bad == 1 and "A code in there is" or bad .. " codes in there are")

  if new + known == 0 then
    return broken or "There's no code in this text. It starts with FVC1 and comes from /fv export.", false
  end

  if new > 0 then
    FF.Tell()
    FF.Tick()
  end

  return format("%d new, %d you already had.%s", new, known, broken and " " .. broken or ""), true
end

local function ImportWindow(note, text)
  FF.ShowWindow("Import", note, text, "Import", function(pasted)
    local said, worked = Import(pasted)

    if worked then
      FF.Say("import: %s", said)
      ImportWindow("|cff60e070" .. said .. "|r Paste the next one, or close this.", "")
    else
      ImportWindow("|cffff7f7f" .. said .. "|r", pasted)
    end
  end)
end

function FF.OpenImport()
  ImportWindow("Copy a code from " .. PLACE .. ", press Ctrl+V in here, then Import.", "")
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

    FF.Say((Import(rest)))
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
  missing = FF.NotThere,
  undo = FF.Unmark,
  import = function(rest)
    if rest == "" then
      FF.OpenImport()
    else
      FF.Say((Import(rest)))
    end
  end,
  export = function() FF.OpenExport() end,
  say = function(rest) FF.Talk(rest) end,
  map = Toggle("map", "map pins", FF.SetMap),
  minimap = Toggle("minimap", "minimap icons", FF.SetMinimap),
  chat = Toggle("visible", "showing the Frostveil channel in chat is"),
  share = Toggle("share", "live sharing", function(on) FF.SetSharing(on) end),
  popup = Toggle("popup", "pop-ups"),
  sound = Toggle("sound", "sound"),
  button = Toggle("button", "minimap button", function(on) FF.SetButton(on) end),
  help = function()
    FF.Say("/fv opens the window, /frostveil turns the arrow on or off, /fv scan shows what's in your zone.")
    FF.Say("skip, reset, undo, list, status, add, add present, missing, remove, export, import, say <text>")
    FF.Say("on or off: arrow, share, chat, popup, sound, map, minimap, button")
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
