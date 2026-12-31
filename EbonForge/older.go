package main

import (
	"bytes"
	"context"
	"debug/buildinfo"
	"debug/pe"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"slices"
	"strings"
	"time"
	"unicode/utf16"
)

// Older copies of EbonForge. It comes as a zip, so every new version lies next to the one before. The newest one looks for
// those, asks once, and takes them away: it closes one that is still open, deletes the program with what came along in its
// zip, and shortcuts that led there lead here from then on. What all versions share stays as it is: the settings, the saved
// copies, and the addons in the game.

type olderCopy struct {
	Path    string `json:"path"`
	Version string `json:"version"` // empty when it doesn't say
	Asks    bool   `json:"asks"`    // nobody has said yet that it shall stay
}

// said is in every EbonForge from 1.4.4 on, so that a newer one can read which version a file is without starting it.
const said = "EbonForge version " + appVersion + " says hello"

var (
	saidVersion   = regexp.MustCompile(`EbonForge version ([0-9]+(?:\.[0-9]+)+) says hello`)
	firstVersion  = regexp.MustCompile(`^[0-9]+\.[0-9]+(?:\.[0-9]+)?`)
	folderVersion = regexp.MustCompile(`(?i)^EbonForge-([0-9]+(?:\.[0-9]+)+)`)
	unpackedBy    = regexp.MustCompile(`(?i)^EbonForge-[0-9.]+(-(Windows|Linux))?( ?\([0-9]+\))?$`) // the folder that Windows makes for a zip
	forgeProgram  = "github.com/myAgentic/Moophistos-Addons/EbonForge"                              // another one in tests
)

// forgeAt says whether a file is EbonForge, and which version. It goes by what the compiler has written into the program,
// never by its name alone.
func forgeAt(path string) (version string, ok bool) {
	info, err := os.Lstat(path)
	if err != nil || !info.Mode().IsRegular() || info.Size() < 1<<20 || info.Size() > 300<<20 {
		return "", false
	}
	built, err := buildinfo.ReadFile(path)
	if err != nil || built.Path != forgeProgram {
		return "", false
	}
	if data, err := os.ReadFile(path); err == nil {
		if m := saidVersion.FindSubmatch(data); m != nil {
			return string(m[1]), true
		}
	}
	if v := resourceVersion(path); v != "" {
		return v, true
	}
	dir := filepath.Dir(path)
	if ownFolder.MatchString(filepath.Base(dir)) { // the zip had both in a folder of their own
		if readme, err := os.ReadFile(filepath.Join(dir, "README.txt")); err == nil && bytes.HasPrefix(readme, []byte("EbonForge ")) {
			if v := firstVersion.FindString(strings.TrimPrefix(strings.SplitN(string(readme), "\n", 2)[0], "EbonForge ")); v != "" {
				return v, true
			}
		}
		if m := folderVersion.FindStringSubmatch(filepath.Base(dir)); m != nil {
			return m[1], true
		}
	}
	return "", true
}

// resourceVersion reads the version that Windows shows in a program's properties.
func resourceVersion(path string) string {
	file, err := pe.Open(path)
	if err != nil {
		return ""
	}
	defer file.Close()
	section := file.Section(".rsrc")
	if section == nil {
		return ""
	}
	data, err := section.Data()
	if err != nil {
		return ""
	}
	var key []byte
	for _, c := range utf16.Encode([]rune("ProductVersion\x00")) {
		key = append(key, byte(c), byte(c>>8))
	}
	at := bytes.Index(data, key)
	if at < 0 {
		return ""
	}
	var text []uint16
	for i := at + len(key); i+1 < len(data) && len(text) < 40; i += 2 {
		c := uint16(data[i]) | uint16(data[i+1])<<8
		if c == 0 && len(text) > 0 {
			break
		}
		if c != 0 { // some zeros stand between the name and the value
			text = append(text, c)
		}
	}
	return firstVersion.FindString(string(utf16.Decode(text)))
}

// search looks for programs with EbonForge in their name.
type search struct {
	left  int // so many names it may still look at, so that a huge folder never keeps it busy
	until time.Time
	skip  string // EbonForge's own folder with its settings
	found []string
}

func (s *search) add(path string) {
	if path = filepath.Clean(path); filepath.IsAbs(path) && !contains(s.found, path) {
		s.found = append(s.found, path)
	}
}

