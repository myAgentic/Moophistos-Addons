package main

import (
	"archive/zip"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
	"time"
)

// Putting addons into the game folder. New files are prepared next to the AddOns folder and then moved in as a whole,
// so there is never half an addon in there. What was there before is kept as a zip in the launcher's own folder.
// Nothing outside Interface/AddOns is touched here (silence.go has the one exception), above all not WTF, where the game keeps everyone's settings.

const keepBackups = 2

type backupInfo struct {
	Version string `json:"version"`
	Label   string `json:"label"`
}

func plainFileError(err error) error {
	var where *fs.PathError
	var link *os.LinkError
	name := ""
	if errors.As(err, &where) {
		name = filepath.Base(where.Path)
	} else if errors.As(err, &link) {
		name = filepath.Base(link.Old)
	} else {
		return err
	}
	if refused(err) {
		if runtime.GOOS == "windows" {
			return fmt.Errorf("Windows didn't allow changing %s. Close the game and try again. If the game is in Program Files, move it somewhere else or run EbonForge as administrator", name)
		}
		return fmt.Errorf("no permission to change %s", name)
	}
	if strings.Contains(err.Error(), "no space left") || strings.Contains(err.Error(), "not enough space") {
		return errors.New("the disk is full")
	}
	return err
}

// refused: no permission, or another program has the file open
func refused(err error) bool {
	return errors.Is(err, fs.ErrPermission) || strings.Contains(err.Error(), "used by another process")
}

type move struct{ from, to string }

// swap carries out moves, or takes all of them back if one fails.
func swap(moves []move) error {
	for i, m := range moves {
		err := os.MkdirAll(filepath.Dir(m.to), 0o755)
		if err == nil {
			err = rename(m.from, m.to)
		}
		if err != nil {
			for j := i - 1; j >= 0; j-- {
				if back := rename(moves[j].to, moves[j].from); back != nil {
					return fmt.Errorf("%w (and %s could not be put back: %v)", err, filepath.Base(moves[j].from), back)
				}
			}
			return err
		}
	}
	return nil
}

// rename tries again for a moment, because virus scanners like to hold on to files that were just written.
func rename(from, to string) error {
	var err error
	for i := range 6 {
		if err = os.Rename(from, to); err == nil || !refused(err) {
			return err
		}
		time.Sleep(time.Duration(50*(i+1)) * time.Millisecond)
	}
	return err
}

// handsOff refuses folders that somebody works on: links to elsewhere and git projects.
func handsOff(dir string) error {
	info, err := os.Lstat(dir)
	if err != nil {
		return err
	}
	if info.Mode()&(fs.ModeSymlink|fs.ModeIrregular) != 0 {
		return fmt.Errorf("%s is a link to another folder, so it's left alone", filepath.Base(dir))
	}
	if _, err := os.Stat(filepath.Join(dir, ".git")); err == nil {
		return fmt.Errorf("%s is somebody's git project, so it's left alone", filepath.Base(dir))
	}
	return nil
}

var stageName = regexp.MustCompile(`^ebonforge-[0-9]+$`) // what os.MkdirTemp makes of it

// stage makes a folder next to AddOns, where new files get ready and old ones wait to be deleted.
func (a *app) stage(addons string) (string, error) {
	if err := os.MkdirAll(addons, 0o755); err != nil {
		return "", err
	}
	beside, _ := os.ReadDir(filepath.Dir(addons))
	for _, e := range beside { // left over from a crash; anything in there that mattered has a backup
		if e.IsDir() && stageName.MatchString(e.Name()) {
			os.RemoveAll(filepath.Join(filepath.Dir(addons), e.Name()))
		}
	}
	return os.MkdirTemp(filepath.Dir(addons), "ebonforge-")
}

