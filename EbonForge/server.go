package main

import (
	"cmp"
	"context"
	"crypto/rand"
	"crypto/subtle"
	"embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"io/fs"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"regexp"
	"runtime"
	"slices"
	"sort"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

// The window is a small web page that only this computer can reach. Every request needs a secret key that changes at
// every start, so no website and no other user can give the launcher orders. The page itself never talks to the internet.

//go:embed ui
var uiFiles embed.FS

// said outright, because Windows looks these up in the registry, where other programs change them
var pageKinds = map[string]string{".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8", ".svg": "image/svg+xml", ".woff2": "font/woff2"}

func randomKey(n int) string {
	raw := make([]byte, n)
	rand.Read(raw)
	return hex.EncodeToString(raw)
}

type server struct {
	*app
	key   string
	host  string // 127.0.0.1:port
	seen  time.Time
	polls int
	bye   bool
	quit  chan struct{}
	once  sync.Once
}

func (s *server) end() { s.once.Do(func() { close(s.quit) }) }

func (s *server) handler() http.Handler {
	pages, _ := fs.Sub(uiFiles, "ui")
	static := http.FileServerFS(pages)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("Content-Security-Policy", "default-src 'none'; script-src 'self'; style-src 'self'; font-src 'self'; img-src 'self'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
		h.Set("X-Content-Type-Options", "nosniff")
		h.Set("Referrer-Policy", "no-referrer")
		h.Set("Cache-Control", "no-store")
		if r.Host != s.host { // a website that got its own name pointed at this computer
			http.Error(w, "wrong address", http.StatusForbidden)
			return
		}
		if origin := r.Header.Get("Origin"); origin != "" && origin != "http://"+s.host {
			http.Error(w, "wrong origin", http.StatusForbidden)
			return
		}
		name, isAPI := strings.CutPrefix(r.URL.Path, "/api/")
		if !isAPI {
			if r.Method != "GET" && r.Method != "HEAD" {
				http.Error(w, "only for reading", http.StatusMethodNotAllowed)
				return
			}
			if kind := pageKinds[path.Ext(r.URL.Path)]; kind != "" {
				h.Set("Content-Type", kind)
			}
			static.ServeHTTP(w, r)
			return
		}
		key := r.Header.Get("X-Key")
		if name == "bye" { // sent while the page closes, when it can't set a header
			sent, _ := io.ReadAll(io.LimitReader(r.Body, 100))
			key = string(sent)
		}
		if subtle.ConstantTimeCompare([]byte(key), []byte(s.key)) != 1 {
			http.Error(w, "wrong key", http.StatusForbidden)
			return
		}
		if name == "state" && r.Method == "GET" {
			s.state(w, r)
			return
		}
		if r.Method != "POST" {
			http.Error(w, "wrong method", http.StatusMethodNotAllowed)
			return
		}
		if name == "zip" {
			reply(w, s.takeZip(r), nil)
			return
		}
		var ask struct {
			ID, Path, Link, Key, What, Value string
			Parts                            []string
			On                               bool
		}
		if name != "bye" {
			if err := json.NewDecoder(io.LimitReader(r.Body, 1<<20)).Decode(&ask); err != nil && err != io.EOF {
				http.Error(w, "not understood", http.StatusBadRequest)
				return
			}
		}
		s.command(w, name, ask.ID, ask.Path, ask.Link, ask.Key, ask.What, ask.Value, ask.Parts, ask.On)
	})
}

func reply(w http.ResponseWriter, err error, data any) {
	w.Header().Set("Content-Type", "application/json")
	if err != nil {
		data = map[string]string{"error": plainFileError(err).Error()}
	} else if data == nil {
		data = map[string]bool{"ok": true}
	}
	json.NewEncoder(w).Encode(data)
}

