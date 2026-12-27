package main

import (
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

// What runs the game on Linux: Wine, by itself or through Lutris, Steam, Bottles or Heroic. Each of them keeps a "prefix", a folder that
// looks like a Windows drive, and most know the game under a name of their own. EbonForge reads their lists, so that it finds the
// game and Play starts it the way that has been set up for it. It never changes anything of theirs.

func home() string {
	dir, _ := os.UserHomeDir()
	return dir
}

// inHome lists the same folders below the home folder and below that of a program that is a Flatpak.
func inHome(id string, names ...string) []string {
	var list []string
	for _, name := range names {
		list = append(list, filepath.Join(home(), name))
		if id != "" {
			boxedName := strings.TrimPrefix(strings.TrimPrefix(name, ".local/share/"), ".config/")
			base := map[bool]string{true: "config", false: "data"}[strings.HasPrefix(name, ".config/")]
			list = append(list, filepath.Join(home(), ".var/app", id, base, boxedName), filepath.Join(home(), ".var/app", id, name))
		}
	}
	return list
}

func steamDirs() []string {
	found := []string{}
	for _, dir := range append(inHome("com.valvesoftware.Steam", ".local/share/Steam", ".steam/steam", ".steam/root", ".steam/debian-installation"),
		filepath.Join(home(), "snap/steam/common/.local/share/Steam")) {
		if real, err := filepath.EvalSymlinks(dir); err == nil && !slices.Contains(found, real) {
			found = append(found, real)
		}
	}
	return found
}

var libraryPath = regexp.MustCompile(`"path"\s+"([^"]+)"`)

// prefixes are the folders with a drive_c in them that usual programs make.
func prefixes() []string {
	var patterns []string
	patterns = append(patterns, inHome("", ".wine", ".wine*", ".wine32", "Games/*", "Games/*/*", ".PlayOnLinux/wineprefix/*", "Games/Heroic/Prefixes/*", "Games/Heroic/Prefixes/*/*", "Faugus/*", "Games/umu/*")...)
	patterns = append(patterns, inHome("com.usebottles.bottles", ".local/share/bottles/bottles/*")...)
	patterns = append(patterns, inHome("net.lutris.Lutris", ".local/share/lutris/prefixes/*")...)
	patterns = append(patterns, inHome("com.heroicgameslauncher.hgl", ".config/heroic/tools/prefixes/*")...)
	libraries := steamDirs()
	for _, dir := range steamDirs() {
		text, _ := os.ReadFile(filepath.Join(dir, "steamapps", "libraryfolders.vdf"))
		for _, one := range libraryPath.FindAllStringSubmatch(string(text), 50) {
			if path := strings.ReplaceAll(one[1], `\\`, `\`); !slices.Contains(libraries, path) {
				libraries = append(libraries, path)
			}
		}
	}
	for _, library := range libraries {
		patterns = append(patterns, filepath.Join(library, "steamapps", "compatdata", "*", "pfx"))
	}
	var found []string
	add := func(dir string) {
		if info, err := os.Stat(filepath.Join(dir, "drive_c")); err != nil || !info.IsDir() {
			return
		}
		if real, err := filepath.EvalSymlinks(dir); err == nil && !slices.Contains(found, real) {
			found = append(found, real)
		}
	}
	for _, pattern := range patterns {
		dirs, _ := filepath.Glob(pattern)
		for _, dir := range dirs {
			add(dir)
		}
	}
	for _, one := range entries() {
		if one.prefix != "" {
			add(one.prefix)
		}
	}
	return found
}

// prefixOf finds the prefix that a file lies in. Empty when it lies somewhere else.
func prefixOf(file string) string {
	for dir := filepath.Dir(file); dir != filepath.Dir(dir); dir = filepath.Dir(dir) {
		if strings.EqualFold(filepath.Base(dir), "drive_c") {
			return filepath.Dir(dir)
		}
	}
	return ""
}

func launcherPlaces() []string {
	var places []string
	for _, prefix := range prefixes() {
		c := filepath.Join(prefix, "drive_c")
		users, _ := filepath.Glob(filepath.Join(c, "users", "*", "AppData", "Local"))
		for _, local := range users {
			places = append(places, local, filepath.Join(local, "Programs"))
		}
		places = append(places, filepath.Join(c, "Program Files"), filepath.Join(c, "Program Files (x86)"), c)
	}
	var found []string
	for _, base := range places {
		for _, name := range []string{"Ebonhold", "Project Ebonhold"} {
			if dir, e := inDir(base, name); e != nil && e.IsDir() {
				found = append(found, dir)
			}
		}
	}
	return found
}

// usualPlaces are the folders in which the game could be.
func usualPlaces() []string {
	places := []string{home()}
	for _, name := range []string{"Games", "games", "Downloads", "Desktop", "Documents", "WoW", "wow"} {
		places = append(places, filepath.Join(home(), name))
	}
	for _, prefix := range prefixes() {
		c := filepath.Join(prefix, "drive_c")
		places = append(places, c, filepath.Join(c, "Games"), filepath.Join(c, "Program Files"), filepath.Join(c, "Program Files (x86)"))
		users, _ := filepath.Glob(filepath.Join(c, "users", "*"))
		for _, user := range users {
			for _, name := range []string{"Desktop", "Downloads", "Documents", "Games"} {
				places = append(places, filepath.Join(user, name))
			}
		}
	}
	for _, dir := range launcherPlaces() {
		places = append(places, dir, filepath.Dir(dir))
	}
	for _, one := range entries() {
		if one.exe != "" {
			places = append(places, filepath.Dir(one.exe), filepath.Dir(filepath.Dir(one.exe)))
		}
	}
	for _, disk := range disks() {
		places = append(places, disk, filepath.Join(disk, "Games"))
	}
	return places
}

// disks are other drives: SD cards, USB sticks, and what somebody has mounted.
func disks() []string {
	var found []string
	for _, pattern := range []string{"/run/media/*/*", "/run/media/*", "/media/*/*", "/mnt/*"} {
		dirs, _ := filepath.Glob(pattern)
		for _, dir := range dirs {
			if info, err := os.Stat(dir); err == nil && info.IsDir() {
				found = append(found, dir)
			}
		}
	}
	return found
}

func startPlaces() []string { return append(append([]string{home()}, disks()...), "/") }

// Folders with a dot in front are hidden, but games often lie in one of these.
var worthALook = regexp.MustCompile(`^\.(wine.*|local|var|steam|config|PlayOnLinux|bottles)$`)

func hiddenFolder(name string) bool {
	return strings.HasPrefix(name, ".") && !worthALook.MatchString(name)
}

// An entry is a game in the list of Lutris, Steam, Bottles or Heroic. way is what Play keeps of it: who starts it, its number or name
// there, and after a line what people call it.
type runnerEntry struct{ way, exe, prefix string }

func entries() []runnerEntry {
	return slices.Concat(lutris(), steam(), bottles(), heroic())
}

var (
	yamlExe    = regexp.MustCompile(`(?m)^\s+exe:\s*(.+?)\s*$`)
	yamlPrefix = regexp.MustCompile(`(?m)^\s+prefix:\s*(.+?)\s*$`)
	lutrisFile = regexp.MustCompile(`^(.+?)(-[0-9]{6,})?$`)
)

func unquote(text string) string {
	if len(text) > 1 && (text[0] == '\'' || text[0] == '"') && text[len(text)-1] == text[0] {
		return strings.ReplaceAll(text[1:len(text)-1], "''", "'")
	}
	return text
}

func full(path string) string {
	if rest, ok := strings.CutPrefix(path, "~/"); ok {
		return filepath.Join(home(), rest)
	}
	return path
}

func lutris() []runnerEntry {
	var list []runnerEntry
	for _, dir := range inHome("net.lutris.Lutris", ".config/lutris/games", ".local/share/lutris/games") {
		files, _ := filepath.Glob(filepath.Join(dir, "*.yml"))
		for _, file := range files {
			text, err := os.ReadFile(file)
			exe := yamlExe.FindStringSubmatch(string(text))
			if err != nil || exe == nil {
				continue
			}
			one := runnerEntry{exe: full(unquote(exe[1]))}
			if prefix := yamlPrefix.FindStringSubmatch(string(text)); prefix != nil {
				one.prefix = full(unquote(prefix[1]))
			}
			if !filepath.IsAbs(one.exe) && one.prefix != "" {
				one.exe = filepath.Join(one.prefix, one.exe)
			}
			name := lutrisFile.FindStringSubmatch(strings.TrimSuffix(filepath.Base(file), ".yml"))[1]
			one.way = "lutris:" + name + "|" + strings.ReplaceAll(name, "-", " ")
			list = append(list, one)
		}
	}
	return list
}

func steam() []runnerEntry {
	var list []runnerEntry
	for _, dir := range steamDirs() {
		files, _ := filepath.Glob(filepath.Join(dir, "userdata", "*", "config", "shortcuts.vdf"))
		for _, file := range files {
			data, err := os.ReadFile(file)
			if err != nil || len(data) > 8<<20 {
				continue
			}
			for _, one := range shortcuts(data) {
				exe := strings.TrimSpace(one["exe"])
				if end := strings.Index(strings.TrimPrefix(exe, `"`), `"`); strings.HasPrefix(exe, `"`) && end > 0 {
					exe = exe[1 : end+1]
				}
				id, _ := strconv.ParseUint(one["appid"], 10, 32)
				if id == 0 || exe == "" {
					continue
				}
				prefix := filepath.Join(dir, "steamapps", "compatdata", one["appid"], "pfx")
				list = append(list, runnerEntry{fmt.Sprintf("steam:%d|%s", id<<32|0x02000000, one["appname"]), full(exe), prefix})
			}
		}
	}
	return list
}