// apply installs a plan without the parts in skip.
func (a *app) apply(p *plan, skip []string) error {
	a.step(p.For, "Installing "+p.Name)
	addons := addonsDir(a.game())
	stage, err := a.stage(addons)
	if err != nil {
		return err
	}
	defer os.RemoveAll(stage)

	a.mu.Lock()
	before := a.s.Addons[p.For]
	a.mu.Unlock()
	now := &installed{Name: p.Name, Repo: p.Repo, Branch: p.branch, Version: p.version, Label: p.Label, When: time.Now(),
		Auto: true, Skip: skip, Folders: map[string]map[string]uint32{}, LeftOut: p.LeftOut, Checked: true, Scanned: p.pack.Scanned}
	for _, f := range p.found(skip) {
		if !contains(now.Agreed, f.What) {
			now.Agreed = append(now.Agreed, f.What)
		}
	}
	for _, one := range p.pack.Parts {
		for _, what := range one.Can {
			if !contains(skip, one.Name) && !contains(now.Can, what) {
				now.Can = append(now.Can, what)
			}
		}
	}
	restart := ""
	if before != nil {
		now.Auto = before.Auto
		if a.gameOpen() {
			restart = a.whyWait(p, before, skip)
		}
	}
	var moves []move
	var there []string             // folders that get replaced or removed
	singles := map[string]string{} // standalones that become modules of this suite: their id and their folder
	for _, one := range p.pack.Parts {
		if contains(skip, one.Name) {
			continue
		}
		fresh := filepath.Join(stage, "new", one.Name)
		sums, err := one.unpack(fresh)
		if err != nil {
			return err
		}
		now.Folders[one.Name] = sums
		if old, _ := inDir(addons, one.Name); old != "" {
			if err := handsOff(old); err != nil {
				return err
			}
			var ours map[string]uint32
			a.mu.Lock()
			by := a.managerOf(one.Name)
			if in := a.s.Addons[by]; in != nil && (by == p.For || a.cat.moduleIn(p.For, one.Name) != nil) {
				ours = in.Folders[one.Name]
			}
			module := a.cat.moduleIn(p.For, one.Name)
			a.mu.Unlock()
			if err := keepOwn(old, fresh, sums, ours); err != nil {
				return err
			}
			if module != nil && by != p.For {
				singles[module.ID] = old
			} else {
				there = append(there, old)
			}
		}
	}
	if len(now.Folders) == 0 {
		return errors.New("no part of it was chosen")
	}
	if before != nil {
		for name := range before.Folders { // parts that are gone from the addon, or not wanted any more
			if _, stays := now.Folders[name]; !stays {
				if old, _ := inDir(addons, name); old != "" && handsOff(old) == nil {
					there = append(there, old)
				}
			}
		}
	}
	info := backupInfo{Label: "before"}
	if before != nil {
		info = backupInfo{before.Version, before.Label}
	}
	if _, err := a.backup(p.For, there, info); err != nil {
		return fmt.Errorf("the old version couldn't be saved first: %w", plainFileError(err))
	}
	for id, old := range singles { // these are saved as what they are
		info := backupInfo{Label: "before"}
		a.mu.Lock()
		if in := a.s.Addons[id]; in != nil {
			info = backupInfo{in.Version, in.Label}
		}
		a.mu.Unlock()
		if _, err := a.backup(id, []string{old}, info); err != nil {
			return fmt.Errorf("the old version couldn't be saved first: %w", plainFileError(err))
		}
		there = append(there, old)
	}
	for _, old := range there {
		moves = append(moves, move{old, filepath.Join(stage, "old", filepath.Base(old))})
	}
	for name := range now.Folders {
		moves = append(moves, move{filepath.Join(stage, "new", name), filepath.Join(addons, name)})
	}
	if err := swap(moves); err != nil {
		return err
	}
	a.change(func() {
		a.withdraw(p.For)               // a question about an earlier download of it
		for name := range now.Folders { // take it from whatever addon had this folder until now
			if by := a.managerOf(name); by != "" && by != p.For {
				a.forget(by, name)
			}
		}
		a.s.Addons[p.For] = now
		a.save()
	})
	after := a.arrived(p.For, before, restart)
	switch {
	case before == nil:
		a.note("ok", "Installed %s %s.%s", p.Name, p.Label, after)
	case before.Version == now.Version:
		a.note("ok", "Installed %s %s again.%s", p.Name, p.Label, after)
	default:
		a.note("ok", "Updated %s from %s to %s.%s", p.Name, before.Label, p.Label, after)
	}
	if len(p.LeftOut) > 0 && (before == nil || strings.Join(before.LeftOut, "/") != strings.Join(p.LeftOut, "/")) {
		a.note("note", "%s came with files that aren't addon files. They were not installed: %s.", p.Name, shortList(p.LeftOut))
	}
	if len(singles) > 0 {
		var names []string
		a.mu.Lock()
		if suite := a.cat.find(p.For); suite != nil {
			for _, id := range suite.Modules {
				if singles[id] != "" {
					names = append(names, a.cat.find(id).Name)
				}
			}
		}
		a.mu.Unlock()
		a.note("ok", "%s", nowModules(names, p.Name))
	}
	if before == nil {
		a.fetchNeeded(p.For)
	}
	return nil
}

