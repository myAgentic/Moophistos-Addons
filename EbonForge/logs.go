package main

import (
	"bytes"
	"encoding/csv"
	"encoding/json"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Moo's Meter writes down your own fights, each with the build that you fought with, and the game saves them when you log
// out or reload. An addon can't write a file of its own, so EbonForge picks them up from there and puts them into its
// folder "Fight logs". They stay on this computer, unless somebody wants to share them, see share.go.

const (
	logLines  = "fights.jsonl" // all builds and fights, one line of JSON each. Lines are only added
	logTable  = "fights.csv"   // the fights for a spreadsheet, made from the lines
	logAtMost = 32 << 10       // a longer line isn't from the addon
)

// Only this table is read. The rest of that file is somebody's own business: settings, and things like whispers.
var fightLogs = regexp.MustCompile(`(?m)^BullNecessitiesLogs = \{`)

// fightLine is what EbonForge has to know of a line. The line itself is kept as it is.
type fightLine struct {
	Kind    string            `json:"kind"`
	Setup   string            `json:"setup"`
	At      int64             `json:"at"`
	Char    string            `json:"char"`
	Class   string            `json:"class"`
	Talents string            `json:"talents"`
	Echoes  []json.RawMessage `json:"echoes"`
	Level   int               `json:"level"`
	Gear    json.RawMessage   `json:"gear"` // a number in a fight, a list in a build
	Torment int               `json:"torment"`
	Zone    string            `json:"zone"`
	Target  string            `json:"target"`
	Boss    bool              `json:"boss"`
	Test    bool              `json:"test"`
	Killed  bool              `json:"killed"`
	Changed bool              `json:"changed"`
	Players int               `json:"players"`
	Seconds float64           `json:"seconds"`
	Damage  float64           `json:"damage"`
	DPS     float64           `json:"dps"`
	Share   float64           `json:"share"`
	Auras   []json.RawMessage `json:"auras"`
	Sources []struct {
		Name   string  `json:"name"`
		Damage float64 `json:"damage"`
	} `json:"sources"`
}

// readLogLine says if this is a whole line of the addon.
func readLogLine(line []byte) (one fightLine, ok bool) {
	if len(line) > logAtMost || !bytes.HasPrefix(line, []byte(`{"kind":"`)) || bytes.ContainsAny(line, "\r\n") || json.Unmarshal(line, &one) != nil {
		return one, false
	}
	return one, one.Setup != "" && (one.Kind == "setup" || one.Kind == "fight" && one.At > 0 && one.Seconds > 0)
}

// savedFights returns the lines in a file that the game has saved: builds first, then the fights, the oldest first. whole
// is false while the game is still writing it.
func savedFights(text string) (lines []string, whole bool) {
	start := fightLogs.FindStringIndex(text)
	if start == nil {
		return nil, true
	}
	type found struct {
		at   int64
		line string
	}
	var all []found
	depth := 1
	for i := start[1]; i < len(text); {
		switch text[i] {
		case '"':
			line, end, _ := quoted(text, i)
			if one, ok := readLogLine([]byte(line)); ok {
				if one.Kind == "setup" {
					one.At = 0
				}
				all = append(all, found{one.At, line})
			}
			i = end
			continue
		case '{':
			depth++
		case '}':
			depth--
		}
		if i++; depth == 0 {
			sort.Slice(all, func(i, j int) bool {
				return all[i].at < all[j].at || all[i].at == all[j].at && all[i].line < all[j].line
			})
			for _, one := range all {
				lines = append(lines, one.line)
			}
			return lines, true
		}
	}
	return nil, false
}

// savedFiles are the files with this name that the game has saved, one for each account.
func savedFiles(game, name string) []string {
	dir := game
	for _, part := range []string{"WTF", "Account"} {
		if dir, _ = inDir(dir, part); dir == "" {
			return nil
		}
	}
	var files []string
	accounts, _ := os.ReadDir(dir)
	for _, account := range accounts {
		if saved, _ := inDir(filepath.Join(dir, account.Name()), "SavedVariables"); saved != "" {
			if file, _ := inDir(saved, name); file != "" {
				files = append(files, file)
			}
		}
	}
	return files
}

func (a *app) logsDir() string { return filepath.Join(a.dir, "Fight logs") }

// keepFights picks up the fights that are new. Only a file that has changed since the last time is read.
func (a *app) keepFights() {
	a.logging.Lock()
	defer a.logging.Unlock()
	a.mu.Lock()
	game, on := a.s.Game, !a.s.NoLogs
	a.mu.Unlock()
	if game == "" || !on {
		return
	}
	var fresh []string
	stamps := map[string]string{}
	for _, file := range savedFiles(game, "BullNecessities.lua") {
		info, err := os.Stat(file)
		if err != nil || info.IsDir() || info.Size() > savedAtMost {
			continue
		}
		stamp := fmt.Sprint(info.Size(), info.ModTime().UnixNano())
		if a.logStamps[file] == stamp {
			continue
		}
		data, err := os.ReadFile(file)
		if err != nil {
			continue
		}
		if lines, whole := savedFights(string(data)); whole {
			stamps[file] = stamp
			fresh = append(fresh, lines...)
		}
	}
	fights := -1
	if len(fresh) > 0 {
		var err error
		if fights, err = addFights(a.logsDir(), fresh); err != nil {
			if !a.logFailed {
				a.logFailed = true
				a.note("bad", "EbonForge can't save your fight logs: %s.", plainFileError(err))
			}
			return
		}
		a.logFailed = false
	}
	if a.logStamps == nil {
		a.logStamps = map[string]string{}
	}
	for file, stamp := range stamps {
		a.logStamps[file] = stamp
	}
	if fights >= 0 {
		sample := shareSample(fresh)
		a.change(func() {
			a.fights = fights
			if sample != "" {
				a.sample = sample
			}
		})
	}
}

// addFights adds the lines that aren't there yet, and returns how many fights there are now.
func addFights(dir string, lines []string) (int, error) {
	file := filepath.Join(dir, logLines)
	old, err := os.ReadFile(file)
	if err != nil && !os.IsNotExist(err) {
		return 0, err
	}
	there, fights, builds := map[string]bool{}, []fightLine{}, map[string]fightLine{}
	// take returns false for a line that is there already, and for one that's broken
	take := func(line string) bool {
		one, ok := readLogLine([]byte(line))
		key := line
		if one.Kind == "setup" {
			key = "setup " + one.Setup // the same build has the same number everywhere
		}
		if !ok || there[key] {
			return false
		}
		there[key] = true
		if one.Kind == "setup" {
			builds[one.Setup] = one
		} else {
			fights = append(fights, one)
		}
		return true
	}
	for _, line := range strings.Split(string(old), "\n") {
		take(strings.TrimSuffix(line, "\r"))
	}
	var more strings.Builder
	if len(old) > 0 && old[len(old)-1] != '\n' {
		more.WriteByte('\n') // the last time it was cut off
	}
	added := false
	for _, line := range lines {
		if take(line) {
			added = true
			more.WriteString(line + "\n")
		}
	}
	if added {
		if err := os.MkdirAll(dir, 0o755); err != nil {
			return 0, err
		}
		out, err := os.OpenFile(file, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644)
		if err != nil {
			return 0, err
		}
		_, err = out.WriteString(more.String())
		if closed := out.Close(); err == nil {
			err = closed
		}
		if err != nil {
			return 0, err
		}
	}
	if _, err := os.Stat(filepath.Join(dir, logTable)); added || err != nil {
		// somebody may have the table open in a spreadsheet, and then Windows doesn't let it go. It's made anew the next time.
		writeFile(filepath.Join(dir, logTable), fightTable(fights, builds))
	}
	return len(fights), nil
}

// fightTable is the fights for a spreadsheet, the newest first.
func fightTable(fights []fightLine, builds map[string]fightLine) []byte {
	fights = append([]fightLine{}, fights...)
	sort.SliceStable(fights, func(i, j int) bool { return fights[i].At > fights[j].At })
	var out bytes.Buffer
	out.WriteString("\ufeff") // or else Excel gets the letters with accents wrong
	w := csv.NewWriter(&out)
	w.UseCRLF = true
	w.Write([]string{"Time", "Character", "Class", "Level", "Gear level", "Torment", "Zone", "Target", "Boss", "Test", "Killed", "Build changed", "Players", "Seconds", "Damage", "DPS", "Share %", "Build", "Talents", "Echoes", "Most damage from", "Buffs and debuffs"})
	gearOf := func(f fightLine) (n float64) { json.Unmarshal(f.Gear, &n); return n }
	whole := func(n float64) string { return strconv.FormatFloat(math.Round(n), 'f', -1, 64) }
	yes := func(b bool) string { return map[bool]string{true: "yes", false: "no"}[b] }
	for _, f := range fights {
		build := builds[f.Setup]
		var echoes, sources []string
		for _, raw := range build.Echoes {
			var parts []json.RawMessage
			var name string
			var counts []int
			if json.Unmarshal(raw, &parts) != nil || len(parts) < 3 || json.Unmarshal(parts[1], &name) != nil || json.Unmarshal(parts[2], &counts) != nil {
				continue
			}
			sum := 0
			for _, n := range counts {
				sum += n
			}
			echoes = append(echoes, fmt.Sprintf("%s x%d", name, sum))
		}
		for i, s := range f.Sources {
			if i == 5 {
				break
			}
			sources = append(sources, fmt.Sprintf("%s %s%%", s.Name, whole(s.Damage/max(1, f.Damage)*100)))
		}
		var auras []string
		for _, raw := range f.Auras {
			var parts []json.RawMessage // spell, name, 1 on the target, 1 a debuff, seconds, stacks, 1 from you
			var name string
			var on int
			var seconds float64
			if len(auras) == 20 || json.Unmarshal(raw, &parts) != nil || len(parts) < 5 || json.Unmarshal(parts[1], &name) != nil || json.Unmarshal(parts[2], &on) != nil || json.Unmarshal(parts[4], &seconds) != nil {
				continue
			}
			if on == 1 {
				name += " (target)"
			}
			auras = append(auras, fmt.Sprintf("%s %s%%", name, whole(seconds/max(1, f.Seconds)*100)))
		}
		row := []string{time.Unix(f.At, 0).Format("2006-01-02 15:04"), f.Char, f.Class, strconv.Itoa(f.Level), whole(gearOf(f)), strconv.Itoa(f.Torment), f.Zone, f.Target, yes(f.Boss), yes(f.Test), yes(f.Killed), yes(f.Changed),
			strconv.Itoa(f.Players), whole(f.Seconds), whole(f.Damage), whole(f.DPS), whole(f.Share * 100), f.Setup, build.Talents, strings.Join(echoes, "; "), strings.Join(sources, "; "), strings.Join(auras, "; ")}
		for i, cell := range row {
			if cell != "" && strings.ContainsRune("=+-@\t", rune(cell[0])) {
				row[i] = "'" + cell // a spreadsheet would take it for a formula
			}
		}
		w.Write(row)
	}
	w.Flush()
	return out.Bytes()
}