// state answers right away when there is something new, and otherwise waits for it.
func (s *server) state(w http.ResponseWriter, r *http.Request) {
	known, _ := strconv.Atoi(r.URL.Query().Get("rev"))
	s.mu.Lock()
	s.polls++
	s.seen, s.bye = time.Now(), false
	changed, same := s.changed, s.rev == known
	s.mu.Unlock()
	if same {
		select {
		case <-changed:
		case <-time.After(20 * time.Second):
		case <-r.Context().Done():
		}
	}
	s.mu.Lock()
	s.polls--
	s.seen = time.Now()
	data := s.view()
	s.mu.Unlock()
	reply(w, nil, data)
}

func (s *server) command(w http.ResponseWriter, name, id, path, link, key, what, value string, parts []string, on bool) {
	s.mu.Lock()
	ready := !s.s.Accepted.IsZero()
	game := s.s.Game
	s.mu.Unlock()
	switch name {
	case "bye":
		s.change(func() { s.bye, s.seen = true, time.Now() })
		reply(w, nil, nil)
		return
	case "show":
		reply(w, s.window(), nil)
		return
	case "accept":
		s.change(func() { s.s.Accepted = time.Now(); s.save() })
		if game != "" {
			s.refresh()
		}
		reply(w, nil, nil)
		return
	case "quit":
		reply(w, nil, nil)
		s.leave()
		return
	}
	if !ready {
		reply(w, errors.New("please read and accept the warning first"), nil)
		return
	}
	switch name {
	case "browse":
		data, err := browse(path)
		reply(w, err, data)
	case "game":
		reply(w, s.setGame(path), nil)
	case "check":
		s.refresh()
		reply(w, nil, nil)
	case "stop":
		s.mu.Lock()
		if s.stop != nil {
			s.stop()
		}
		s.mu.Unlock()
		reply(w, nil, nil)
	case "set":
		err := s.set(what, id, value, on)
		if err == nil && what == "command" {
			s.look()
		}
		reply(w, err, nil)
	case "open":
		reply(w, s.openThing(what, id), nil)
	case "play":
		s.play()
		reply(w, nil, nil)
	case "log":
		s.change(func() { s.s.Log = nil; s.save() })
		reply(w, nil, nil)
	case "menu":
		err := toMenu(on)
		s.look()
		reply(w, err, nil)
		return
	case "share":
		err := s.setShare(on)
		go s.shareLogs(context.Background())
		reply(w, err, nil)
	case "errors":
		err := s.setErrors(on)
		go s.shareErrors(context.Background())
		reply(w, err, nil)
	case "silence":
		s.setSilence(on)
		reply(w, nil, nil)
	case "forget":
		s.forgetShared()
		reply(w, nil, nil)
	case "older":
		if on {
			s.queue("", "Removing the older EbonForge", func(ctx context.Context) error { return s.removeOlder(ctx, parts) })
		} else {
			s.keepOlder(parts)
		}
		reply(w, nil, nil)
	case "uninstall":
		s.queue("", "Uninstalling", func(context.Context) error { return s.uninstall(on) })
		reply(w, nil, nil)
	default:
		if game == "" {
			reply(w, errors.New("choose your game folder first"), nil)
			return
		}
		switch name {
		case "install":
			if _, ok := s.target(id); !ok {
				reply(w, errors.New("this addon isn't in the list any more"), nil)
				return
			}
			s.install(id, on)
			reply(w, nil, nil)
		case "answer":
			if !s.answer(key, parts) {
				reply(w, errors.New("this question is out of date"), nil)
				return
			}
			reply(w, nil, nil)
		case "link":
			repo, ok := repoFrom(link)
			if !ok {
				reply(w, errors.New("that isn't a link to a GitHub project. It looks like https://github.com/author/addon"), nil)
				return
			}
			s.install(s.idFor(repo), false)
			reply(w, nil, nil)
		case "update":
			s.queue(id, "Updating", func(ctx context.Context) error {
				ids := []string{id}
				if id == "" {
					ids = s.outdated(true)
				}
				s.want(ids)
				return s.app.update(ctx, ids)
			})
			reply(w, nil, nil)
		case "remove":
			s.reorder(id, "Removing", func() error { return s.remove(id, parts) })
			reply(w, nil, nil)
		case "restore":
			s.queue(id, "Putting the older copy back", func(context.Context) error { return s.restore(id) })
			reply(w, nil, nil)
		case "takeout":
			s.reorder("own:"+id, "Removing", func() error { return s.removeOther(id, parts) })
			reply(w, nil, nil)
		case "putback":
			s.reorder(key, "Putting it back", func() error { return s.putBack(key) })
			reply(w, nil, nil)
		case "fix":
			s.reorder("own:"+id, "Moving", func() error { return s.fix(id) })
			reply(w, nil, nil)
		default:
			http.Error(w, "unknown command", http.StatusNotFound)
		}
	}
}