// shortcuts reads Steam's list of games that aren't from Steam. It's a small binary format: a sign for the kind, the name, and the value.
func shortcuts(data []byte) []map[string]string {
	var list []map[string]string
	word := func() (string, bool) {
		end := slices.Index(data, 0)
		if end < 0 {
			return "", false
		}
		text := string(data[:end])
		data = data[end+1:]
		return text, true
	}
	depth := 0
	for len(data) > 0 {
		kind := data[0]
		data = data[1:]
		if kind == 8 {
			depth--
			continue
		}
		name, ok := word()
		if !ok {
			break
		}
		name = strings.ToLower(name)
		switch kind {
		case 0:
			depth++
			if depth == 2 {
				list = append(list, map[string]string{})
			}
		case 1:
			value, ok := word()
			if !ok {
				return list
			}
			if depth == 2 && len(list) > 0 {
				list[len(list)-1][name] = value
			}
		case 2:
			if len(data) < 4 {
				return list
			}
			if depth == 2 && len(list) > 0 {
				list[len(list)-1][name] = strconv.FormatUint(uint64(binary.LittleEndian.Uint32(data)), 10)
			}
			data = data[4:]
		default:
			return list
		}
	}
	return list
}

var (
	bottleName  = regexp.MustCompile(`(?m)^Name:\s*(.+?)\s*$`)
	bottlePaths = regexp.MustCompile(`(?mi)^\s+path:\s*(.+?\.exe['"]?)\s*$`)
)

