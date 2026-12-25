package main

import (
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

// Finding the game.

// inDir looks a name up without caring about upper and lower case, like Windows does.
func inDir(dir, name string) (string, os.DirEntry) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return "", nil
	}
	for _, e := range entries {
		if strings.EqualFold(e.Name(), name) {
			return filepath.Join(dir, e.Name()), e
		}
	}
	return "", nil
}

func hasDir(dir, name string) bool {
	found, _ := inDir(dir, name)
	info, err := os.Stat(found)
	return found != "" && err == nil && info.IsDir()
}

func isGame(dir string) bool {
	if exe, e := inDir(dir, "wow.exe"); exe != "" && !e.IsDir() {
		return true
	}
	return hasDir(dir, "Interface") && hasDir(dir, "Data")
}

// resolveGame accepts the game folder, the folder around it, and anything inside of it.
func resolveGame(dir string) (string, bool) {
	dir = strings.Trim(strings.TrimSpace(dir), `"`)
	if dir == "" || !filepath.IsAbs(dir) {
		return "", false
	}
	dir = filepath.Clean(dir)
	if info, err := os.Stat(dir); err != nil {
		return "", false
	} else if !info.IsDir() {
		dir = filepath.Dir(dir)
	}
	for at, i := dir, 0; i < 6; i++ {
		if isGame(at) {
			return at, true
		}
		if at == filepath.Dir(at) {
			break
		}
		at = filepath.Dir(at)
	}
	if inner, e := inDir(dir, "Ebonhold"); inner != "" && e.IsDir() && isGame(inner) {
		return inner, true
	}
	return "", false
}

var soundsRight = regexp.MustCompile(`(?i)ebon|wow|warcraft|wotlk|lich|3\.?3\.?5`)

// searchGame looks in the usual places, the most likely one first.
func searchGame(places []string) []string {
	score := map[string]int{}
	look := func(dir string) {
		if _, known := score[dir]; known || !isGame(dir) {
			return
		}
		score[dir] = 1
		if strings.Contains(strings.ToLower(dir), "ebonhold") {
			score[dir] += 2
		}
		if hasDir(filepath.Join(dir, "Interface", "AddOns"), "ProjectEbonhold") {
			score[dir] += 3
		}
	}
	for _, place := range places {
		look(place)
		entries, _ := os.ReadDir(place)
		for _, e := range entries {
			if !e.IsDir() || !soundsRight.MatchString(e.Name()) {
				continue
			}
			dir := filepath.Join(place, e.Name())
			look(dir)
			inner, _ := os.ReadDir(dir)
			for _, i := range inner {
				if i.IsDir() {
					look(filepath.Join(dir, i.Name()))
				}
			}
		}
	}
	found := make([]string, 0, len(score))
	for dir := range score {
		found = append(found, dir)
	}
	sort.Slice(found, func(i, j int) bool {
		if score[found[i]] != score[found[j]] {
			return score[found[i]] > score[found[j]]
		}
		return found[i] < found[j]
	})
	return found
}

func addonsDir(game string) string {
	inter, _ := inDir(game, "Interface")
	if inter == "" {
		inter = filepath.Join(game, "Interface")
	}
	if dir, _ := inDir(inter, "AddOns"); dir != "" {
		return dir
	}
	return filepath.Join(inter, "AddOns")
}

var notToPlay = regexp.MustCompile(`(?i)unins|setup|crash|repair|error|updat|patch|redist|vc_|dxweb|ebonforge`)

// Ebonhold's own launcher keeps the game itself up to date, so it's the best thing to start.
var official = regexp.MustCompile(`(?i)^(project[ _-]?)?ebonhold([ _-]?launcher)?\.exe$`)

// officialIn looks for that launcher in some folders.
func officialIn(dirs []string) []string {
	var found []string
	for _, dir := range dirs {
		entries, _ := os.ReadDir(dir)
		for _, e := range entries {
			if file := filepath.Join(dir, e.Name()); !e.IsDir() && official.MatchString(e.Name()) && !contains(found, file) {
				found = append(found, file)
			}
		}
	}
	return found
}

// programName is what the window calls a program.
func programName(file string) string {
	if name := filepath.Base(file); !official.MatchString(name) {
		return name
	}
	return "Ebonhold's launcher"
}

// playable lists what the Play button could start: Ebonhold's own launcher, programs in the game folder, and what looks
// like the game in the folder around it. The first one is the best guess.
func playable(game string) []string {
	found := officialIn(launcherPlaces())
	own, _ := os.Executable()
	dirs := []string{game}
	if up := filepath.Dir(game); filepath.Dir(up) != up {
		dirs = append(dirs, up)
	}
	for _, dir := range dirs {
		entries, _ := os.ReadDir(dir)
		for _, e := range entries {
			file := filepath.Join(dir, e.Name())
			if e.IsDir() || !strings.EqualFold(filepath.Ext(e.Name()), ".exe") || notToPlay.MatchString(e.Name()) || strings.EqualFold(file, own) || contains(found, file) {
				continue
			}
			if dir == game || soundsRight.MatchString(e.Name()) { // the folder around it can be anything, even Downloads
				found = append(found, file)
			}
		}
	}
	rank := func(file string) int {
		name := strings.ToLower(filepath.Base(file))
		switch {
		case official.MatchString(name):
			return 0
		case name == "wow.exe":
			return 1
		case strings.Contains(name, "launcher"):
			return 2
		}
		return 3
	}
	sort.SliceStable(found, func(i, j int) bool { return rank(found[i]) < rank(found[j]) })
	return found
}
