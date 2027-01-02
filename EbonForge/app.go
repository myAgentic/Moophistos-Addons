package main

import (
	"archive/zip"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"slices"
	"sort"
	"strings"
	"sync"
	"time"
)

// app ties everything together. One job runs at a time, and everything the window shows comes from view().

type busyState struct {
	Text  string `json:"text"`
	ID    string `json:"id"`
	Done  int64  `json:"done"`
	Total int64  `json:"total"`
}

type job struct {
	text string
	id   string
	run  func(context.Context) error
}

type foundFolder struct {
	Folder  string   `json:"folder"`
	Version string   `json:"version"`
	IDs     []string `json:"ids"`
}

type app struct {
	dir  string // the launcher's own folder
	gh   *github
	jobs chan job

	mu      sync.Mutex // guards everything below
	s       *settings
	cat     *catalog
	live    bool // the list came from GitHub just now
	rev     int
	changed chan struct{} // closed at every change
	busy    *busyState
	waiting []string // the ids of the jobs in line
	stop    context.CancelFunc
	newest  map[string]version
	failed  map[string]string
	checked time.Time
	plans   []*plan // downloads that wait for an answer, the first one is on the screen
	found   []foundFolder
	beside  []string // modules that lie next to a suite that nobody looks after yet
	guesses []string
	options []string
	running bool // the game is open
	during  playing

	antivirus bool   // there is one that can be asked
	menu      string // "yes" or "no": EbonForge is in the app menu. Empty where it can't put itself there

	seen  []string    // where the ones lie that were open when this one started
	older []olderCopy // older copies of EbonForge on this computer

	leaving bool // the program is about to end, so the window closes
	shown   time.Time
	around  neighbors
	tallies map[string]tally   // how often the files of a project were downloaded, by its name in small letters
	herds   map[string]players // what Moophisto's addons have counted in the game, by their folder

	counting   sync.Mutex // one round of counting downloads at a time
	countedAt  time.Time
	countPause time.Duration

	logging   sync.Mutex        // guards the two below, see logs.go
	logStamps map[string]string // the saved files that were read, by their size and time
	logFailed bool              // and it was said already
	fights    int               // how many there are in the folder, as far as it's known

	sharing   sync.Mutex // one round of sending at a time, and it guards the next one
	shareWait time.Time
	lookNext  time.Time // when to see again whether the service is there
	link      string    // what the light shows, and when something was sent the last time. mu guards these two
	sharedAt  time.Time
	sample    string // the newest fight, the way it would be sent

	erring   sync.Mutex // guards the two below, see errors.go
	errGame  string
	errFiles map[string]errorFile // what was read from each of the saved files
	errs     []ownError           // all of them, the newest first. mu guards it
	errWait  time.Time            // not before that. sharing guards it

	hushing   sync.Mutex // guards the two below, see silence.go
	hushSaid  time.Time
	hushError string

	comparing sync.Mutex    // one comparison at a time
	again     chan struct{} // asks for a new one
}

func newApp(dir string, gh *github) *app {
	s, err := loadSettings(filepath.Join(dir, "settings.json"))
	a := &app{dir: dir, gh: gh, jobs: make(chan job, 1000), s: s, cat: storedCatalog(dir), changed: make(chan struct{}),
		newest: map[string]version{}, failed: map[string]string{}, again: make(chan struct{}, 1), tallies: loadTallies(dir), countPause: 300 * time.Millisecond, during: newPlaying()}
	if err != nil {
		a.note("bad", "EbonForge's settings were damaged and had to start over. Your addons are untouched.")
	}
	old, _ := filepath.Glob(filepath.Join(dir, "download-*.zip"))
	for _, file := range old {
		os.Remove(file)
	}
	a.look()
	go a.work()
	return a
}

// bump tells the window that something changed. The caller holds the lock.
func (a *app) bump() {
	a.rev++
	close(a.changed)
	a.changed = make(chan struct{})
}