func shortList(names []string) string {
	if len(names) > 6 {
		return strings.Join(names[:6], ", ") + fmt.Sprintf(" and %d more", len(names)-6)
	}
	return strings.Join(names, ", ")
}

// forget takes one folder away from an addon. The caller holds the lock.
func (a *app) forget(id, folder string) {
	in := a.s.Addons[id]
	for name := range in.Folders {
		if strings.EqualFold(name, folder) {
			delete(in.Folders, name)
		}
	}
	if len(in.Folders) == 0 {
		delete(a.s.Addons, id)
	}
}

// fetchNeeded installs what an addon can't run without, if it isn't there at all.
func (a *app) fetchNeeded(id string) {
	e, _ := a.target(id)
	for _, need := range e.Needs {
		other, ok := a.target(need)
		if !ok {
			continue
		}
		a.mu.Lock()
		managed := a.s.Addons[need] != nil
		a.mu.Unlock()
		if there, _ := inDir(addonsDir(a.game()), other.Folder); there == "" && !managed {
			a.note("note", "%s needs %s, so that comes next.", e.Name, other.Name)
			a.install(need, true)
		}
	}
}

// keepOwn carries over files that somebody put into the addon's folder: anything that isn't in the new version and
// didn't come with the old one.
func keepOwn(old, fresh string, sums, ours map[string]uint32) error {
	have, had := map[string]bool{}, map[string]bool{}
	for rel := range sums {
		have[strings.ToLower(rel)] = true
	}
	for rel := range ours {
		had[strings.ToLower(rel)] = true
	}
	return filepath.WalkDir(old, func(file string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() || !d.Type().IsRegular() {
			return err
		}
		rel, err := filepath.Rel(old, file)
		if err != nil {
			return err
		}
		key := strings.ToLower(filepath.ToSlash(rel))
		ext := path.Ext(key)
		if have[key] || had[key] || strings.HasPrefix(key, ".") || strings.Contains(key, "/.") || !(addonFiles[ext] || ext == "" && plainNames.MatchString(path.Base(key))) {
			return nil
		}
		return copyFile(file, filepath.Join(fresh, rel))
	})
}

func copyFile(from, to string) error {
	in, err := os.Open(from)
	if err != nil {
		return err
	}
	defer in.Close()
	if err := os.MkdirAll(filepath.Dir(to), 0o755); err != nil {
		return err
	}
	out, err := os.OpenFile(to, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o644)
	if err != nil {
		if errors.Is(err, fs.ErrExist) {
			return nil
		}
		return err
	}
	_, err = io.Copy(out, in)
	if closed := out.Close(); err == nil {
		err = closed
	}
	return err
}

// backups

var unsafeForFile = regexp.MustCompile(`[^A-Za-z0-9._-]+`)

func (a *app) backupDir(id string) string {
	return filepath.Join(a.dir, "backups", unsafeForFile.ReplaceAllString(id, "_"))
}

