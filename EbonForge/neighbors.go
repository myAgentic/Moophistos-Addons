package main

import (
	"archive/zip"
	"cmp"
	"errors"
	"fmt"
	"hash/fnv"
	"io/fs"
	"os"
	"path/filepath"
	"slices"
	"sort"
	"strings"
	"sync"
	"time"
)

// What else is in the AddOns folder: addons that EbonForge didn't install, whether all of them get along (see compat.go),
// and taking any of them out or putting it back.

// otherAddon is one that EbonForge doesn't look after.
type otherAddon struct {
	Folder  string   `json:"folder"`
	Title   string   `json:"title"`
	Version string   `json:"version"`
	Folders []string `json:"folders"` // everything that belongs to it
	Known   bool     `json:"known"`   // it's in the list, so EbonForge could look after it
	Empty   bool     `json:"empty"`   // there is no addon in this folder
	Broken  bool     `json:"broken"`  // there is one, but the game can't find it
	Kept    string   `json:"kept"`    // why EbonForge leaves it alone
}

// removedAddon was taken out and can come back.
type removedAddon struct {
	Key     string     `json:"key"`
	Name    string     `json:"name"`
	File    string     `json:"file"` // its copy, inside of the backups folder
	Folders []string   `json:"folders"`
	When    time.Time  `json:"when"`
	ID      string     `json:"id,omitempty"`      // the addon that EbonForge looked after
	Was     *installed `json:"was,omitempty"`     // everything about it
	Part    bool       `json:"part,omitempty"`    // it's only a part of that addon, and the rest stayed
	Version string     `json:"version,omitempty"` // which version that addon had
}

const keepRemoved = 20

// known are the facts about a folder, as long as nothing in it changes.
type known struct {
	sign uint64
	*facts
}

// neighbors is what the comparison has found out. app.mu guards it, and nothing in it ever changes afterwards.
type neighbors struct {
	facts   map[string]known // by the folder in small letters; the facts are nil where there is no addon
	clashes []clash
	others  []otherAddon
	needed  map[string][]string // folder in small letters -> the folders of the addons that can't do without it
	read    int                 // how many addons were compared
}

// recompare lets the comparison run again soon, beside whatever else is going on.
func (a *app) recompare() {
	select {
	case a.again <- struct{}{}:
	default: // it's about to start anyway
	}
}

func (a *app) keepComparing() {
	for range a.again {
		a.compareAll()
	}
}

// signature changes when anything in a folder does.
func signature(dir string) uint64 {
	sum := fnv.New64a()
	everyFile(dir, func(file string, d fs.DirEntry) {
		if info, err := d.Info(); err == nil {
			fmt.Fprintln(sum, file, info.Size(), info.ModTime().UnixNano())
		}
	})
	return sum.Sum64()
}

// addonFolders lists what the game would look at, without its own Blizzard_ parts.
func addonFolders(addons string) []string {
	entries, _ := os.ReadDir(addons)
	var names []string
	for _, e := range entries {
		info, err := os.Stat(filepath.Join(addons, e.Name())) // follows links
		if err == nil && info.IsDir() && !strings.HasPrefix(e.Name(), ".") && !strings.HasPrefix(strings.ToLower(e.Name()), "blizzard_") {
			names = append(names, e.Name())
		}
	}
	return names
}

// readFolder reads an addon in the game. Files that are too strange to be read don't stop anything.
func readFolder(dir string) (f *facts) {
	name := filepath.Base(dir)
	defer func() {
		if problem := recover(); problem != nil {
			f = &facts{Folder: name, Title: name}
		}
	}()
	if f = readFacts(name, diskSource(dir)); f != nil {
		f.Own = protected(name)
	}
	return f
}