// reorder is for jobs that move folders around. They only end once the new state is known, so no row stays behind.
func (a *app) reorder(id, text string, run func() error) {
	a.queue(id, text, func(context.Context) error {
		defer a.compareAll()
		return run()
	})
}

// idFor finds the project in the list, so that a pasted link and the list mean the same addon.
func (a *app) idFor(repo string) string {
	a.mu.Lock()
	defer a.mu.Unlock()
	for _, e := range a.cat.Addons {
		if strings.EqualFold(e.Repo, repo) {
			return e.ID
		}
	}
	for id, in := range a.s.Addons {
		if strings.EqualFold(in.Repo, repo) {
			return id
		}
	}
	return "gh:" + repo
}

func (s *server) setGame(path string) error {
	game, ok := resolveGame(path)
	if !ok {
		return errors.New("the game isn't in this folder. It's the one with Wow.exe in it")
	}
	addons := addonsDir(game)
	err := os.MkdirAll(addons, 0o755)
	if err == nil {
		var test string
		if test, err = os.MkdirTemp(filepath.Dir(addons), "ebonforge-"); err == nil {
			os.Remove(test)
		}
	}
	if err != nil {
		return err
	}
	s.change(func() {
		if s.s.Game != game {
			s.s.Game, s.s.Play = game, ""
			s.s.Addons = map[string]*installed{} // they belong to the other game folder
		}
		s.save()
	})
	s.look()
	s.refresh()
	return nil
}

func (s *server) set(what, id, value string, on bool) error {
	var err error
	s.change(func() {
		in := s.s.Addons[id]
		switch {
		case what == "auto" && id == "":
			s.s.Auto = on
		case what == "auto" && in != nil:
			in.Auto = on
		case what == "logs":
			s.s.NoLogs = !on
		case what == "play" && contains(s.options, value):
			s.s.Play = value
		case what == "command" && runtime.GOOS == "linux":
			s.s.Command = strings.TrimSpace(value)
			s.s.Play = map[bool]string{true: "command:" + s.s.Command}[s.s.Command != ""]
		default:
			err = errors.New("this can't be changed any more")
		}
		s.save()
	})
	return err
}

var versionName = regexp.MustCompile(`^[0-9]+(\.[0-9]+)*$`)