// backups of an addon, the newest first.
func (a *app) backups(id string) []string {
	files, _ := filepath.Glob(filepath.Join(a.backupDir(id), "*.zip"))
	sort.Sort(sort.Reverse(sort.StringSlice(files)))
	return files
}

// backup saves folders as a zip and returns its place inside of the backups folder.
func (a *app) backup(id string, dirs []string, info backupInfo) (where string, err error) {
	if len(dirs) == 0 {
		return "", nil
	}
	if err := os.MkdirAll(a.backupDir(id), 0o755); err != nil {
		return "", err
	}
	name := time.Now().Format("20060102-150405.000") + " " + unsafeForFile.ReplaceAllString(info.Label, "_") + ".zip"
	file := filepath.Join(a.backupDir(id), name)
	out, err := os.Create(file + ".new")
	if err != nil {
		return "", err
	}
	defer func() {
		if err != nil {
			out.Close()
			os.Remove(file + ".new")
		}
	}()
	z := zip.NewWriter(out)
	comment, _ := json.Marshal(info)
	z.SetComment(string(comment))
	for _, dir := range dirs {
		if err = addToZip(z, dir); err != nil {
			return "", err
		}
	}
	if err = z.Close(); err != nil {
		return "", err
	}
	if err = out.Close(); err != nil {
		return "", err
	}
	if err = rename(file+".new", file); err != nil {
		return "", err
	}
	for i, old := range a.backups(id) {
		if i >= keepBackups {
			os.Remove(old)
		}
	}
	return filepath.Base(a.backupDir(id)) + "/" + name, nil
}

func addToZip(z *zip.Writer, dir string) error {
	return filepath.WalkDir(dir, func(file string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, err := filepath.Rel(filepath.Dir(dir), file)
		if err != nil {
			return err
		}
		if d.IsDir() {
			_, err = z.Create(filepath.ToSlash(rel) + "/")
			return err
		}
		if !d.Type().IsRegular() {
			return nil
		}
		in, err := os.Open(file)
		if err != nil {
			return err
		}
		defer in.Close()
		out, err := z.Create(filepath.ToSlash(rel))
		if err != nil {
			return err
		}
		_, err = io.Copy(out, in)
		return err
	})
}

// restore puts the last backup of an addon back. It then stays at that version until updates are switched on again.
func (a *app) restore(id string) error {
	files := a.backups(id)
	if len(files) == 0 {
		return errors.New("there is no older copy")
	}
	z, err := zip.OpenReader(files[0])
	if err != nil {
		return err
	}
	defer z.Close()
	var info backupInfo
	json.Unmarshal([]byte(z.Comment), &info)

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
	a.mu.Lock()
	before := a.s.Addons[id]
	a.mu.Unlock()
	if before == nil || len(folders) == 0 {
		return errors.New("there is no older copy")
	}
	var moves []move
	var there []string
	names := map[string]bool{}
	for name := range before.Folders {
		names[name] = true
	}
	for name := range folders {
		names[name] = true
	}
	for name := range names {
		if old, _ := inDir(addons, name); old != "" {
			if err := handsOff(old); err != nil {
				return err
			}
			there = append(there, old)
			moves = append(moves, move{old, filepath.Join(stage, "old", name)})
		}
	}
	for name := range folders {
		moves = append(moves, move{filepath.Join(stage, "new", name), filepath.Join(addons, name)})
	}
	z.Close()
	if _, err := a.backup(id, there, backupInfo{before.Version, before.Label}); err != nil {
		return err
	}
	if err := swap(moves); err != nil {
		return err
	}
	os.Remove(files[0]) // its content is back at work, and what it replaced is the backup now
	a.change(func() {
		in := *before
		in.Folders, in.Version, in.Label, in.Auto, in.When = folders, info.Version, info.Label, false, time.Now()
		a.s.Addons[id] = &in
		a.save()
	})
	a.note("ok", "Put the older copy of %s back. It won't be updated until you switch that on again.", before.Name)
	return nil
}