func (a *app) change(f func()) {
	a.mu.Lock()
	defer a.mu.Unlock()
	f()
	a.bump()
}

func (a *app) save() {
	if err := a.s.save(filepath.Join(a.dir, "settings.json")); err != nil {
		a.s.Log = append(a.s.Log, logLine{time.Now(), "bad", "EbonForge can't save its settings: " + plainFileError(err).Error()})
	}
}

func (a *app) note(kind, text string, args ...any) {
	if len(args) > 0 {
		text = fmt.Sprintf(text, args...)
	}
	a.change(func() {
		a.s.Log = append(a.s.Log, logLine{time.Now(), kind, text})
		a.save()
	})
}

func (a *app) queue(id, text string, run func(context.Context) error) {
	a.change(func() { a.waiting = append(a.waiting, id) })
	a.jobs <- job{text, id, run}
}

func (a *app) work() {
	for j := range a.jobs {
		ctx, cancel := context.WithCancel(context.Background())
		a.change(func() {
			a.waiting = a.waiting[1:]
			a.busy, a.stop = &busyState{Text: j.text, ID: j.id}, cancel
		})
		err := j.run(ctx)
		cancel()
		if err != nil && !errors.Is(err, context.Canceled) {
			a.note("bad", "%s: %s.", j.text, strings.TrimSuffix(plainFileError(err).Error(), "."))
		}
		a.look()
		a.change(func() { a.busy, a.stop = nil, nil })
	}
}

// step changes what the window says about the running job.
func (a *app) step(id, text string) {
	a.change(func() {
		if a.busy != nil {
			*a.busy = busyState{Text: text, ID: id}
		}
	})
}

func (a *app) progress(done, total int64) {
	a.mu.Lock()
	defer a.mu.Unlock()
	if a.busy == nil || (time.Since(a.shown) < 120*time.Millisecond && done != total) {
		return
	}
	a.shown = time.Now()
	a.busy.Done, a.busy.Total = done, total
	a.bump()
}

func (a *app) command() string {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.s.Command
}

func (a *app) game() string {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.s.Game
}

// look reads what is on the disk: the game folder, addons that aren't kept up to date yet, what could be started.
func (a *app) look() {
	game := a.game()
	var found []foundFolder
	var guesses, programs, options, beside []string
	var herds map[string]players
	if game == "" {
		guesses = searchGame(usualPlaces())
	} else {
		programs = playable(game)
		options = waysToStart(programs, game, a.command())
		found, beside = a.unmanaged(addonsDir(game))
		herds = readHerds(game)
	}
	running := game != "" && gameRunning(programs)
	antivirus, menu := antivirusThere(), inMenu()
	a.dropLost()
	a.gather()
	a.change(func() {
		a.found, a.beside, a.guesses, a.options, a.running, a.herds = found, beside, guesses, options, running, herds
		a.antivirus, a.menu = antivirus, menu
	})
	a.recompare()
}

// unmanaged lists the known addons that nobody looks after yet. beside are the modules that lie next to their suite then: they belong to it.
func (a *app) unmanaged(addons string) (found []foundFolder, beside []string) {
	folders := addonFolders(addons)
	a.mu.Lock()
	defer a.mu.Unlock()
	known := map[string][]string{}
	for _, e := range a.cat.Addons {
		known[strings.ToLower(e.Folder)] = append(known[strings.ToLower(e.Folder)], e.ID)
	}
	for _, folder := range folders {
		ids := known[strings.ToLower(folder)]
		if ids == nil || a.managerOf(folder) != "" {
			continue
		}
		module := ""
		for _, id := range ids {
			if suite := a.cat.suiteOf(id); suite != nil && a.s.Addons[suite.ID] == nil && contains(folders, suite.Folder) {
				module = id
			}
		}
		if module != "" {
			beside = append(beside, module)
		} else {
			found = append(found, foundFolder{folder, versionIn(filepath.Join(addons, folder)), ids})
		}
	}
	return found, beside
}