func bottles() []runnerEntry {
	var list []runnerEntry
	for _, pattern := range inHome("com.usebottles.bottles", ".local/share/bottles/bottles/*/bottle.yml") {
		files, _ := filepath.Glob(pattern)
		for _, file := range files {
			text, err := os.ReadFile(file)
			name := bottleName.FindStringSubmatch(string(text))
			if err != nil || name == nil {
				continue
			}
			bottle := unquote(name[1])
			for _, path := range bottlePaths.FindAllStringSubmatch(string(text), 100) {
				exe := unquote(path[1])
				list = append(list, runnerEntry{"bottles:" + bottle + ">" + exe + "|" + bottle, exe, filepath.Dir(file)})
			}
		}
	}
	return list
}

func heroic() []runnerEntry {
	var list []runnerEntry
	for _, file := range inHome("com.heroicgameslauncher.hgl", ".config/heroic/sideload_apps/library.json") {
		var library struct {
			Games []struct {
				Name    string `json:"app_name"`
				Title   string `json:"title"`
				Install struct {
					Executable string `json:"executable"`
				} `json:"install"`
			} `json:"games"`
		}
		text, err := os.ReadFile(file)
		if err != nil || json.Unmarshal(text, &library) != nil {
			continue
		}
		for _, one := range library.Games {
			if one.Name != "" && one.Install.Executable != "" {
				list = append(list, runnerEntry{"heroic:" + one.Name + "|" + one.Title, one.Install.Executable, prefixOf(one.Install.Executable)})
			}
		}
	}
	return list
}