// in looks into a folder. The folders in it get a look when they have EbonForge in their name, and all of them when wide is set.
func (s *search) in(dir string, wide bool, deep int) {
	if s.left <= 0 || deep < 0 || time.Now().After(s.until) || strings.EqualFold(filepath.Clean(dir), s.skip) {
		return
	}
	entries, err := os.ReadDir(dir)
	if err != nil {
		return
	}
	s.left -= len(entries)
	for _, e := range entries {
		name := strings.ToLower(e.Name())
		ours := strings.Contains(name, "ebonforge")
		switch {
		case e.IsDir() && ours:
			s.in(filepath.Join(dir, e.Name()), false, deep-1)
		case e.IsDir() && wide && !hiddenFolder(e.Name()) && !strings.HasPrefix(name, "$"):
			s.in(filepath.Join(dir, e.Name()), false, 2)
		case e.Type().IsRegular() && ours && filepath.Ext(name) == programEnding:
			s.add(filepath.Join(dir, e.Name()))
		}
	}
}

// remember writes down where this EbonForge lies, for the ones that come after it.
func (a *app) remember() {
	own, err := os.Executable()
	if err != nil || boxed {
		return
	}
	a.mu.Lock()
	defer a.mu.Unlock()
	if len(a.s.Copies) > 0 && strings.EqualFold(a.s.Copies[0], own) {
		return
	}
	a.s.Copies = append([]string{own}, slices.DeleteFunc(a.s.Copies, func(one string) bool { return strings.EqualFold(one, own) })...)
	a.s.Copies = a.s.Copies[:min(len(a.s.Copies), 20)]
	a.save()
}

// findOlder is every EbonForge on this computer that is older than this one, the newest first.
func (a *app) findOlder() []olderCopy {
	own, err := os.Executable()
	if err != nil || boxed {
		return nil
	}
	a.mu.Lock()
	known, game := append(slices.Clone(a.s.Copies), a.seen...), a.s.Game
	a.mu.Unlock()
	s := &search{left: 40_000, until: time.Now().Add(20 * time.Second), skip: filepath.Clean(a.dir)}
	for _, one := range known {
		s.add(one)
	}
	for _, one := range openForges() {
		s.add(one.path)
	}
	for _, one := range forgeShortcuts() {
		s.add(one.to)
	}
	dir := filepath.Dir(own)
	for range 4 { // next to its own folder, and next to the one that it was unpacked into
		s.in(dir, false, 3)
		dir = filepath.Dir(dir)
	}
	if game != "" {
		s.in(game, false, 3)
		s.in(filepath.Dir(game), false, 3)
	}
	for _, place := range forgePlaces() {
		s.in(place.dir, place.wide, 3)
	}
	me, err := os.Stat(own)
	if err != nil {
		return nil
	}
	var older []olderCopy
	for _, path := range s.found {
		info, err := os.Stat(path)
		if err != nil || os.SameFile(info, me) {
			continue
		}
		if version, ok := forgeAt(path); ok && (version == "" || isNewer(appVersion, version)) && !slices.ContainsFunc(older, func(o olderCopy) bool { return sameFile(o.Path, info) }) {
			older = append(older, olderCopy{Path: path, Version: version})
		}
	}
	slices.SortStableFunc(older, func(one, other olderCopy) int {
		if isNewer(one.Version, other.Version) {
			return -1
		} else if isNewer(other.Version, one.Version) {
			return 1
		}
		return strings.Compare(strings.ToLower(one.Path), strings.ToLower(other.Path))
	})
	return older
}

func sameFile(path string, info os.FileInfo) bool {
	other, err := os.Stat(path)
	return err == nil && os.SameFile(other, info)
}

// lookForOlder tells the window what it has found.
func (a *app) lookForOlder() {
	older := a.findOlder()
	a.change(func() { a.older = older })
}

// olderOnes is for the window. The caller holds the lock.
func (a *app) olderOnes() []olderCopy {
	list := make([]olderCopy, 0, len(a.older))
	for _, one := range a.older {
		one.Asks = !contains(a.s.Keep, one.Path)
		list = append(list, one)
	}
	return list
}

// keepOlder remembers that these stay, so that the window doesn't ask again at the next start.
func (a *app) keepOlder(paths []string) {
	a.change(func() {
		for _, one := range a.older {
			if contains(paths, one.Path) && !contains(a.s.Keep, one.Path) {
				a.s.Keep = append(a.s.Keep, one.Path)
			}
		}
		a.save()
	})
}