// openThing opens a page or folder. The window only says which one, the address always comes from here.
func (s *server) openThing(what, id string) error {
	s.mu.Lock()
	var address string
	repo := ""
	if e := s.cat.find(id); e != nil {
		repo = e.Repo
		if what == "post" && e.Post != "" {
			address = "https://discord.com/channels/" + s.cat.Forum + "/" + e.Post
		}
	} else if in := s.s.Addons[id]; in != nil {
		repo = in.Repo
	}
	for _, p := range s.plans {
		if repo == "" && p.For == id {
			repo = p.Repo
		}
	}
	if what == "post" && address == "" {
		for _, p := range s.cat.Posts {
			if p.Post == id {
				address = "https://discord.com/channels/" + s.cat.Forum + "/" + p.Post
			}
		}
	}
	game, newer := s.s.Game, s.cat.Launcher.Version
	s.mu.Unlock()
	switch what {
	case "page":
		if validRepo(repo) {
			address = "https://github.com/" + repo
		}
	case "issues":
		if validRepo(repo) {
			address = "https://github.com/" + repo + "/issues"
		}
	case "suggest":
		address = "https://github.com/myAgentic/Moophistos-Addons/issues/new?title=" + url.QueryEscape("Addon for EbonForge: ") + "&body=" + url.QueryEscape("Name:\nLink to its GitHub page:\nLink to its post in #addons:\n")
	case "launcher":
		address = "https://github.com/myAgentic/Moophistos-Addons/releases"
		if versionName.MatchString(newer) {
			address += "/tag/EbonForge-v" + newer
		}
	case "project":
		address = "https://github.com/myAgentic/Moophistos-Addons"
	case "folder":
		if game != "" {
			return openPath(addonsDir(game))
		}
	case "send":
		if _, err := s.fileToSend(time.Now()); err != nil {
			return err
		}
		return openPath(s.logsDir())
	case "logs":
		os.MkdirAll(s.logsDir(), 0o755)
		return openPath(s.logsDir())
	case "backups":
		dir := filepath.Join(s.dir, "backups")
		os.MkdirAll(dir, 0o755)
		return openPath(dir)
	}
	if address == "" {
		return errors.New("there is no page for this")
	}
	return openPath(address)
}

// play updates what is outdated and starts the game.
func (a *app) play() {
	a.queue("", "Getting ready to play", func(ctx context.Context) error {
		a.mu.Lock()
		auto, last := a.s.Auto, a.checked
		a.mu.Unlock()
		if !a.gameOpen() {
			if auto && time.Since(last) > 10*time.Minute {
				if err := a.check(ctx); err != nil && ctx.Err() == nil {
					a.note("note", "Playing without looking for updates: %s.", err)
				}
			}
			if err := a.update(ctx, a.gameClosed()); err != nil && ctx.Err() == nil {
				a.note("note", "Playing without all updates: %s.", err)
			}
		}
		if ctx.Err() != nil {
			return ctx.Err()
		}
		file := a.playFile()
		if file == "" {
			return errors.New("there is no program to start in your game folder")
		}
		a.keepSilence()
		a.step("", "Starting "+wayName(file))
		if err := startProgram(file); err != nil {
			return err
		}
		time.Sleep(3 * time.Second)
		return nil
	})
}

func (a *app) playFile() string {
	a.mu.Lock()
	chosen, game, command := a.s.Play, a.s.Game, a.s.Command
	a.mu.Unlock()
	options := waysToStart(playable(game), game, command)
	if contains(options, chosen) {
		return chosen
	}
	if len(options) > 0 {
		return options[0]
	}
	return ""
}

// takeZip receives a zip that was dropped on the window, for addons that only exist as a file on Discord.
func (s *server) takeZip(r *http.Request) error {
	s.mu.Lock()
	ready := !s.s.Accepted.IsZero() && s.s.Game != ""
	s.mu.Unlock()
	if !ready {
		return errors.New("choose your game folder first")
	}
	file, err := os.CreateTemp(s.dir, "download-*.zip")
	if err != nil {
		return err
	}
	n, err := io.Copy(file, io.LimitReader(r.Body, maxDownload+1))
	file.Close()
	if err == nil && n > maxDownload {
		err = errors.New("this file is too large for an addon")
	}
	var p *plan
	if err == nil {
		p, err = s.app.open(file.Name(), false)
	}
	if err != nil {
		os.Remove(file.Name())
		return err
	}
	name := strings.TrimSuffix(filepath.Base(filepath.Clean("/"+r.URL.Query().Get("name"))), ".zip")
	main := p.pack.Parts[0]
	for _, one := range p.pack.Parts { // the one whose name the others start with
		if len(one.Name) < len(main.Name) && strings.HasPrefix(strings.ToLower(main.Name), strings.ToLower(one.Name)) {
			main = one
		}
	}
	p.For, p.Name = "zip:"+main.Name, main.Title
	p.Label = s.labelOf(p, main.Name, name)
	p.version = "z:" + p.Label
	s.compare(p)
	p.Clashes = s.wouldClash(p.pack, p.For, nil)
	s.offer(p)
	return nil
}