// versionIn reads which version an addon in the game folder says it is.
func versionIn(dir string) string {
	if toc, _ := inDir(dir, filepath.Base(dir)+".toc"); toc != "" {
		if text, err := os.ReadFile(toc); err == nil {
			return parseToc(string(text))["version"]
		}
	}
	return ""
}

// managerOf returns the addon a folder belongs to. The caller holds the lock.
func (a *app) managerOf(folder string) string {
	for id, in := range a.s.Addons {
		for name := range in.Folders {
			if strings.EqualFold(name, folder) {
				return id
			}
		}
	}
	return ""
}

// target is what an id stands for: an addon of the list, or one that was added by its link ("gh:owner/project").
func (a *app) target(id string) (entry, bool) {
	a.mu.Lock()
	defer a.mu.Unlock()
	if e := a.cat.find(id); e != nil {
		return *e, true
	}
	if in := a.s.Addons[id]; in != nil && in.Repo != "" {
		e := entry{ID: id, Name: in.Name, Repo: in.Repo}
		if in.Branch {
			e.Source = "branch"
		}
		return e, true
	}
	if repo, ok := strings.CutPrefix(id, "gh:"); ok && validRepo(repo) {
		return entry{ID: id, Name: repo[strings.Index(repo, "/")+1:], Repo: repo}, true
	}
	return entry{}, false
}

// plan is a download that is ready to be installed.
type plan struct {
	Key     string     `json:"key"`
	For     string     `json:"for"`
	Name    string     `json:"name"`
	Repo    string     `json:"repo"`
	Label   string     `json:"label"`
	Listed  bool       `json:"listed"`
	Parts   []planPart `json:"parts"`
	LeftOut []string   `json:"leftOut"`
	Clashes []clash    `json:"clashes"` // what it would do to the addons that are there

	branch  bool
	version string
	file    string
	pack    *pack
	closer  io.Closer
}

type planPart struct {
	*part
	Replaces string `json:"replaces"` // "yours" for a folder that was there before, or the other addon's name
	Newer    string `json:"newer"`    // the version that is there now, if it's newer than the download
	Module   bool   `json:"module"`   // it's a module of this suite, so it takes the place of the standalone without a question
	Skipped  bool   `json:"skipped"`  // it wasn't wanted the last time
}

func (p *plan) close() {
	if p.closer != nil {
		p.closer.Close()
	}
	os.Remove(p.file)
}

func (a *app) prepare(ctx context.Context, e entry) (*plan, error) {
	a.step(e.ID, "Looking up "+e.Name)
	v, err := a.gh.newest(ctx, e.Repo, e.Source == "branch")
	if err != nil {
		return nil, err
	}
	a.step(e.ID, "Downloading "+e.Name)
	d, err := a.gh.fetch(ctx, v, e.Asset, e.Folder, a.dir, a.progress)
	if err != nil {
		return nil, err
	}
	a.step(e.ID, "Checking "+e.Name)
	p, err := a.open(d.path, d.source)
	if err != nil {
		os.Remove(d.path)
		return nil, err
	}
	p.For, p.Name, p.Repo, p.version = e.ID, e.Name, v.Repo, v.ID
	p.branch = strings.HasPrefix(v.ID, "c:") && e.Source == "branch"
	p.Label = a.labelOf(p, e.Folder, v.Label)
	a.mu.Lock()
	p.Listed = a.cat.find(e.ID) != nil
	a.newest[e.ID] = v
	delete(a.failed, e.ID)
	a.mu.Unlock()
	a.compare(p)
	return p, nil
}

// open reads a zip from the disk into a plan.
func (a *app) open(file string, source bool) (*plan, error) {
	z, err := zip.OpenReader(file)
	if err != nil {
		return nil, errors.New("this file can't be read as a zip. Try to download it again")
	}
	content, err := readPack(&z.Reader, source)
	if err == nil {
		scanner := newVirusScanner()
		err = content.check(scanner, a.progress)
		if scanner != nil {
			scanner.close()
		}
	}
	if err != nil {
		z.Close()
		return nil, err
	}
	return &plan{Key: randomKey(8), file: file, pack: content, closer: z, LeftOut: content.LeftOut}, nil
}