// removeOlder deletes older copies. It only touches what findOlder has found, and looks at each of them once more.
func (a *app) removeOlder(ctx context.Context, paths []string) error {
	own, err := os.Executable()
	if err != nil {
		return err
	}
	a.mu.Lock()
	var chosen []olderCopy
	for _, one := range a.older {
		if contains(paths, one.Path) {
			chosen = append(chosen, one)
		}
	}
	a.mu.Unlock()
	if len(chosen) == 0 {
		return errors.New("this older EbonForge isn't there any more")
	}
	defer a.lookForOlder()
	var left []string
	for _, one := range chosen {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		name := strings.TrimSpace("EbonForge " + one.Version)
		if version, ok := forgeAt(one.Path); !ok || version != one.Version || sameAs(own, one.Path) {
			if _, err := os.Lstat(one.Path); err == nil {
				left = append(left, one.Path)
			}
			continue
		}
		shortcuts := 0
		for _, link := range forgeShortcuts() {
			if strings.EqualFold(filepath.Clean(link.to), filepath.Clean(one.Path)) && leadHere(link, own) == nil {
				shortcuts++
			}
		}
		closeForge(one.Path)
		if err := deleteForge(one.Path, own, 12*time.Second); err != nil {
			left = append(left, one.Path)
			continue
		}
		a.change(func() {
			gone := func(path string) bool { return strings.EqualFold(path, one.Path) }
			a.s.Copies, a.s.Keep = slices.DeleteFunc(a.s.Copies, gone), slices.DeleteFunc(a.s.Keep, gone)
			a.save()
		})
		switch {
		case shortcuts == 1:
			a.note("ok", "The older %s is gone from %s. The shortcut that led there starts this one now.", name, filepath.Dir(one.Path))
		case shortcuts > 1:
			a.note("ok", "The older %s is gone from %s. The %d shortcuts that led there start this one now.", name, filepath.Dir(one.Path), shortcuts)
		default:
			a.note("ok", "The older %s is gone from %s.", name, filepath.Dir(one.Path))
		}
	}
	if len(left) > 0 {
		return fmt.Errorf("this couldn't be deleted, something still has it open. Close it and try again, or delete it yourself: %s", strings.Join(left, ", "))
	}
	return nil
}

func sameAs(one, other string) bool {
	info, err := os.Stat(one)
	return err == nil && sameFile(other, info)
}

// closeForge ends an EbonForge that is still open. It gets some seconds to do that by itself: the one that shares this one's
// settings was already asked to close when this one started.
func closeForge(path string) {
	open := func() (list []openForge) {
		for _, one := range openForges() {
			if strings.EqualFold(filepath.Clean(one.path), filepath.Clean(path)) {
				list = append(list, one)
			}
		}
		return list
	}
	for range 15 {
		if len(open()) == 0 {
			return
		}
		time.Sleep(200 * time.Millisecond)
	}
	for _, one := range open() {
		if p, err := os.FindProcess(one.pid); err == nil && one.pid != os.Getpid() {
			p.Kill()
		}
	}
}

// deleteForge deletes one program, and what came with it in its zip.
func deleteForge(path, own string, patience time.Duration) error {
	until := time.Now().Add(patience)
	for {
		err := os.Remove(path)
		if _, there := os.Lstat(path); errors.Is(there, os.ErrNotExist) {
			break
		}
		if time.Now().After(until) {
			if err == nil {
				err = errors.New("it's still there")
			}
			return err
		}
		time.Sleep(200 * time.Millisecond)
	}
	dir := filepath.Dir(path)
	if inside(dir, own) { // this one lies in the same folder, and the files in there are its own
		return nil
	}
	for !tidy(dir) && time.Now().Before(until) {
		time.Sleep(200 * time.Millisecond)
	}
	// and the folder around it, when that's the one that Windows has made for the zip. Remove only takes empty ones.
	if around := filepath.Dir(dir); unpackedBy.MatchString(filepath.Base(around)) {
		if _, err := os.Lstat(dir); errors.Is(err, os.ErrNotExist) {
			os.Remove(around)
		}
	}
	return nil
}

func inside(dir, path string) bool {
	one, err := os.Stat(dir)
	if err != nil {
		return false
	}
	for at := filepath.Dir(path); ; at = filepath.Dir(at) {
		if sameFile(at, one) {
			return true
		}
		if at == filepath.Dir(at) {
			return false
		}
	}
}

type forgePlace struct {
	dir  string
	wide bool // the folders in it get a look, too
}

type openForge struct {
	pid  int
	path string
}

// forgeLink is a shortcut, or an entry of the app menu, that starts EbonForge.
type forgeLink struct {
	file string
	to   string
}

// programEnding is how a program's name ends.
var programEnding = map[bool]string{true: ".exe"}[runtime.GOOS == "windows"]
