package main

import (
	"fmt"
	"io"
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"sort"
	"strings"
)

// Updates while the game is open. The game reads an addon's .toc, with the list of its files, only when it starts, and
// it only finds files that were there at that moment. What a /reload in the game reads again is what those files say.
// So an update can go in while somebody plays, as long as it doesn't bring new files. The others wait until the game
// is closed. EbonForge never types anything into the game, it only says when a /reload is due.

type playing struct {
	reload map[string]bool  // updated since the game was started, so these take a /reload
	unseen map[string]bool  // installed since then: the game doesn't know them before its next start
	later  map[string]*plan // downloaded, and waiting until the game is closed
	why    map[string]string
	wanted map[string]bool // somebody clicked on their update, so they go in even if updates aren't automatic
}

func newPlaying() playing {
	return playing{map[string]bool{}, map[string]bool{}, map[string]*plan{}, map[string]string{}, map[string]bool{}}
}

func (a *app) gameOpen() bool { return gameRunning(playable(a.game())) }

// What a .toc says that means something to the game. The rest, like the title and the version, is only to look at. X-List
// is the code of the list of files in Moophisto's addons: they compare it after a /reload, to notice half an update.
var tocKeys = set("interface optionaldeps loadondemand loadwith loadmanagers savedvariables savedvariablespercharacter defaultstate x-list")

// tocCore is the part of a .toc that the game goes by until it's started anew: which files, in which order, what they
// need, and what gets saved.
func tocCore(text string) string {
	var keys, files []string
	for _, line := range strings.Split(strings.TrimPrefix(text, "\uFEFF"), "\n") {
		line = strings.TrimSpace(line)
		if m := tocLine.FindStringSubmatch(line); m != nil {
			key := strings.ToLower(m[1])
			if tocKeys[key] || strings.HasPrefix(key, "dep") || strings.HasPrefix(key, "requireddep") {
				keys = append(keys, key+": "+strings.Join(strings.FieldsFunc(m[2], func(r rune) bool { return r == ',' || r == ' ' || r == '\t' }), " "))
			}
		} else if line != "" && line[0] != '#' {
			files = append(files, strings.ToLower(strings.ReplaceAll(line, `\`, "/")))
		}
	}
	sort.Strings(keys)
	return strings.Join(keys, "\n") + "\n\n" + strings.Join(files, "\n")
}

// whyWait says why an update can't go in while the game is open. It's empty when a /reload in the game is enough.
func (a *app) whyWait(p *plan, in *installed, skip []string) string {
	addons := addonsDir(a.game())
	stays, lazy, list := map[string]bool{}, false, ""
	for _, one := range p.pack.Parts {
		if contains(skip, one.Name) {
			continue
		}
		stays[strings.ToLower(one.Name)] = true
		dir, _ := inDir(addons, one.Name)
		ours := false
		for name := range in.Folders {
			ours = ours || strings.EqualFold(name, one.Name)
		}
		if dir == "" || !ours {
			return "it brings a new folder"
		}
		there := map[string]string{} // the files that the game has seen, by their names in small letters
		filepath.WalkDir(dir, func(file string, d fs.DirEntry, err error) error {
			if rel, bad := filepath.Rel(dir, file); err == nil && bad == nil && !d.IsDir() {
				there[strings.ToLower(filepath.ToSlash(rel))] = file
			}
			return nil
		})
		for _, f := range one.files {
			key := strings.ToLower(f.rel)
			ext := path.Ext(key)
			if ext == "" || ext == ".txt" || ext == ".md" { // for people, the game doesn't read these
				continue
			}
			old, known := there[key]
			if !known {
				return "it brings new files"
			}
			if ext == ".toc" && !strings.Contains(key, "/") {
				before, err := os.ReadFile(old)
				r, bad := f.entry.Open()
				if err != nil || bad != nil {
					return "its list of files can't be read"
				}
				after, _ := io.ReadAll(io.LimitReader(r, 256<<10))
				r.Close()
				if tocCore(string(before)) != tocCore(string(after)) {
					list = "its list of files has changed" // new files are the plainer reason, and may still turn up
				}
				lazy = lazy || parseToc(string(after))["loadondemand"] == "1"
			}
		}
	}
	if list != "" {
		return list
	}
	for name := range in.Folders {
		if !stays[strings.ToLower(name)] {
			return "one of its folders is gone"
		}
	}
	if lazy && len(stays) > 1 { // these would come from the new version while the rest is still the old one
		return "the game loads parts of it later"
	}
	return ""
}

// wait puts a download aside until the game is closed.
func (a *app) wait(p *plan, why string) {
	a.change(func() {
		if old := a.during.later[p.For]; old != nil && old != p {
			old.close()
		}
		a.during.later[p.For], a.during.why[p.For] = p, why
	})
	a.note("note", "%s %s waits until you close the game, because %s.", p.Name, p.Label, why)
}

// putAside gives back what was downloaded for an addon while the game was open. still: it goes on waiting.
func (a *app) putAside(id string, open bool) (p *plan, still bool) {
	a.mu.Lock()
	defer a.mu.Unlock()
	p = a.during.later[id]
	if p == nil {
		return nil, false
	}
	v, known := a.newest[id]
	old := known && v.ID != p.version || a.s.Addons[id] == nil // there's an even newer one, or somebody has removed it
	if open && !old {
		return nil, true
	}
	delete(a.during.later, id)
	delete(a.during.why, id)
	if old {
		p.close()
		return nil, false
	}
	return p, false
}

// want remembers what somebody has clicked on while the game was open.
func (a *app) want(ids []string) {
	if a.gameOpen() {
		a.change(func() {
			for _, id := range ids {
				a.during.wanted[id] = true
			}
		})
	}
}

// gameClosed forgets what only counts until the game's next start, and says which updates go in now.
func (a *app) gameClosed() []string {
	a.mu.Lock()
	auto := a.s.Auto
	a.mu.Unlock()
	var ids []string
	if auto {
		ids = a.outdated(false)
	}
	a.change(func() {
		for id := range a.during.wanted {
			if a.s.Addons[id] != nil && !contains(ids, id) {
				ids = append(ids, id)
			}
		}
		a.during.reload, a.during.unseen, a.during.wanted = map[string]bool{}, map[string]bool{}, map[string]bool{}
	})
	return ids
}

// arrived is told about everything that was put into the game's folder. restart: why a /reload isn't enough for it. It
// returns what the log says about it.
func (a *app) arrived(id string, before *installed, restart string) string {
	if !a.gameOpen() {
		return ""
	}
	words := ""
	a.change(func() {
		if before == nil || restart != "" || a.during.unseen[id] {
			a.during.unseen[id] = true
			delete(a.during.reload, id)
			words = " The game has it at its next start."
		} else {
			a.during.reload[id] = true
			words = " Type /reload in the game to use it."
		}
	})
	return words
}

// dropLater deletes the downloads that never got their turn, when EbonForge ends.
func (a *app) dropLater() {
	a.mu.Lock()
	defer a.mu.Unlock()
	for id, p := range a.during.later {
		p.close()
		delete(a.during.later, id)
	}
}

func (a *app) waitsFor(id string) string {
	if a.during.later[id] == nil {
		return ""
	}
	return fmt.Sprint(a.during.why[id])
}
