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
      -- not what turned out to be wrong, or where you found nothing
      if spot.code and spot.source ~= "noted" and not spot.came and not FF.Wrong(spot) and FF.db.done[spot.key] ~= 0 then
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

  -- what is new goes to the others as well
  local function Count(spot, news)
    if news and spot.source ~= "noted" then
      FF.Spread("found", spot)
    end

    new, known = new + (news and 1 or 0), known + (news and 0 or 1)
  end

  local function Take(zone, kind, px, py, z, state)
    if zone then
      Count(FF.Take(zone, kind, px, py, z, nil, state))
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
      zone = zone or px and not find(line, "%d/%d") and FF.zone

      if zone and FF.Bogus(px, py) then
        -- others would take these numbers for a mistake, so they stay on this list
        Count(FF.Put(zone, kind or "g", px, py, z, "noted", UnitName("player"), time()))
      else
        Take(zone, kind or "g", px, py, z)
      end
    end
  end

  local broken = bad > 0 and format("%s cut off or changed. Copy it again, from FVC1 to the very end.",
    bad == 1 and "A code in there is" or bad .. " codes in there are")

  if new + known == 0 then
    return broken or "There's no code in this text. It starts with FVC1 and comes from /fv export.", false
  end

  if new > 0 then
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
  bell = function() MooRing:Open() end,
  arrow = Toggle("arrow", "arrow", function(on) FF.ShowArrow(on) end),
  reset = function()
    FF.Reset()
    FF.Say("skipped spots are back, and the places where nothing opened for you. Opened ones stay hidden.")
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
  finds = function() FF.FindsCommand() end,
  save = function() FF.Save() end,
  status = function()
    local opened, known, sure = FF.CountOpened()

    FF.Say("%s. %d spots known, %d of them not confirmed yet.", (FF.SharingState()), known, known - sure)
    FF.Say("opened with this addon: %d Gifts and %d Presents.", opened.g, opened.p)

    local gifts, needed = FF.Gifts()

    if gifts then
      FF.Say("the achievement counts %d of %d Gifts.", gifts, needed or 100)
    end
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
  undo = FF.Unmark,
  npc = FF.TrackCommand,
  find = FF.FindCommand,
  bad = FF.FlagHere,
  report = FF.FlagHere,
  flag = FF.FlagHere,
  possible = Toggle("possible", "showing possible finds is", FF.SetPossible),
  event = FF.OpenEvent,
  bosses = FF.OpenEvent,
  timers = FF.OpenEvent,
  groups = FF.OpenGroups,
  group = FF.OpenGroups,
  lfg = FF.OpenGroups,
  bossnews = Toggle("bossnews", "news about world bosses in chat are"),
  torment = FF.TormentCommand,
  tp = FF.TravelCommand,
  travel = FF.TravelCommand,
  predicted = Toggle("likely", FF.PREDICTED .. " is", FF.SetLikely),
  import = function(rest)
    if rest == "" then
      FF.OpenImport()
    else
      FF.Say((Import(rest)))
    end
  end,
  export = function() FF.OpenExport() end,
  say = function(rest) FF.Talk(rest) end,
  ignore = function(rest)
    local name = match(rest, "^(%S+)$")

    if name then
      FF.Ignore(name)
      return
    end

    local names = {}

    for _, ignored in pairs(FF.db.ignored) do
      names[#names + 1] = ignored
    end

    table.sort(names)
    FF.Say("type the player's name after it: /fv ignore Mallory. You ignore: %s.",
      #names > 0 and table.concat(names, ", ") or "nobody")
  end,
  map = Toggle("map", "map pins", FF.SetMap),
  minimap = Toggle("minimap", "minimap icons are", FF.SetMinimap),
  chat = function() FF.ShowTab(not FF.db.tab) end,
  share = function()
    FF.Say("sharing is part of the addon and always on: you get what everyone finds, and everyone gets what you find.")
  end,
  popup = Toggle("popup", "pop-ups"),
  sound = Toggle("sound", "sound"),
  button = Toggle("button", "minimap button", function(on) FF.SetButton(on) end),
  ask = function()
    FF.db.unasked = nil
    FF.Say("I ask you everything again.")
  end,
  help = function()
    FF.Say("/fv opens the window, /frostveil turns the arrow on or off, /fv scan shows what's in your zone.")
    FF.Say("event (merchant, bosses and when they come back), groups (for the bosses), torment (switches to Normal and back, or "
      .. "torment 2), tp (to the waystone nearest to the arrow's target, or tp krampus, tp dalaran)")
    FF.Say("find <name> (looks out for any NPC and alerts you), npc (for the one next to the arrow's target), skip, reset, undo, "
      .. "bad (nothing is here), ignore <player>, list, finds (all of your characters), save, status, add, add present, remove, export, import, say <text>, bell (Moophisto's last messages)")
    FF.Say("on or off: arrow, possible, predicted, bossnews, chat, popup, sound, map, minimap, button")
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