// labelOf prefers the version the addon gives itself over the name of the release.
func (a *app) labelOf(p *plan, folder, other string) string {
	for _, part := range p.pack.Parts {
		if (strings.EqualFold(part.Name, folder) || len(p.pack.Parts) == 1) && part.Version != "" && len(part.Version) < 24 {
			return part.Version
		}
	}
	return other
}

// compare notes which parts would replace something.
func (a *app) compare(p *plan) {
	addons := addonsDir(a.game())
	p.Parts = nil
	for _, one := range p.pack.Parts {
		pp := planPart{part: one}
		a.mu.Lock()
		pp.Module = a.cat.moduleIn(p.For, one.Name) != nil
		if in := a.s.Addons[p.For]; in != nil {
			pp.Skipped = contains(in.Skip, one.Name)
		}
		a.mu.Unlock()
		if there, _ := inDir(addons, one.Name); there != "" {
			a.mu.Lock()
			switch by := a.managerOf(one.Name); by {
			case p.For:
			case "":
				pp.Replaces = "yours"
				if have := versionIn(there); laterThan(have, one.Version) {
					pp.Newer = have
				}
			default:
				pp.Replaces = a.s.Addons[by].Name
			}
			a.mu.Unlock()
		}
		p.Parts = append(p.Parts, pp)
	}
}

// ask tells whether a person should look at this before it gets installed.
func (p *plan) ask() bool {
	for _, c := range p.Clashes {
		if c.Kind != "slash" { // two addons with the same command are no reason to stop
			return true
		}
	}
	others := 0 // folders that are no modules
	for _, one := range p.Parts {
		if one.Newer != "" || one.Replaces != "" && !one.Module {
			return true
		}
		if !one.Module {
			others++
		}
	}
	return !p.Listed || others > 1 || len(p.LeftOut) > 0 || len(p.found(nil)) > 0
}

// found lists what the safety check has against the parts that aren't skipped.
func (p *plan) found(skip []string) []finding {
	var all []finding
	for _, one := range p.pack.Parts {
		if !contains(skip, one.Name) {
			all = append(all, one.Bad...)
		}
	}
	return all
}

// news is what the safety check found and nobody has agreed to yet.
func (p *plan) news(in *installed, skip []string) []string {
	var why []string
	for _, f := range p.found(skip) {
		if in == nil || !contains(in.Agreed, f.What) {
			why = append(why, f.String())
		}
	}
	return why
}

// suiteThere is the suite that brings this addon as a module, if EbonForge looks after that suite. The caller holds the lock.
func (a *app) suiteThere(id string) *entry {
	if suite := a.cat.suiteOf(id); suite != nil && a.s.Addons[suite.ID] != nil {
		return suite
	}
	return nil
}

// gather hands standalone addons over to a suite that has them as modules, once that is installed. Their folders stay where they are, and from
// now on they get their updates with the suite.
func (a *app) gather() {
	var lines []string
	a.change(func() {
		for _, suite := range a.cat.Addons {
			whole := a.s.Addons[suite.ID]
			if whole == nil {
				continue
			}
			var names []string
			for _, id := range suite.Modules {
				one := a.s.Addons[id]
				if one == nil {
					continue
				}
				for folder, sums := range one.Folders {
					whole.Folders[folder] = sums
					whole.Skip = slices.DeleteFunc(whole.Skip, func(name string) bool { return strings.EqualFold(name, folder) })
				}
				a.withdraw(id)
				delete(a.s.Addons, id)
				names = append(names, one.Name)
			}
			if names != nil {
				lines = append(lines, nowModules(names, whole.Name))
			}
		}
	})
	for _, line := range lines {
		a.note("ok", "%s", line)
	}
}