// browse lists folders for choosing the game folder.
func browse(path string) (any, error) {
	type folder struct {
		Name string `json:"name"`
		Path string `json:"path"`
		Game bool   `json:"game"`
	}
	list := []folder{}
	if path == "" {
		for _, dir := range startPlaces() {
			list = append(list, folder{dir, dir, isGame(dir)})
		}
		return map[string]any{"path": "", "up": "", "folders": list}, nil
	}
	path = filepath.Clean(path)
	if !filepath.IsAbs(path) {
		return nil, errors.New("this isn't a folder")
	}
	entries, err := os.ReadDir(path)
	if err != nil {
		return nil, err
	}
	for _, e := range entries {
		if e.IsDir() && !hiddenFolder(e.Name()) && !strings.HasPrefix(e.Name(), "$") {
			dir := filepath.Join(path, e.Name())
			list = append(list, folder{e.Name(), dir, isGame(dir)})
		}
	}
	sort.Slice(list, func(i, j int) bool { return strings.ToLower(list[i].Name) < strings.ToLower(list[j].Name) })
	up := filepath.Dir(path)
	if up == path {
		up = ""
	}
	return map[string]any{"path": path, "up": up, "top": up == "", "folders": list, "game": isGame(path)}, nil
}

// view is everything the window shows. The caller holds the lock.
func (a *app) view() map[string]any {
	type listed struct {
		entry
		Page  string   `json:"page"`
		State string   `json:"state"` // "", "mine", "found", or "part" for a module of a suite that is installed
		Wants []string `json:"wants"`
		Parts []string `json:"parts"` // the names of its modules
		Suite string   `json:"suite"` // the name of the suite that has it as a module

		Players *players `json:"players,omitempty"` // only for addons that count them
	}
	type mine struct {
		ID       string    `json:"id"`
		Name     string    `json:"name"`
		By       string    `json:"by"`
		Label    string    `json:"label"`
		Next     string    `json:"next"` // the newer version, if there is one
		Why      string    `json:"why"`  // why it couldn't be checked
		Auto     bool      `json:"auto"`
		Zip      bool      `json:"zip"`
		Listed   bool      `json:"listed"`
		Page     bool      `json:"page"`
		Post     bool      `json:"post"`
		When     time.Time `json:"when"`
		Folders  []string  `json:"folders"`
		Modules  []string  `json:"modules"` // the names of the modules that are there
		Older    bool      `json:"older"`
		LeftOut  []string  `json:"leftOut"`
		Skip     []string  `json:"skip"` // parts that aren't wanted
		Safe     bool      `json:"safe"` // it went through the safety check
		Scanned  bool      `json:"scanned"`
		Agreed   []string  `json:"agreed"`
		Can      []string  `json:"can"`
		Held     []string  `json:"held"`    // why the newer version is held back
		Waits    string    `json:"waits"`   // why it only goes in when the game is closed
		Reload   bool      `json:"reload"`  // it's new since the game was started, and a /reload is enough
		Restart  bool      `json:"restart"` // it's in the folder, and the game finds it at its next start
		IsTested bool      `json:"checked"`
	}
	found := map[string]bool{}
	for _, f := range a.found {
		for _, id := range f.IDs {
			found[id] = true
		}
	}
	list := make([]listed, 0, len(a.cat.Addons))
	for _, e := range a.cat.Addons {
		l := listed{entry: e, Page: e.Repo}
		l.Downloads = a.downloadsOf(&e)
		if herd, ok := a.herds[e.Folder]; ok {
			l.Players = &herd
		}
		if a.s.Addons[e.ID] != nil {
			l.State = "mine"
		} else if found[e.ID] {
			l.State = "found"
		}
		for _, need := range e.Needs {
			if other := a.cat.find(need); other != nil {
				l.Wants = append(l.Wants, other.Name)
			}
		}
		for _, id := range e.Modules {
			l.Parts = append(l.Parts, a.cat.find(id).Name)
		}
		if suite := a.cat.suiteOf(e.ID); suite != nil {
			l.Suite = suite.Name
			if l.State != "mine" && (a.managerOf(e.Folder) == suite.ID || contains(a.beside, e.ID)) {
				l.State = "part"
			}
		}
		list = append(list, l)
	}
	own := make([]mine, 0, len(a.s.Addons))
	for id, in := range a.s.Addons {
		m := mine{ID: id, Name: in.Name, Label: in.Label, Auto: in.Auto, Zip: in.Repo == "", When: in.When, Why: a.failed[id],
			Page: in.Repo != "", Older: len(a.backups(id)) > 0, LeftOut: in.LeftOut, Skip: in.Skip, Safe: in.Checked, Scanned: in.Scanned, Agreed: in.Agreed, Can: in.Can}
		if e := a.cat.find(id); e != nil {
			m.Listed, m.By, m.Post = true, e.By, e.Post != ""
		} else if in.Repo != "" {
			m.By, _, _ = strings.Cut(in.Repo, "/")
		}
		if v, ok := a.newest[id]; ok {
			m.IsTested = true
			if v.ID != in.Version {
				m.Next = v.Label
				if a.running {
					m.Waits = a.waitsFor(id)
				}
				if in.Held != nil && in.Held.Version == v.ID {
					m.Held = in.Held.Why
				}
			}
		}
		m.Reload, m.Restart = a.running && a.during.reload[id], a.running && a.during.unseen[id]
		for name := range in.Folders {
			m.Folders = append(m.Folders, name)
			if one := a.cat.moduleIn(id, name); one != nil {
				m.Modules = append(m.Modules, one.Name)
			}
		}
		sort.Strings(m.Folders)
		sort.Strings(m.Modules)
		own = append(own, m)
	}
	slices.SortFunc(own, func(a, b mine) int {
		return cmp.Or(strings.Compare(strings.ToLower(a.Name), strings.ToLower(b.Name)), strings.Compare(a.ID, b.ID))
	})

	type program struct {
		File string `json:"file"`
		Name string `json:"name"`
	}
	programs := []program{}
	play := ""
	for _, file := range a.options {
		programs = append(programs, program{file, wayName(file)})
		if play == "" || strings.EqualFold(file, a.s.Play) {
			play = file
		}
	}
	type gone struct {
		Key     string    `json:"key"`
		Name    string    `json:"name"`
		Folders []string  `json:"folders"`
		When    time.Time `json:"when"`
	}
	removed := []gone{}
	for _, one := range a.s.Removed {
		removed = append(removed, gone{one.Key, one.Name, one.Folders, one.When})
	}
	lines := make([]logLine, 0, len(a.s.Log))
	for i := len(a.s.Log) - 1; i >= 0 && len(lines) < 100; i-- {
		lines = append(lines, a.s.Log[i])
	}
	newer := ""
	if isNewer(a.cat.Launcher.Version, appVersion) {
		newer = a.cat.Launcher.Version
	}
	addons := ""
	if a.s.Game != "" {
		addons = addonsDir(a.s.Game)
	}
	return map[string]any{
		"rev": a.rev, "version": appVersion, "newer": newer, "accepted": !a.s.Accepted.IsZero(), "leaving": a.leaving, "older": a.olderOnes(), "counted": a.cat.Counted,
		"downloads": sumOf(a.tallies["myagentic/moophistos-addons"].Files, true, "EbonForge"),
		"game":      a.s.Game, "addons": addons, "guesses": append([]string{}, a.guesses...), "running": a.running,
		"play": play, "programs": programs, "auto": a.s.Auto, "logs": !a.s.NoLogs, "silence": a.s.Silence, "fights": a.fights, "canShare": shareAt != "", "share": a.s.Share, "shareSaid": a.s.ShareSaid, "link": a.link, "sharedAt": a.sharedAt, "shared": a.s.ShareKey != "", "sample": a.sample, "errors": a.s.Errors, "errorsSaid": a.s.ErrorsSaid, "errorsFound": len(a.errs), "errorSample": errorSample(a.errs), "system": runtime.GOOS, "command": a.s.Command, "antivirus": a.antivirus, "menu": a.menu, "boxed": boxed,
		"busy": a.busy, "waiting": append([]string{}, a.waiting...), "checked": a.checked, "live": a.live, "updated": a.cat.Updated,
		"compared": a.around.facts != nil, "read": a.around.read, "clashes": append([]clash{}, a.around.clashes...),
		"others": append([]otherAddon{}, a.around.others...), "needed": a.around.needed, "removed": removed,
		"categories": a.cat.Categories, "list": list, "posts": a.cat.Posts, "mine": own, "found": append([]foundFolder{}, a.found...), "plan": a.question(), "log": lines,
	}
}