// compareAll reads every addon that has changed, and compares all of them.
func (a *app) compareAll() {
	a.comparing.Lock()
	defer a.comparing.Unlock()
	game := a.game()
	if game == "" {
		a.change(func() { a.around = neighbors{} })
		return
	}
	addons := addonsDir(game)
	folders := addonFolders(addons)
	a.mu.Lock()
	before := a.around.facts
	a.mu.Unlock()

	now := make([]known, len(folders))
	todo := make(chan int)
	var group sync.WaitGroup
	for range 4 {
		group.Add(1)
		go func() {
			defer group.Done()
			for i := range todo {
				dir := filepath.Join(addons, folders[i])
				sign := signature(dir)
				if old, ok := before[strings.ToLower(folders[i])]; ok && old.sign == sign {
					now[i] = old
					continue
				}
				now[i] = known{sign, readFolder(dir)}
			}
		}()
	}
	for i := range folders {
		todo <- i
	}
	close(todo)
	group.Wait()

	next := neighbors{facts: map[string]known{}, needed: map[string][]string{}}
	var all []*facts
	for i, one := range now {
		next.facts[strings.ToLower(folders[i])] = one
		if one.facts == nil {
			continue
		}
		all = append(all, one.facts)
		if !one.Own {
			next.read++
		}
		for _, need := range one.Needs {
			next.needed[strings.ToLower(need)] = append(next.needed[strings.ToLower(need)], one.Folder)
		}
	}
	next.clashes = vet(all)
	next.others = a.others(next.facts, folders, addons)
	a.change(func() {
		if a.s.Game == game {
			a.around = next
		}
	})
}

// others puts the folders that EbonForge doesn't look after together into addons.
func (a *app) others(read map[string]known, folders []string, addons string) []otherAddon {
	byName := map[string]*facts{}
	for name, one := range read {
		if one.facts != nil {
			byName[name] = one.facts
		}
	}
	inList := map[string]bool{}
	groups := map[string][]string{}
	a.mu.Lock()
	for _, e := range a.cat.Addons {
		inList[strings.ToLower(e.Folder)] = true
	}
	for _, folder := range folders {
		if protected(folder) || a.managerOf(folder) != "" {
			continue
		}
		key := strings.ToLower(folder)
		if f := byName[key]; f != nil && !inList[key] {
			key = family(f, byName)
		}
		groups[key] = append(groups[key], folder)
	}
	a.mu.Unlock()
	list := []otherAddon{}
	for key, group := range groups {
		sort.Slice(group, func(i, j int) bool { // the main one first
			if x, y := strings.ToLower(group[i]) == key, strings.ToLower(group[j]) == key; x != y {
				return x
			}
			return len(group[i]) < len(group[j]) || len(group[i]) == len(group[j]) && group[i] < group[j]
		})
		one := otherAddon{Folder: group[0], Title: group[0], Folders: group, Known: inList[strings.ToLower(group[0])]}
		if f := byName[strings.ToLower(group[0])]; f != nil {
			one.Title, one.Version, one.Broken = f.Title, f.Version, f.Broken != ""
		} else {
			one.Empty = true
		}
		for _, folder := range group {
			if err := handsOff(filepath.Join(addons, folder)); err != nil && one.Kept == "" {
				one.Kept = err.Error()
			}
		}
		list = append(list, one)
	}
	slices.SortFunc(list, func(a, b otherAddon) int {
		return cmp.Or(strings.Compare(strings.ToLower(a.Title), strings.ToLower(b.Title)), strings.Compare(a.Folder, b.Folder))
	})
	return list
}

// wouldClash tells what a download would do to the addons that are there. id is the addon that it belongs to.
func (a *app) wouldClash(p *pack, id string, needs []string) []clash {
	a.compareAll()
	var all []*facts
	var fresh, comes []string
	for _, one := range p.Parts {
		if f := readFacts(one.Name, one.source()); f != nil {
			all, fresh = append(all, f), append(fresh, one.Name)
		}
	}
	for _, need := range needs { // what gets installed along with it
		if other, ok := a.target(need); ok {
			comes = append(comes, other.Folder)
		}
	}
	a.mu.Lock()
	gone := fresh // these folders get replaced
	if in := a.s.Addons[id]; in != nil {
		for folder := range in.Folders {
			gone = append(gone, folder)
		}
	}
	for name, one := range a.around.facts {
		if one.facts != nil && !contains(gone, name) {
			all = append(all, one.facts)
		}
	}
	a.mu.Unlock()
	found := []clash{}
	for _, c := range vet(all) {
		for _, folder := range c.Folders {
			if contains(fresh, folder) && !(c.Kind == "needs" && contains(comes, c.Need)) {
				found = append(found, c)
				break
			}
		}
	}
	return found
}