// nowModules says what has become of the standalones.
func nowModules(names []string, suite string) string {
	if len(names) == 1 {
		return names[0] + " is a module of " + suite + " now, so the standalone is gone. Your settings stay."
	}
	return strings.Join(names[:len(names)-1], ", ") + " and " + names[len(names)-1] + " are modules of " + suite + " now, so the standalones are gone. Your settings stay."
}

// install gets an addon that isn't managed yet. sure means that the question has been answered already.
func (a *app) install(id string, sure bool) {
	e, ok := a.target(id)
	if !ok {
		return
	}
	a.mu.Lock()
	suite := a.suiteThere(id)
	if suite != nil { // it was left out of the suite, so it comes back into that
		in := a.s.Addons[suite.ID]
		in.Skip = slices.DeleteFunc(in.Skip, func(name string) bool { return strings.EqualFold(name, e.Folder) })
		a.save()
	}
	a.mu.Unlock()
	if suite != nil {
		a.install(suite.ID, true)
		return
	}
	a.queue(id, "Installing "+e.Name, func(ctx context.Context) error {
		p, err := a.prepare(ctx, e)
		if err != nil {
			return err
		}
		if !sure {
			p.Clashes = a.wouldClash(p.pack, id, e.Needs)
		}
		if !sure && p.ask() {
			a.offer(p)
			return nil
		}
		defer p.close()
		a.mu.Lock()
		in := a.s.Addons[id]
		a.mu.Unlock()
		var skip []string
		if in != nil {
			skip = in.Skip
		}
		// nobody was asked about these two
		for _, one := range p.Parts {
			if one.Newer != "" {
				a.note("note", "%s stays as it is. You have version %s, and the author's GitHub page only has %s.", p.Name, one.Newer, one.Version)
				return nil
			}
		}
		if why := p.news(in, skip); len(why) > 0 {
			a.note("bad", "%s wasn't installed, because the safety check found something: %s. Look it up under Get addons to decide yourself.", p.Name, shortList(why))
			return nil
		}
		return a.apply(p, skip)
	})
}

// offer puts a download before whoever sits at the window. One question at a time, the others wait their turn.
func (a *app) offer(p *plan) {
	a.change(func() {
		a.withdraw(p.For)
		a.plans = append(a.plans, p)
	})
}

// withdraw takes back what was asked about an addon earlier on. The caller holds the lock.
func (a *app) withdraw(id string) {
	a.plans = slices.DeleteFunc(a.plans, func(p *plan) bool {
		if p.For == id {
			p.close()
		}
		return p.For == id
	})
}

// question is what the window asks right now. The caller holds the lock.
func (a *app) question() *plan {
	if len(a.plans) == 0 {
		return nil
	}
	return a.plans[0]
}

// answer installs the parts that were chosen, or throws the plan away when there are none.
func (a *app) answer(key string, parts []string) bool {
	a.mu.Lock()
	at := slices.IndexFunc(a.plans, func(p *plan) bool { return p.Key == key })
	if at < 0 {
		a.mu.Unlock()
		return false
	}
	p := a.plans[at]
	a.plans = slices.Delete(a.plans, at, at+1)
	a.bump()
	a.mu.Unlock()
	if len(parts) == 0 {
		p.close()
		return true
	}
	var skip []string
	for _, one := range p.Parts {
		if !contains(parts, one.Name) {
			skip = append(skip, one.Name)
		}
	}
	a.queue(p.For, "Installing "+p.Name, func(context.Context) error {
		defer p.close()
		return a.apply(p, skip)
	})
	return true
}