var startOfVersion = regexp.MustCompile(`^[vV]?([0-9]+(?:\.[0-9]+)*)`)

// laterThan compares what addons say about themselves. When in doubt, it's no.
func laterThan(one, other string) bool {
	a, b := startOfVersion.FindStringSubmatch(one), startOfVersion.FindStringSubmatch(other)
	return a != nil && b != nil && isNewer(a[1], b[1])
}

// isNewer compares versions like 1.10.0 and 1.9.2.
func isNewer(one, other string) bool {
	a, b := strings.Split(one, "."), strings.Split(other, ".")
	for i := range max(len(a), len(b)) {
		var x, y int
		if i < len(a) {
			x, _ = strconv.Atoi(a[i])
		}
		if i < len(b) {
			y, _ = strconv.Atoi(b[i])
		}
		if x != y {
			return x > y
		}
	}
	return false
}

// window opens the window. When its browser ends, so does the program.
func (s *server) window() error {
	return openWindow(s.address(), s.dir, func() { s.change(func() { s.bye, s.seen = true, time.Now() }) })
}

var browser atomic.Pointer[os.Process] // the one that shows the window, if this program has started it

// closeWindow ends the browser that was started only for the window, in case it's still there.
func closeWindow() {
	if p := browser.Load(); p != nil {
		p.Kill()
	}
}

// waitFor calls closed when a browser ends. One that ends at once only passed the address on to a window that is
// already open.
func waitFor(c *exec.Cmd, closed func()) {
	start := time.Now()
	browser.Store(c.Process)
	c.Wait()
	browser.CompareAndSwap(c.Process, nil)
	if time.Since(start) > 5*time.Second {
		closed()
	}
}

// leave lets the window close itself, and then ends the program.
func (s *server) leave() {
	s.change(func() { s.leaving = true })
	go func() {
		time.Sleep(1200 * time.Millisecond)
		closeWindow()
		s.end()
	}()
}

func (s *server) address() string { return "http://" + s.host + "/#" + s.key }

// watch ends the program once its window is gone and nothing is being installed.
func (s *server) watch() {
	for range time.Tick(time.Second) {
		s.mu.Lock()
		away := time.Since(s.seen)
		gone := s.polls == 0 && s.busy == nil && len(s.waiting) == 0 && (s.bye && away > 4*time.Second || away > 10*time.Minute)
		s.mu.Unlock()
		if gone {
			s.end()
			return
		}
	}
}

func listen() (net.Listener, error) { return net.Listen("tcp", "127.0.0.1:0") }