// takeOut moves folders out of the game. A copy stays in the backups under that id, and putBack brings it back.
func (a *app) takeOut(id string, folders []string, info backupInfo, gone removedAddon) error {
	addons := addonsDir(a.game())
	stage, err := a.stage(addons)
	if err != nil {
		return err
	}
	defer os.RemoveAll(stage)
	var moves []move
	var there []string
	for _, folder := range folders {
		if old, _ := inDir(addons, folder); old != "" {
			if err := handsOff(old); err != nil {
				return err
			}
			there, gone.Folders = append(there, old), append(gone.Folders, filepath.Base(old))
			moves = append(moves, move{old, filepath.Join(stage, "old", filepath.Base(old))})
		}
	}
	gone.File, err = a.backup(id, there, info)
	if err != nil {
		return fmt.Errorf("a copy couldn't be saved first: %w", plainFileError(err))
	}
	if err := swap(moves); err != nil {
		return err
	}
	a.change(func() {
		if in := a.s.Addons[gone.ID]; in != nil && gone.Part {
			for _, folder := range folders {
				delete(in.Folders, folder)
				in.Skip = append(in.Skip, folder)
			}
		} else {
			delete(a.s.Addons, gone.ID)
		}
		if gone.File != "" {
			sort.Strings(gone.Folders)
			gone.Key, gone.When = randomKey(6), time.Now()
			a.s.Removed = append([]removedAddon{gone}, a.s.Removed...)
			if len(a.s.Removed) > keepRemoved {
				a.s.Removed = a.s.Removed[:keepRemoved]
			}
		}
		a.save()
	})
	if len(there) > 0 {
		a.note("ok", "Removed %s. You can put it back under My addons. Its settings are still in the game's WTF folder.", gone.Name)
	}
	return nil
}

// titleOf is what an addon calls itself, or else the name of its folder.
func (a *app) titleOf(folder string) string {
	a.mu.Lock()
	defer a.mu.Unlock()
	if one := a.around.facts[strings.ToLower(folder)]; one.facts != nil {
		return one.Title
	}
	return folder
}

// remove takes out an addon that EbonForge looks after. With parts it's only those, and updates leave them out from
// then on.
func (a *app) remove(id string, parts []string) error {
	a.mu.Lock()
	in := a.s.Addons[id]
	var folders []string
	if in != nil {
		for name := range in.Folders {
			if len(parts) == 0 || contains(parts, name) {
				folders = append(folders, name)
			}
		}
	}
	a.mu.Unlock()
	if in == nil || len(folders) == 0 {
		return errors.New("that isn't there any more")
	}
	sort.Strings(folders)
	info := backupInfo{in.Version, in.Label}
	if len(folders) == len(in.Folders) {
		return a.takeOut(id, folders, info, removedAddon{Name: in.Name, ID: id, Was: in})
	}
	a.mu.Lock()
	suite := a.cat.find(id)
	a.mu.Unlock()
	if suite != nil && len(suite.Modules) > 0 && contains(folders, suite.Folder) {
		return a.breakUp(id, in, folders, info)
	}
	name := a.titleOf(folders[0])
	if len(folders) > 1 {
		name = fmt.Sprintf("%d parts of %s", len(folders), in.Name)
	}
	return a.takeOut("own:"+folders[0], folders, info, removedAddon{Name: name, ID: id, Part: true, Version: in.Version})
}