// check asks for the newest version of everything that is managed.
func (a *app) check(ctx context.Context) error {
	a.step("", "Looking for updates")
	list, err := a.gh.catalog(ctx, a.dir)
	a.mu.Lock()
	if err == nil {
		a.cat = list
	}
	a.live = err == nil
	var ids []string
	for id, in := range a.s.Addons {
		if in.Repo != "" {
			ids = append(ids, id)
		}
	}
	a.mu.Unlock()
	if err != nil && ctx.Err() != nil {
		return ctx.Err()
	}
	sort.Strings(ids)

	todo := make(chan string)
	var group sync.WaitGroup
	var halt error // GitHub wants a pause, or there is no connection
	var lock sync.Mutex
	done := int64(0)
	for range 4 {
		group.Add(1)
		go func() {
			defer group.Done()
			for id := range todo {
				lock.Lock()
				skip := halt != nil
				lock.Unlock()
				if skip || ctx.Err() != nil {
					continue
				}
				e, _ := a.target(id)
				v, err := a.gh.newest(ctx, e.Repo, e.Source == "branch")
				a.mu.Lock()
				if err == nil {
					a.newest[id] = v
					delete(a.failed, id)
				} else {
					a.failed[id] = err.Error()
				}
				a.mu.Unlock()
				var busy busyError
				lock.Lock()
				if errors.As(err, &busy) {
					halt = err
				}
				done++
				a.progress(done, int64(len(ids)))
				lock.Unlock()
			}
		}()
	}
	for _, id := range ids {
		todo <- id
	}
	close(todo)
	group.Wait()
	a.change(func() { a.checked = time.Now() })
	if halt == nil {
		halt = ctx.Err()
	}
	return halt
}

// outdated lists what has a newer version, without those that the safety check holds back. all includes those that are
// set to stay as they are.
func (a *app) outdated(all bool) []string {
	a.mu.Lock()
	defer a.mu.Unlock()
	var ids []string
	for id, in := range a.s.Addons {
		if v, ok := a.newest[id]; ok && in.Repo != "" && v.ID != in.Version && (all || in.Auto) && (in.Held == nil || in.Held.Version != v.ID) {
			ids = append(ids, id)
		}
	}
	sort.Strings(ids)
	return ids
}

func (a *app) update(ctx context.Context, ids []string) error {
	for _, id := range ids {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		e, ok := a.target(id)
		if !ok {
			continue
		}
		open := a.gameOpen()
		p, still := a.putAside(id, open)
		if still {
			continue
		}
		var err error
		if p == nil {
			p, err = a.prepare(ctx, e)
		} else {
			a.compare(p)
		}
		if err == nil {
			a.mu.Lock()
			in := a.s.Addons[id]
			a.mu.Unlock()
			var skip []string
			if in != nil {
				skip = in.Skip
			}
			if why := p.news(in, skip); len(why) > 0 && in != nil {
				a.change(func() { in.Held = &heldBack{p.version, why}; a.save() })
				a.note("bad", "The update of %s to %s is held back, because the safety check found something new in it: %s.", p.Name, p.Label, shortList(why))
			} else {
				why := ""
				if open && in != nil {
					why = a.whyWait(p, in, skip)
				}
				if why == "" {
					err = a.apply(p, skip)
					if open && err != nil && refused(err) {
						why, err = "the game has one of its files open", nil
					}
				}
				if why != "" {
					a.wait(p, why)
					continue
				}
			}
			p.close()
		}
		var busy busyError
		if errors.As(err, &busy) || errors.Is(err, context.Canceled) {
			return err
		}
		if err != nil {
			a.note("bad", "%s wasn't updated: %s.", e.Name, strings.TrimSuffix(plainFileError(err).Error(), "."))
		}
	}
	return nil
}

// refresh is what happens at the start and every hour: look for updates and install them, unless that is switched off.
// While the game is open, update only lets in what a /reload is enough for.
func (a *app) refresh() {
	a.queue("", "Looking for updates", func(ctx context.Context) error {
		if err := a.check(ctx); err != nil {
			return err
		}
		go a.count(context.Background())
		a.mu.Lock()
		ready := a.s.Auto && a.s.Game != "" && !a.s.Accepted.IsZero()
		a.mu.Unlock()
		if !ready {
			return nil
		}
		return a.update(ctx, a.outdated(false))
	})
}

func contains(list []string, word string) bool {
	for _, one := range list {
		if strings.EqualFold(one, word) {
			return true
		}
	}
	return false
}