// waysToStart is what the Play button can start, the best guess first: your own command, the game in the list of the program that you've set it
// up in, and then the programs themselves with Wine.
func waysToStart(programs []string, game, command string) []string {
	var ways []string
	if command != "" {
		ways = append(ways, "command:"+command)
	}
	if game == "" {
		return ways
	}
	inGame := strings.ToLower(filepath.Clean(game)) + "/"
	for _, one := range entries() {
		exe := strings.ToLower(filepath.Clean(one.exe))
		ours := strings.HasPrefix(exe, inGame) || slices.ContainsFunc(programs, func(p string) bool { return strings.EqualFold(p, one.exe) })
		// Ebonhold's own launcher in the same prefix, that one starts the game, too
		ours = ours || official.MatchString(filepath.Base(one.exe)) && prefixOf(one.exe) != "" && prefixOf(one.exe) == prefixOf(filepath.Join(game, "x"))
		if ours && !notToPlay.MatchString(filepath.Base(one.exe)) && !contains(ways, one.way) {
			ways = append(ways, one.way)
		}
	}
	for _, file := range programs {
		ways = append(ways, "wine:"+file)
	}
	return ways
}

// wayName is what the window calls such a way.
func wayName(way string) string {
	kind, rest, _ := strings.Cut(way, ":")
	what, called, _ := strings.Cut(rest, "|")
	switch kind {
	case "command":
		return "Your own command"
	case "lutris":
		return "Lutris: " + called
	case "steam":
		return "Steam: " + called
	case "bottles":
		return "Bottles: " + called
	case "heroic":
		return "Heroic: " + called
	case "wine":
		return programName(what) + " with Wine"
	}
	return programName(way)
}

// startProgram starts the game the way that was chosen.
func startProgram(way string) error {
	if printing() {
		fmt.Println("start", way)
		return nil
	}
	kind, rest, _ := strings.Cut(way, ":")
	what, _, _ := strings.Cut(rest, "|")
	// the first of these programs that is there gets it
	first := func(missing string, list ...[]string) error {
		for _, words := range list {
			if words[0] == "flatpak" && !(has("flatpak") && outside("", nil, "flatpak", "info", words[len(words)-1]).Run() == nil) {
				continue
			}
			if words[0] == "flatpak" {
				words = words[:len(words)-1] // the last one was only for looking
			}
			if has(words[0]) {
				return begin(outside(home(), nil, words[0], words[1:]...))
			}
		}
		return errors.New(missing)
	}
	switch kind {
	case "command":
		return begin(outside(home(), nil, "sh", "-c", rest))
	case "lutris":
		uri := "lutris:rungame/" + what
		return first("Lutris isn't there any more", []string{"lutris", uri}, []string{"flatpak", "run", "net.lutris.Lutris", uri, "net.lutris.Lutris"}, []string{"xdg-open", uri})
	case "steam":
		uri := "steam://rungameid/" + what
		return first("Steam isn't there any more", []string{"steam", uri}, []string{"flatpak", "run", "com.valvesoftware.Steam", uri, "com.valvesoftware.Steam"}, []string{"xdg-open", uri})
	case "heroic":
		return first("Heroic isn't there any more", []string{"xdg-open", "heroic://launch/sideload/" + what})
	case "bottles":
		bottle, exe, _ := strings.Cut(what, ">")
		return first("Bottles isn't there any more", []string{"bottles-cli", "run", "-b", bottle, "-e", exe},
			[]string{"flatpak", "run", "--command=bottles-cli", "com.usebottles.bottles", "run", "-b", bottle, "-e", exe, "com.usebottles.bottles"})
	case "wine":
		file := rest // a path may have a line in it
		var env []string
		prefix := prefixOf(file)
		if prefix != "" {
			env = append(env, "WINEPREFIX="+prefix)
		}
		for _, wine := range []string{"wine", "wine64", "umu-run"} {
			if has(wine) {
				if wine == "umu-run" {
					env = append(env, "GAMEID=umu-ebonhold")
				}
				return begin(outside(filepath.Dir(file), env, wine, file))
			}
		}
		return errors.New("there is no Wine on this computer that EbonForge could use. Type the command that you start the game with under Settings, Play starts")
	}
	return errors.New("EbonForge doesn't know how to start this any more. Choose again under Settings, Play starts")
}