// breakUp takes out a suite, but not all of its modules. The ones that stay are standalones from then on.
func (a *app) breakUp(id string, in *installed, folders []string, info backupInfo) error {
	was := *in
	was.Folders = map[string]map[string]uint32{}
	stay := map[string]map[string]uint32{}
	a.mu.Lock()
	for name, sums := range in.Folders {
		if contains(folders, name) {
			was.Folders[name] = sums
		} else {
			stay[name] = sums
		}
	}
	a.mu.Unlock()
	if err := a.takeOut(id, folders, info, removedAddon{Name: in.Name, ID: id, Was: &was}); err != nil {
		return err
	}
	addons := addonsDir(a.game())
	a.change(func() {
		for name, sums := range stay {
			if one := a.cat.moduleIn(id, name); one != nil {
				a.s.Addons[one.ID] = &installed{Name: one.Name, Repo: in.Repo, Version: in.Version, Label: cmp.Or(versionIn(filepath.Join(addons, name)), in.Label), When: in.When,
					Auto: in.Auto, Folders: map[string]map[string]uint32{name: sums}, Checked: in.Checked, Scanned: in.Scanned}
			}
		}
		a.save()
	})
	return nil
}

// removeOther takes out folders that EbonForge didn't install. main is the one that gives them their name.
func (a *app) removeOther(main string, folders []string) error {
	addons := addonsDir(a.game())
	if len(folders) == 0 {
		return errors.New("nothing was chosen")
	}
	if !contains(folders, main) {
		main = folders[0]
	}
	for _, folder := range folders {
		there := ""
		if validPiece(folder) && !strings.ContainsAny(folder, `/\`) {
			there, _ = inDir(addons, folder)
		}
		a.mu.Lock()
		by := a.managerOf(folder)
		a.mu.Unlock()
		switch {
		case protected(folder):
			return fmt.Errorf("%s belongs to the game, so it stays", folder)
		case by != "":
			return fmt.Errorf("%s is part of an addon that EbonForge looks after. Remove that one instead", folder)
		case there == "":
			return fmt.Errorf("there is no folder %s in AddOns any more", folder)
		}
	}
	return a.takeOut("own:"+main, folders, backupInfo{Label: "removed"}, removedAddon{Name: a.titleOf(main)})
}

// unpackBackup puts the content of a saved copy into a new folder and returns what is in it, like installed.Folders.
func unpackBackup(z *zip.Reader, dir string) (map[string]map[string]uint32, error) {
	folders := map[string]map[string]uint32{}
	for _, entry := range z.File {
		name, bad := cleanName(entry.Name)
		if bad || name == "" {
			return nil, errOutside
		}
		top, rel, _ := strings.Cut(name, "/")
		if folders[top] == nil {
			folders[top] = map[string]uint32{}
		}
		target := filepath.Join(dir, filepath.FromSlash(name))
		if strings.HasSuffix(entry.Name, "/") {
			if err := os.MkdirAll(target, 0o755); err != nil {
				return nil, err
			}
			continue
		}
		sum, err := unpackFile(entry, target)
		if err != nil {
			return nil, err
		}
		folders[top][rel] = sum
	}
	return folders, nil
}

// putBack brings an addon back that was removed.
func (a *app) putBack(key string) error {
	var gone *removedAddon
	a.mu.Lock()
	for _, one := range a.s.Removed {
		if one.Key == key {
			gone = &one
		}
	}
	a.mu.Unlock()
	if gone == nil {
		return errors.New("this one isn't in the list any more")
	}
	if !filepath.IsLocal(filepath.FromSlash(gone.File)) {
		return errOutside
	}
	file := filepath.Join(a.dir, "backups", filepath.FromSlash(gone.File))
	z, err := zip.OpenReader(file)
	if err != nil {
		return errors.New("its copy is gone or damaged")
	}
	defer z.Close()
	addons := addonsDir(a.game())
	stage, err := a.stage(addons)
	if err != nil {
		return err
	}
	defer os.RemoveAll(stage)
	folders, err := unpackBackup(&z.Reader, filepath.Join(stage, "new"))
	if err != nil {
		return err
	}
	var moves []move
	for name := range folders {
		if there, _ := inDir(addons, name); there != "" {
			return fmt.Errorf("there is a folder %s in AddOns again. Remove that one first", name)
		}
		moves = append(moves, move{filepath.Join(stage, "new", name), filepath.Join(addons, name)})
	}
	if err := swap(moves); err != nil {
		return err
	}
	z.Close()
	os.Remove(file) // its content is back at work
	older := false
	a.change(func() {
		in := a.s.Addons[gone.ID]
		if gone.Part && in != nil {
			for name, sums := range folders {
				in.Folders[name] = sums
				in.Skip = without(in.Skip, name)
			}
			older = in.Version != gone.Version && in.Repo != ""
		} else if gone.Was != nil && in == nil {
			a.s.Addons[gone.ID] = gone.Was
		}
		a.keepOnly(func(one removedAddon) bool { return one.Key != key })
		a.save()
	})
	a.note("ok", "Put %s back.", gone.Name)
	if older { // the rest of the addon had an update in the meantime
		a.install(gone.ID, true)
	}
	return nil
}

func without(list []string, word string) []string {
	var kept []string
	for _, one := range list {
		if !strings.EqualFold(one, word) {
			kept = append(kept, one)
		}
	}
	return kept
}

// keepOnly shortens the list of removed addons. The caller holds the lock.
func (a *app) keepOnly(good func(removedAddon) bool) {
	var kept []removedAddon
	for _, one := range a.s.Removed {
		if good(one) {
			kept = append(kept, one)
		}
	}
	a.s.Removed = kept
}

// dropLost forgets removed addons whose copy isn't there any more.
func (a *app) dropLost() {
	a.mu.Lock()
	defer a.mu.Unlock()
	before := len(a.s.Removed)
	a.keepOnly(func(one removedAddon) bool {
		_, err := os.Stat(filepath.Join(a.dir, "backups", filepath.FromSlash(one.File)))
		return err == nil
	})
	if len(a.s.Removed) != before {
		a.save()
	}
}

// fix puts an addon where the game finds it, after somebody has unpacked it the wrong way: its folder gets the right
// name, or what lies one folder too deep comes up.
func (a *app) fix(folder string) error {
	addons := addonsDir(a.game())
	dir, _ := inDir(addons, folder)
	if dir == "" || protected(folder) || !validPiece(folder) {
		return fmt.Errorf("there is no folder %s in AddOns any more", folder)
	}
	if err := handsOff(dir); err != nil {
		return err
	}
	f := readFolder(dir)
	if f == nil || f.Broken == "" {
		return fmt.Errorf("%s has changed in the meantime", folder)
	}
	stage, err := a.stage(addons)
	if err != nil {
		return err
	}
	defer os.RemoveAll(stage)
	aside := filepath.Join(stage, "old", filepath.Base(dir))
	moves := []move{{dir, aside}} // first, because the addon in it can have the same name
	for _, name := range f.Real {
		if protected(name) || !validPiece(name) {
			return fmt.Errorf("an addon can't be called %s", name)
		}
		if there, _ := inDir(addons, name); there != "" && !strings.EqualFold(name, folder) {
			return fmt.Errorf("there is a folder %s in AddOns already. Remove one of the two", name)
		}
		from := aside
		if f.Deep {
			from = filepath.Join(aside, name)
		}
		moves = append(moves, move{from, filepath.Join(addons, name)})
	}
	if f.Deep { // whatever lay beside it doesn't come along
		if _, err := a.backup("own:"+folder, []string{dir}, backupInfo{Label: "moved"}); err != nil {
			return fmt.Errorf("a copy couldn't be saved first: %w", plainFileError(err))
		}
	}
	if err := swap(moves); err != nil {
		return err
	}
	if f.Deep {
		a.note("ok", "Moved %s right into AddOns, so the game finds it.", shortList(f.Real))
	} else {
		a.note("ok", "The folder %s is called %s now, so the game finds the addon.", folder, f.Real[0])
	}
	return nil
}
