package main

import (
	"context"
	"encoding/json"
	"io"
	"math"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

// How many people use an addon. GitHub knows how often its files were downloaded. Moophisto's own addons also count their
// players inside the game, through a hidden chat channel, and save the numbers with their settings, so EbonForge only has
// to read them there. It never sends anything about anybody.

// Downloads

const (
	countAgain  = 20 * time.Hour // GitHub is asked about each project once a day
	countAtOnce = 20             // GitHub allows 60 questions an hour, and the installs need some of them
)

// tally is how often the files of a project were downloaded, all releases together.
type tally struct {
	When  time.Time      `json:"when"`
	Files map[string]int `json:"files"`
}

func loadTallies(dir string) map[string]tally {
	found := map[string]tally{}
	if data, err := os.ReadFile(filepath.Join(dir, "downloads.json")); err == nil {
		json.Unmarshal(data, &found)
	}
	if found == nil {
		found = map[string]tally{}
	}
	return found
}

// downloads asks how often the files of all releases were downloaded.
func (g *github) downloads(ctx context.Context, repo string) (map[string]int, error) {
	resp, err := g.get(ctx, g.api+"/repos/"+repo+"/releases?per_page=100", true)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	var releases []struct {
		Assets []struct {
			Name  string `json:"name"`
			Count int    `json:"download_count"`
		} `json:"assets"`
	}
	if err := json.NewDecoder(io.LimitReader(resp.Body, 16<<20)).Decode(&releases); err != nil {
		return nil, plainNetError(err)
	}
	files := map[string]int{}
	for _, release := range releases {
		for _, file := range release.Assets {
			files[file.Name] += max(0, file.Count)
		}
	}
	return files, nil
}

// count looks up the downloads that were counted the longest time ago. It works beside everything else, and gives up
// quietly when GitHub has had enough.
func (a *app) count(ctx context.Context) {
	if !a.counting.TryLock() {
		return
	}
	defer a.counting.Unlock()
	a.mu.Lock()
	var repos []string
	last := func(repo string) time.Time { return a.tallies[strings.ToLower(repo)].When }
	for _, e := range a.cat.Addons {
		if !contains(repos, e.Repo) && time.Since(last(e.Repo)) > countAgain {
			repos = append(repos, e.Repo)
		}
	}
	sort.SliceStable(repos, func(i, j int) bool { return last(repos[i]).Before(last(repos[j])) })
	a.mu.Unlock()
	if time.Since(a.countedAt) < time.Hour {
		return
	}
	a.countedAt = time.Now()
	for i, repo := range repos {
		if i == countAtOnce {
			break
		}
		files, err := a.gh.downloads(ctx, repo)
		if err != nil && err != errGone {
			return
		}
		a.change(func() {
			name := strings.ToLower(repo)
			if err == errGone {
				files = a.tallies[name].Files // nothing new, and no reason to ask again today
			}
			a.tallies[name] = tally{time.Now(), files}
			if data, err := json.Marshal(a.tallies); err == nil {
				writeFile(filepath.Join(a.dir, "downloads.json"), data)
			}
		})
		select {
		case <-ctx.Done():
			return
		case <-time.After(a.countPause):
		}
	}
}

// downloadsOf is the number for an addon: of all files, or of those with its name when several addons share a project.
// The caller holds the lock.
func (a *app) downloadsOf(e *entry) int {
	files := a.tallies[strings.ToLower(e.Repo)].Files
	if files == nil {
		return e.Downloads
	}
	shared := false
	for i := range a.cat.Addons {
		other := &a.cat.Addons[i]
		shared = shared || other.ID != e.ID && strings.EqualFold(other.Repo, e.Repo)
	}
	return max(e.Downloads, sumOf(files, shared, e.Folder)) // it can only become more
}

func sumOf(files map[string]int, only bool, name string) int {
	sum := 0
	for file, count := range files {
		if !only || strings.HasPrefix(strings.ToLower(file), strings.ToLower(name)) {
			sum += count
		}
	}
	return sum
}

// Players

// players is what one of Moophisto's addons has counted in the game.
type players struct {
	Online int       `json:"online"`
	Ever   int       `json:"ever"`          // a good guess of all players that there have ever been
	When   time.Time `json:"when,omitzero"` // when Online was counted. Zero: an older version of the addon doesn't save it
}

// the folder of each addon, and its letter in the numbers that they share
var herds = map[string]string{"BullNecessities": "B", "DungeonLockoutCountdown": "C", "FrostveilFinder": "F", "MooRanks": "M", "MoophistosTradesmanPanel": "T"}

const savedAtMost = 64 << 20 // a file with saved settings that's larger isn't read

var (
	sketchLine = regexp.MustCompile(`\["([A-Z])"\]\s*=\s*"([^"]*)"`)
	liveLine   = regexp.MustCompile(`\["(at|[A-Z])"\]\s*=\s*([0-9]{1,12})\b`)
)

// savedTable returns what's inside of the first table with this name.
func savedTable(text, name string) string {
	start := regexp.MustCompile(`\["` + name + `"\]\s*=\s*\{`).FindStringIndex(text)
	if start == nil {
		return ""
	}
	depth, quoted := 1, false
	for i := start[1]; i < len(text); i++ {
		switch c := text[i]; {
		case quoted && c == '\\':
			i++
		case c == '"':
			quoted = !quoted
		case quoted:
		case c == '{':
			depth++
		case c == '}':
			if depth--; depth == 0 {
				return text[start[1]:i]
			}
		}
	}
	return ""
}

// readHerds reads the numbers that the addons have saved, for all accounts of this game. The key is an addon's folder.
func readHerds(game string) map[string]players {
	sketches := map[string][]int{}
	live, at := map[string]int{}, int64(0)
	dir := game
	for _, name := range []string{"WTF", "Account"} {
		if dir, _ = inDir(dir, name); dir == "" {
			return nil
		}
	}
	accounts, _ := os.ReadDir(dir)
	for _, account := range accounts {
		saved, _ := inDir(filepath.Join(dir, account.Name()), "SavedVariables")
		if saved == "" {
			continue
		}
		for folder := range herds {
			file, _ := inDir(saved, folder+".lua")
			info, err := os.Stat(file)
			if file == "" || err != nil || info.IsDir() || info.Size() > savedAtMost {
				continue
			}
			data, err := os.ReadFile(file)
			if err != nil {
				continue
			}
			herd := savedTable(string(data), "herd")
			// the first version of the addons saves "sketch". It believed every line in the chat, so its numbers only count when they can be right.
			for name, most := range map[string]int{"sketch": 500, "sketch2": 50000} {
				for _, one := range sketchLine.FindAllStringSubmatch(savedTable(herd, name), -1) {
					if sketch := unpackSketch(one[2]); sketch != nil && guessPlayers(sketch) <= most {
						sketches[one[1]] = mergeSketch(sketches[one[1]], sketch)
					}
				}
			}
			now, when := map[string]int{}, int64(0)
			for _, one := range liveLine.FindAllStringSubmatch(savedTable(herd, "live"), -1) {
				number, _ := strconv.ParseInt(one[2], 10, 64)
				if one[1] == "at" {
					when = number
				} else {
					now[one[1]] = int(min(number, 100000))
				}
			}
			if when > at && when < time.Now().Unix()+86400 {
				live, at = now, when
			}
		}
	}
	found := map[string]players{}
	for folder, letter := range herds {
		if sketch := sketches[letter]; sketch != nil {
			one := players{Ever: guessPlayers(sketch)}
			if at > 0 {
				one.Online, one.When = live[letter], time.Unix(at, 0)
			}
			one.Ever = max(one.Ever, one.Online)
			found[folder] = one
		}
	}
	return found
}

// The guess of all players comes from 256 numbers with five bits each, six bits in every letter, see Herd.lua. This way of
// counting is known as HyperLogLog.

const (
	sketchParts = 256
	sketchABC   = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"
)

func unpackSketch(text string) []int {
	if len(text) != (sketchParts*5+5)/6 {
		return nil
	}
	list := make([]int, 0, sketchParts)
	value, bits := 0, 0
	for i := range len(text) {
		letter := strings.IndexByte(sketchABC, text[i])
		if letter < 0 {
			return nil
		}
		value, bits = value<<6|letter, bits+6
		for bits >= 5 && len(list) < sketchParts {
			bits -= 5
			height := value >> bits
			if height > 16 { // nobody has that in a world of this size, see Herd.lua
				height = 0
			}
			list = append(list, height)
			value &= 1<<bits - 1
		}
	}
	return list
}

func mergeSketch(one, other []int) []int {
	if one == nil {
		return other
	}
	for i := range one {
		one[i] = max(one[i], other[i])
	}
	return one
}

func guessPlayers(list []int) int {
	sum, none := 0.0, 0
	for _, height := range list {
		sum += math.Pow(2, -float64(height))
		if height == 0 {
			none++
		}
	}
	parts := float64(sketchParts)
	guess := 0.7213 / (1 + 1.079/parts) * parts * parts / sum
	if guess <= 2.5*parts && none > 0 {
		guess = parts * math.Log(parts/float64(none))
	}
	return max(1, int(guess+0.5))
}
