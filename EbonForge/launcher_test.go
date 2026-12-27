package main

import (
	"archive/zip"
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"testing"
	"time"
)

// makeZip builds a zip from names and contents.
func makeZip(files map[string]string) []byte {
	var out bytes.Buffer
	z := zip.NewWriter(&out)
	names := make([]string, 0, len(files))
	for name := range files {
		names = append(names, name)
	}
	sort.Strings(names)
	for _, name := range names {
		w, err := z.Create(name)
		if err != nil {
			panic(err)
		}
		io.WriteString(w, files[name])
	}
	z.Close()
	return out.Bytes()
}

func read(t *testing.T, files map[string]string, source bool) (*pack, error) {
	t.Helper()
	data := makeZip(files)
	z, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil {
		t.Fatal(err)
	}
	return readPack(z, source)
}

func describe(p *pack) string {
	var words []string
	for _, one := range p.Parts {
		var files []string
		for _, f := range one.files {
			files = append(files, f.rel)
		}
		sort.Strings(files)
		words = append(words, one.Name+"["+strings.Join(files, " ")+"]")
	}
	return strings.Join(words, " ") + " left out: " + strings.Join(p.LeftOut, " ")
}

const toc = "## Interface: 30300\n## Title: |cff00ff00Test|r Addon\n## Version: 1.2\nmain.lua\n"

func TestReadPack(t *testing.T) {
	for name, c := range map[string]struct {
		files  map[string]string
		source bool
		want   string
	}{
		"plain folder": {map[string]string{"Foo/Foo.toc": toc, "Foo/main.lua": "", "Foo/art/a.tga": "", "Foo/LICENSE": "", "Foo/notes.pdf": ""}, false,
			"Foo[Foo.toc LICENSE art/a.tga main.lua] left out: "},
		"project at the top": {map[string]string{"Foo-abc123/Foo.toc": toc, "Foo-abc123/main.lua": "", "Foo-abc123/tests/lua51.exe": "", "Foo-abc123/.github/x.md": "", "Foo-abc123/README.md": ""}, true,
			"Foo[Foo.toc README.md main.lua] left out: lua51.exe"},
		"folder inside a project, tools outside": {map[string]string{"r-1/Foo/Foo.toc": toc, "r-1/Foo/main.lua": "", "r-1/tools/build.ps1": "", "r-1/README.md": ""}, true,
			"Foo[Foo.toc main.lua] left out: "},
		"a program next to the addon in a packed file": {map[string]string{"Foo/Foo.toc": toc, "Setup.exe": "MZ"}, false,
			"Foo[Foo.toc] left out: Setup.exe"},
		"several addons": {map[string]string{"Interface/AddOns/A/A.toc": toc, "Interface/AddOns/B/B.toc": toc, "Interface/AddOns/B/libs/C/C.toc": toc}, false,
			"A[A.toc] B[B.toc libs/C/C.toc] left out: "},
		"no copy of the game's own addon": {map[string]string{"r/Foo/Foo.toc": toc, "r/ProjectEbonhold/ProjectEbonhold.toc": toc, "r/Blizzard_AuctionUI/Blizzard_AuctionUI.toc": toc}, true,
			"Foo[Foo.toc] left out: "},
		"one toc per game version": {map[string]string{"q-1/Questie.toc": "## Interface: 00000", "q-1/Questie-335.toc": toc, "q-1/Questie-335-TBC.toc": toc, "q-1/Questie-Classic.toc": "## Interface: 11502"}, true,
			"Questie-335[Questie-335-TBC.toc Questie-335.toc Questie-Classic.toc Questie.toc] left out: "},
		"folder and toc spelled differently": {map[string]string{"r/foo_bar/Foo_Bar.toc": toc}, true, "Foo_Bar[Foo_Bar.toc] left out: "},
		"windows slashes":                    {map[string]string{`Foo\Foo.toc`: toc, `Foo\sub\x.lua`: ""}, false, "Foo[Foo.toc sub/x.lua] left out: "},
		"names windows can't have":           {map[string]string{"Foo/Foo.toc": toc, "Foo/a:b.lua": "", "Foo/con.lua": "", "Foo/x .lua": "", "Foo/bad./y.lua": "", "Foo/z?.lua": ""}, false, "Foo[Foo.toc x .lua] left out: "},
		"twice, only the case differs":       {map[string]string{"Foo/Foo.toc": toc, "Foo/A.lua": "1", "Foo/a.lua": "2"}, false, "Foo[A.lua Foo.toc] left out: "},
	} {
		p, err := read(t, c.files, c.source)
		if err != nil {
			t.Errorf("%s: %v", name, err)
		} else if got := describe(p); got != c.want {
			t.Errorf("%s:\n got %s\nwant %s", name, got, c.want)
		}
	}
	p, _ := read(t, map[string]string{"Foo/Foo.toc": toc}, false)
	if p.Parts[0].Title != "Test Addon" || p.Parts[0].Version != "1.2" {
		t.Errorf("title and version: %q %q", p.Parts[0].Title, p.Parts[0].Version)
	}
	for name, files := range map[string]map[string]string{
		"climbs out":       {"Foo/Foo.toc": toc, "Foo/../../evil.lua": ""},
		"climbs out, back": {"Foo/Foo.toc": toc, `..\..\evil.lua`: ""},
		"from the root":    {"Foo/Foo.toc": toc, "/evil.lua": ""},
		"other drive":      {"Foo/Foo.toc": toc, "C:/evil.lua": ""},
		"no addon":         {"readme.txt": ""},
		"only the game's":  {"ProjectEbonhold/ProjectEbonhold.toc": toc},
	} {
		if p, err := read(t, files, false); err == nil {
			t.Errorf("%s was accepted: %s", name, describe(p))
		}
	}
}

// fakeHub is a GitHub with a few projects.
type fakeHub struct {
	*httptest.Server
	mu       sync.Mutex
	projects map[string]*project
	moved    map[string]string
	apiDown  bool
	busy     bool
	apiCalls int // but not those that only count downloads
	counted  int
	list     string
	asked    []string
	slow     time.Duration // how long a download takes
}

type project struct {
	tag    string
	assets map[string][]byte
	digest map[string]string
	sha    string
	source []byte
	counts []map[string]int // downloads, one map for each release
}

func newHub(t *testing.T) (*fakeHub, *github) {
	h := &fakeHub{projects: map[string]*project{}, moved: map[string]string{}}
	h.Server = httptest.NewServer(http.HandlerFunc(h.serve))
	t.Cleanup(h.Close)
	g := &github{web: h.URL + "/web", api: h.URL + "/api", code: h.URL + "/code", raw: h.URL + "/raw", trusted: func(u *url.URL) bool { return "http://"+u.Host == h.URL }}
	g.start()
	return h, g
}

func (h *fakeHub) serve(w http.ResponseWriter, r *http.Request) {
	h.mu.Lock()
	defer h.mu.Unlock()
	h.asked = append(h.asked, r.URL.Path)
	if h.busy {
		w.Header().Set("Retry-After", "120")
		w.WriteHeader(429)
		return
	}
	where, rest, _ := strings.Cut(strings.TrimPrefix(r.URL.Path, "/"), "/")
	if where == "raw" {
		if h.list == "" {
			w.WriteHeader(404)
			return
		}
		io.WriteString(w, h.list)
		return
	}
	rest = strings.TrimPrefix(rest, "repos/")
	bits := strings.SplitN(rest, "/", 3)
	if len(bits) < 3 {
		w.WriteHeader(404)
		return
	}
	repo := bits[0] + "/" + strings.TrimSuffix(bits[1], ".git")
	if to := h.moved[repo]; to != "" {
		http.Redirect(w, r, strings.Replace(r.URL.String(), repo, to, 1), 301)
		return
	}
	p := h.projects[repo]
	if p == nil {
		w.WriteHeader(404)
		return
	}
	link := func(name string) string {
		return h.URL + "/web/" + repo + "/releases/download/" + url.PathEscape(p.tag) + "/" + name
	}
	switch path := bits[2]; {
	case where == "web" && path == "releases/latest" && p.tag != "":
		http.Redirect(w, r, h.URL+"/web/"+repo+"/releases/tag/"+url.PathEscape(p.tag), 302)
	case where == "web" && path == "releases/latest":
		http.Redirect(w, r, h.URL+"/web/"+repo+"/releases", 302)
	case where == "web" && path == "info/refs":
		line := p.sha + " HEAD\x00multi_ack symref=HEAD:refs/heads/main\n"
		fmt.Fprintf(w, "001e# service=git-upload-pack\n0000%04x%s", len(line)+4, line)
	case where == "api":
		if path == "releases" {
			h.counted++
		} else {
			h.apiCalls++
		}
		if h.apiDown {
			w.WriteHeader(403)
			return
		}
		if path == "releases" {
			releases := []any{}
			for _, release := range p.counts {
				files := []any{}
				for name, count := range release {
					files = append(files, map[string]any{"name": name, "download_count": count})
				}
				releases = append(releases, map[string]any{"assets": files})
			}
			json.NewEncoder(w).Encode(releases)
			return
		}
		var assets []map[string]string
		for name := range p.assets {
			assets = append(assets, map[string]string{"name": name, "browser_download_url": link(name), "digest": p.digest[name]})
		}
		json.NewEncoder(w).Encode(map[string]any{"assets": assets})
	case where == "web" && strings.HasPrefix(path, "releases/expanded_assets/"):
		for name := range p.assets {
			fmt.Fprintf(w, `<a href="/web/%s/releases/download/%s/%s" rel="nofollow">x</a>`, repo, url.PathEscape(p.tag), name)
		}
	case where == "web" && strings.HasPrefix(path, "releases/download/"):
		body := p.assets[filepath.Base(path)]
		if h.slow > 0 {
			w.Header().Set("Content-Length", fmt.Sprint(len(body)))
			h.mu.Unlock()
			for i := range 40 {
				w.Write(body[len(body)*i/40 : len(body)*(i+1)/40])
				w.(http.Flusher).Flush()
				time.Sleep(h.slow / 40)
			}
			h.mu.Lock()
			return
		}
		w.Write(body)
	case where == "code" && strings.HasPrefix(path, "zip/"):
		w.Write(p.source)
	default:
		w.WriteHeader(404)
	}
}

type world struct {
	*testing.T
	hub *fakeHub
	app *app
	add string // the AddOns folder
}

const testList = `{"format":1,"updated":"2099-01-01","launcher":{"version":"9.0.0"},"forum":"1429854156444794884","categories":["One"],"addons":[
 {"id":"foo","name":"Foo","by":"Ann","about":"","cat":"One","repo":"ann/foo","folder":"Foo","post":"1429854156444794885"},
 {"id":"base","name":"Base","by":"Ann","about":"","cat":"One","repo":"ann/base","folder":"Base"},
 {"id":"child","name":"Child","by":"Ann","about":"","cat":"One","repo":"ann/child","folder":"Child","needs":["base"]},
 {"id":"suite","name":"Suite","by":"Bob","about":"","cat":"One","repo":"bob/suite","folder":"Suite"},
 {"id":"rival","name":"Rival","by":"Cat","about":"","cat":"One","repo":"cat/rival","folder":"Suite"},
 {"id":"head","name":"Head","by":"Dan","about":"","cat":"One","repo":"dan/head","folder":"Head","source":"branch"}],
 "posts":[{"name":"Only there","post":"1429854156444794886"}]}`

func newWorld(t *testing.T) *world {
	hub, gh := newHub(t)
	hub.list = testList
	dir, game := t.TempDir(), t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "addons.json"), []byte(testList), 0o644); err != nil {
		t.Fatal(err)
	}
	os.WriteFile(filepath.Join(game, "Wow.exe"), nil, 0o644)
	os.MkdirAll(filepath.Join(game, "Interface", "AddOns"), 0o755)
	os.MkdirAll(filepath.Join(game, "WTF"), 0o755)
	os.WriteFile(filepath.Join(game, "WTF", "Config.wtf"), []byte("mine"), 0o644)
	a := newApp(dir, gh)
	a.change(func() { a.s.Game, a.s.Accepted = game, time.Now(); a.save() })
	return &world{t, hub, a, filepath.Join(game, "Interface", "AddOns")}
}

func (w *world) release(repo, tag, folder, body string) {
	w.hub.mu.Lock()
	defer w.hub.mu.Unlock()
	version := strings.TrimPrefix(tag, "v")
	w.hub.projects[repo] = &project{tag: tag, assets: map[string][]byte{folder + "-" + version + ".zip": makeZip(map[string]string{
		folder + "/" + folder + ".toc": "## Interface: 30300\n## Version: " + version + "\nmain.lua", folder + "/main.lua": body})}}
}

func (w *world) wait() {
	w.Helper()
	for range 2000 {
		w.app.mu.Lock()
		idle := w.app.busy == nil && len(w.app.waiting) == 0
		w.app.mu.Unlock()
		if idle {
			return
		}
		time.Sleep(2 * time.Millisecond)
	}
	w.Fatal("a job never ended")
}

func (w *world) file(path string) string {
	data, err := os.ReadFile(filepath.Join(w.add, path))
	if err != nil {
		return "missing"
	}
	return string(data)
}

func (w *world) lastLog() string {
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	if len(w.app.s.Log) == 0 {
		return ""
	}
	return w.app.s.Log[len(w.app.s.Log)-1].Text
}

func (w *world) is(what, got, want string) {
	w.Helper()
	if got != want {
		w.Errorf("%s: got %q, want %q", what, got, want)
	}
}

func (w *world) clean() {
	w.Helper()
	left, _ := filepath.Glob(filepath.Join(filepath.Dir(w.add), "ebonforge-*"))
	temp, _ := filepath.Glob(filepath.Join(w.app.dir, "download-*"))
	if len(left)+len(temp) > 0 {
		w.Errorf("left behind: %v %v", left, temp)
	}
	w.is("the game's settings", func() string {
		d, _ := os.ReadFile(filepath.Join(filepath.Dir(filepath.Dir(w.add)), "WTF", "Config.wtf"))
		return string(d)
	}(), "mine")
}

func TestInstallAndUpdate(t *testing.T) {
	w := newWorld(t)
	w.release("ann/foo", "v1.0", "Foo", "one")
	w.app.install("foo", false)
	w.wait()
	w.is("installed", w.file("Foo/main.lua"), "one")
	w.is("log", w.lastLog(), "Installed Foo 1.0.")
	os.WriteFile(filepath.Join(w.add, "Foo", "mysound.ogg"), []byte("mine"), 0o644) // somebody's own file
	os.WriteFile(filepath.Join(w.add, "Foo", "odd.exe"), []byte("MZ"), 0o644)

	calls := w.hub.apiCalls
	w.app.refresh()
	w.wait()
	if w.hub.apiCalls != calls {
		t.Error("looking for updates used the API, which allows only 60 requests an hour")
	}
	w.is("nothing new", w.lastLog(), "Installed Foo 1.0.")

	w.release("ann/foo", "v1.1", "Foo", "two")
	w.app.refresh()
	w.wait()
	w.is("updated by itself", w.file("Foo/main.lua"), "two")
	w.is("own file kept", w.file("Foo/mysound.ogg"), "mine")
	w.is("program not kept", w.file("Foo/odd.exe"), "missing")
	w.is("log", w.lastLog(), "Updated Foo from 1.0 to 1.1.")

	w.app.queue("foo", "Back", func(context.Context) error { return w.app.restore("foo") })
	w.wait()
	w.is("older copy back", w.file("Foo/main.lua"), "one")
	w.is("with everything", w.file("Foo/odd.exe"), "MZ")
	w.app.refresh()
	w.wait()
	w.is("stays at the older version", w.file("Foo/main.lua"), "one")
	if got := w.app.outdated(true); len(got) != 1 {
		t.Errorf("a newer version is still offered: %v", got)
	}
	w.app.queue("foo", "Back", func(context.Context) error { return w.app.restore("foo") })
	w.wait()
	w.is("and forward again", w.file("Foo/main.lua"), "two")

	w.app.queue("foo", "Remove", func(context.Context) error { return w.app.remove("foo", nil) })
	w.wait()
	w.is("removed", w.file("Foo/main.lua"), "missing")
	if n := len(w.app.backups("foo")); n == 0 || n > keepBackups {
		t.Errorf("%d backups", n)
	}
	w.clean()
	again, err := loadSettings(filepath.Join(w.app.dir, "settings.json"))
	if err != nil || len(again.Addons) != 0 || again.Game != w.app.s.Game {
		t.Errorf("settings on disk: %+v %v", again, err)
	}
}

func TestQuestions(t *testing.T) {
	w := newWorld(t)
	w.hub.projects["bob/suite"] = &project{tag: "2", assets: map[string][]byte{"suite.zip": makeZip(map[string]string{
		"Suite/Suite.toc": toc, "Suite_Extra/Suite_Extra.toc": toc, "Suite_Skin/Suite_Skin.toc": toc, "install.bat": "x"})}}
	w.app.install("suite", false)
	w.wait()
	p := w.question()
	if p == nil || len(p.Parts) != 3 || strings.Join(p.LeftOut, "") != "install.bat" || w.file("Suite/Suite.toc") != "missing" {
		t.Fatalf("no question: %+v", p)
	}
	if w.app.answer("wrong", []string{"Suite"}) {
		t.Error("took a wrong key")
	}
	w.app.answer(p.Key, []string{"Suite", "Suite_Extra"})
	w.wait()
	w.is("chosen part", w.file("Suite_Extra/Suite_Extra.toc"), toc)
	w.is("other part", w.file("Suite_Skin/Suite_Skin.toc"), "missing")
	w.is("log", w.lastLog(), "Suite came with files that aren't addon files. They were not installed: install.bat.")

	w.hub.projects["bob/suite"] = &project{tag: "3", assets: map[string][]byte{"suite.zip": makeZip(map[string]string{
		"Suite/Suite.toc": toc, "Suite_Skin/Suite_Skin.toc": toc, "Suite_New/Suite_New.toc": toc})}}
	w.app.refresh()
	w.wait()
	w.is("still not wanted", w.file("Suite_Skin/Suite_Skin.toc"), "missing")
	w.is("new part", w.file("Suite_New/Suite_New.toc"), toc)
	w.is("part that is gone", w.file("Suite_Extra/Suite_Extra.toc"), "missing")

	// another addon with the same folder takes it over
	w.release("cat/rival", "1", "Suite", "rival")
	w.app.install("rival", false)
	w.wait()
	p = w.question()
	if p == nil || p.Parts[0].Replaces != "Suite" {
		t.Fatalf("no question about the other addon: %+v", p)
	}
	w.app.answer(p.Key, nil)
	w.wait()
	w.is("declined", w.file("Suite/main.lua"), "missing")
	w.app.install("rival", false)
	w.wait()
	w.app.answer(w.question().Key, []string{"Suite"})
	w.wait()
	w.is("taken over", w.file("Suite/main.lua"), "rival")
	if w.app.managerOf("Suite") != "rival" || w.app.managerOf("Suite_New") != "suite" {
		t.Error("folders belong to the wrong addon")
	}
	w.clean()
}

func TestWhatWasThereBefore(t *testing.T) {
	w := newWorld(t)
	os.MkdirAll(filepath.Join(w.add, "Foo"), 0o755)
	os.WriteFile(filepath.Join(w.add, "Foo", "Foo.toc"), []byte("## Version: 0.5"), 0o644)
	os.WriteFile(filepath.Join(w.add, "Foo", "main.lua"), []byte("by hand"), 0o644)
	os.WriteFile(filepath.Join(w.add, "Foo", "extra.lua"), []byte("own"), 0o644)
	os.MkdirAll(filepath.Join(w.add, "Unknown"), 0o755)
	w.app.look()
	if f := w.app.found; len(f) != 1 || f[0].Folder != "Foo" || f[0].Version != "0.5" {
		t.Fatalf("found %+v", f)
	}
	w.release("ann/foo", "1.0", "Foo", "one")
	w.app.install("foo", false)
	w.wait()
	if w.question() == nil || w.question().Parts[0].Replaces != "yours" {
		t.Fatal("it should ask before it replaces something")
	}
	w.app.install("foo", true)
	w.wait()
	w.is("replaced", w.file("Foo/main.lua"), "one")
	w.is("unknown file kept", w.file("Foo/extra.lua"), "own")
	w.app.queue("foo", "Back", func(context.Context) error { return w.app.restore("foo") })
	w.wait()
	w.is("as it was", w.file("Foo/main.lua"), "by hand")

	// a copy that is newer than the one on GitHub is never replaced without a question
	os.WriteFile(filepath.Join(w.add, "Child.toc"), nil, 0o644)
	os.MkdirAll(filepath.Join(w.add, "Child"), 0o755)
	os.WriteFile(filepath.Join(w.add, "Child", "Child.toc"), []byte("## Version: v1.10 test"), 0o644)
	w.release("ann/child", "1.9", "Child", "c")
	w.app.install("child", true)
	w.wait()
	w.is("newer copy kept", w.file("Child/main.lua"), "missing")
	if !strings.Contains(w.lastLog(), "You have version 1.10 test") {
		t.Error(w.lastLog())
	}
	w.app.install("child", false)
	w.wait()
	if p := w.question(); p == nil || p.Parts[0].Newer != "1.10 test" {
		t.Fatalf("no word about the newer copy: %+v", p)
	}
	w.app.answer(w.question().Key, nil)
	os.RemoveAll(filepath.Join(w.add, "Child"))

	os.MkdirAll(filepath.Join(w.add, "Base", ".git"), 0o755)
	os.WriteFile(filepath.Join(w.add, "Base", "work.lua"), []byte("mine"), 0o644)
	w.release("ann/base", "1", "Base", "x")
	w.app.install("base", true)
	w.wait()
	w.is("a git project is left alone", w.file("Base/work.lua"), "mine")
	if !strings.Contains(w.lastLog(), "git project") {
		t.Error(w.lastLog())
	}
	w.clean()
}

func TestNeeded(t *testing.T) {
	w := newWorld(t)
	w.release("ann/child", "1", "Child", "c")
	w.release("ann/base", "1", "Base", "b")
	w.app.install("child", false)
	w.wait()
	w.is("what it needs came along", w.file("Base/main.lua"), "b")
}

func TestSources(t *testing.T) {
	w := newWorld(t)
	// no release: the newest commit
	one, two := strings.Repeat("a", 40), strings.Repeat("b", 40)
	w.hub.projects["dan/head"] = &project{tag: "v0", sha: one, source: makeZip(map[string]string{"head-1/Head.toc": "## Interface: 30300", "head-1/main.lua": "first"})}
	w.app.install("head", false)
	w.wait()
	w.is("from the project itself", w.file("Head/main.lua"), "first")
	w.hub.projects["dan/head"] = &project{tag: "v0", sha: two, source: makeZip(map[string]string{"head-2/Head.toc": "## Interface: 30300", "head-2/main.lua": "second"})}
	w.app.refresh()
	w.wait()
	w.is("a new commit is an update", w.file("Head/main.lua"), "second")

	// the API has had enough: the release page has the same files
	w.hub.apiDown = true
	w.release("ann/foo", "v2 beta", "Foo", "page")
	w.app.install("foo", false)
	w.wait()
	w.is("without the API", w.file("Foo/main.lua"), "page")
	w.hub.apiDown = false

	// renamed, and a checksum that fits
	w.release("eve/base", "5", "Base", "moved")
	for name, data := range w.hub.projects["eve/base"].assets {
		sum := sha256.Sum256(data)
		w.hub.projects["eve/base"].digest = map[string]string{name: "sha256:" + hex.EncodeToString(sum[:])}
	}
	w.hub.moved["ann/base"] = "eve/base"
	w.app.install("base", false)
	w.wait()
	w.is("found under its new name", w.file("Base/main.lua"), "moved")
	w.is("remembers it", w.app.s.Addons["base"].Repo, "eve/base")

	// one that doesn't fit
	w.release("eve/base", "6", "Base", "tampered")
	for name := range w.hub.projects["eve/base"].assets {
		w.hub.projects["eve/base"].digest = map[string]string{name: "sha256:" + strings.Repeat("0", 64)}
	}
	w.app.refresh()
	w.wait()
	w.is("a wrong checksum is refused", w.file("Base/main.lua"), "moved")
	if !strings.Contains(w.lastLog(), "checksum") {
		t.Error(w.lastLog())
	}

	// a release without a zip: the project's own files of that release
	w.hub.projects["cat/rival"] = &project{tag: "7", assets: map[string][]byte{"x.rar": nil, "Source.zip": nil, "win-x64.zip": nil}, source: makeZip(map[string]string{"r/Suite/Suite.toc": toc})}
	w.app.install("rival", false)
	w.wait()
	w.is("release without a zip", w.file("Suite/Suite.toc"), toc)

	// a link that isn't in the list always asks
	w.release("zed/other", "1", "Other", "z")
	repo, ok := repoFrom("github.com/zed/other/releases/tag/1")
	if !ok || w.app.idFor(repo) != "gh:zed/other" || w.app.idFor("ANN/FOO") != "foo" {
		t.Fatal("link not understood", repo)
	}
	w.app.install("gh:zed/other", false)
	w.wait()
	if w.question() == nil || w.question().Listed {
		t.Fatal("no question for an unknown addon")
	}
	w.app.answer(w.question().Key, []string{"Other"})
	w.wait()
	w.release("zed/other", "2", "Other", "zz")
	w.app.refresh()
	w.wait()
	w.is("and is kept up to date, too", w.file("Other/main.lua"), "zz")

	// GitHub wants a pause
	w.hub.busy = true
	w.app.refresh()
	w.wait()
	if !strings.Contains(w.lastLog(), "Try again in 2 minutes") {
		t.Error(w.lastLog())
	}
	w.hub.busy = false
	delete(w.hub.projects, "zed/other")
	w.app.refresh()
	w.wait()
	w.is("a page that is gone", w.app.failed["gh:zed/other"], errGone.Error())
	w.is("costs nothing", w.file("Other/main.lua"), "zz")
	w.clean()
}

func TestBadDownloads(t *testing.T) {
	w := newWorld(t)
	w.release("ann/foo", "1", "Foo", "good")
	w.app.install("foo", false)
	w.wait()
	bad := makeZip(map[string]string{"Foo/Foo.toc": toc, "Foo/main.lua": "bad", "../../Wow.exe": "MZ"})
	cut := makeZip(map[string]string{"Foo/Foo.toc": toc, "Foo/main.lua": strings.Repeat("x", 5000)})
	broken := bytes.Clone(cut)
	at := bytes.Index(broken, []byte("Foo/main.lua")) + len("Foo/main.lua") + 5
	broken[at] ^= 0xFF
	for i, data := range [][]byte{bad, cut[:len(cut)-60], broken, []byte("<html>"), nil} {
		w.hub.projects["ann/foo"] = &project{tag: fmt.Sprint("bad", i), assets: map[string][]byte{"Foo.zip": data}}
		w.app.refresh()
		w.wait()
		w.is(fmt.Sprint("bad download ", i), w.file("Foo/main.lua"), "good")
		if !strings.Contains(w.lastLog(), "wasn't updated") {
			t.Error(i, w.lastLog())
		}
	}
	w.clean()
}

func TestSwapGoesBack(t *testing.T) {
	dir := t.TempDir()
	at := func(name string) string { return filepath.Join(dir, name) }
	for _, name := range []string{"a", "b"} {
		os.WriteFile(at(name), []byte(name), 0o644)
	}
	if err := swap([]move{{at("a"), at("old/a")}, {at("b"), at("old/b")}, {at("missing"), at("a")}}); err == nil {
		t.Fatal("no error")
	}
	for _, name := range []string{"a", "b"} {
		if data, _ := os.ReadFile(at(name)); string(data) != name {
			t.Errorf("%s wasn't put back", name)
		}
	}
}

func TestLinks(t *testing.T) {
	for link, want := range map[string]string{
		"https://github.com/Siphelis/EbonAPI":                             "Siphelis/EbonAPI",
		" http://www.github.com/a/b.git ":                                 "a/b",
		"github.com/a/b/releases/latest":                                  "a/b",
		"https://github.com/biboups/Greedy-Scavenger---Custom-UI/":        "biboups/Greedy-Scavenger---Custom-UI",
		"https://raw.githubusercontent.com/a/b/main/x.zip":                "a/b",
		"https://evil.com/github.com/a/b":                                 "",
		"https://github.com.evil.com/a/b":                                 "",
		"https://github.com/a":                                            "",
		"https://github.com/../..":                                        "",
		"file:///C:/x/y":                                                  "",
		"https://discord.com/channels/1429854156444794884/15857459873290": "",
	} {
		got, ok := repoFrom(link)
		if (want != "") != ok || ok && got != want {
			t.Errorf("%s: %q %v", link, got, ok)
		}
	}
	g := newGithub()
	for address, want := range map[string]bool{"https://github.com/x": true, "https://objects.githubusercontent.com/x": true, "https://codeload.github.com/x": true,
		"http://github.com/x": false, "https://github.com.evil.com/": false, "https://evilgithub.com/": false, "https://githubusercontent.com.evil/": false, "https://127.0.0.1/": false} {
		u, _ := url.Parse(address)
		if g.trusted(u) != want {
			t.Errorf("trusted(%s) is %v", address, !want)
		}
	}
}

func TestServer(t *testing.T) {
	w := newWorld(t)
	s := &server{app: w.app, key: "secret", quit: make(chan struct{})}
	web := httptest.NewServer(s.handler())
	defer web.Close()
	s.host = strings.TrimPrefix(web.URL, "http://")
	ask := func(method, path, body string, head map[string]string) (int, string) {
		r, _ := http.NewRequest(method, web.URL+path, strings.NewReader(body))
		r.Header.Set("X-Key", "secret")
		for k, v := range head {
			if k == "Host" {
				r.Host = v
			}
			r.Header.Set(k, v)
		}
		resp, err := http.DefaultClient.Do(r)
		if err != nil {
			t.Fatal(err)
		}
		defer resp.Body.Close()
		text, _ := io.ReadAll(resp.Body)
		return resp.StatusCode, string(text)
	}
	for name, c := range map[string]struct {
		method, path string
		head         map[string]string
		want         int
	}{
		"page":                      {"GET", "/", nil, 200},
		"state":                     {"GET", "/api/state?rev=-1", nil, 200},
		"no key":                    {"GET", "/api/state", map[string]string{"X-Key": ""}, 403},
		"wrong key":                 {"POST", "/api/play", map[string]string{"X-Key": "secre"}, 403},
		"another name for this pc":  {"GET", "/", map[string]string{"Host": "evil.com:80"}, 403},
		"another website":           {"POST", "/api/check", map[string]string{"Origin": "https://evil.com"}, 403},
		"orders only by post":       {"GET", "/api/play", nil, 405},
		"unknown":                   {"POST", "/api/format", nil, 404},
		"pages can't be written to": {"POST", "/", nil, 405},
	} {
		if got, text := ask(c.method, c.path, "{}", c.head); got != c.want {
			t.Errorf("%s: %d %s", name, got, text)
		}
	}
	w.app.change(func() { w.app.s.Accepted = time.Time{} })
	if _, text := ask("POST", "/api/install", `{"id":"foo"}`, nil); !strings.Contains(text, "accept the warning") {
		t.Error("installs without the warning: " + text)
	}
	w.app.change(func() { w.app.s.Accepted = time.Now() })
	if _, text := ask("POST", "/api/set", `{"what":"play","value":"C:\\Windows\\System32\\cmd.exe"}`, nil); !strings.Contains(text, "error") {
		t.Error("any program can be set to start: " + text)
	}
	if _, text := ask("POST", "/api/open", `{"what":"page","id":"https://evil.com"}`, nil); !strings.Contains(text, "error") {
		t.Error("opens anything: " + text)
	}
	data := makeZip(map[string]string{"My Addon/My Addon.toc": toc, "My Addon/x.lua": "zip"})
	if _, text := ask("POST", "/api/zip?name=My%20Addon-2.zip", string(data), nil); strings.Contains(text, "error") {
		t.Fatal(text)
	}
	p := w.question()
	if p == nil || p.For != "zip:My Addon" || p.Listed {
		t.Fatalf("zip: %+v", p)
	}
	ask("POST", "/api/answer", `{"key":"`+p.Key+`","parts":["My Addon"]}`, nil)
	w.wait()
	w.is("from a zip", w.file("My Addon/x.lua"), "zip")
	if _, text := ask("POST", "/api/zip?name=x.zip", "not a zip", nil); !strings.Contains(text, "can't be read as a zip") {
		t.Error(text)
	}
	_, text := ask("GET", "/api/state?rev=-1", "", nil)
	var view struct {
		Newer string
		Mine  []struct{ ID, Label string }
	}
	for _, name := range []string{"found", "guesses", "programs", "mine", "list", "posts", "waiting", "log", "categories", "others", "clashes", "removed"} {
		if strings.Contains(text, `"`+name+`":null`) {
			t.Errorf("%s has to be a list, also when it's empty", name)
		}
	}
	if err := json.Unmarshal([]byte(text), &view); err != nil || view.Newer != "9.0.0" || len(view.Mine) != 1 || view.Mine[0].Label != "1.2" {
		t.Errorf("view: %+v %v", view, err)
	}

	// addons that somebody put there by hand
	w.put("Bag", withToc("Bag", "## Title: A Bag"))
	w.put("Deep-1", map[string]string{"Deep/Deep.toc": "## Interface: 30300"})
	os.WriteFile(filepath.Join(filepath.Dir(w.add), "outside.txt"), []byte("stays"), 0o644)
	ask("POST", "/api/fix", `{"id":"Deep-1"}`, nil)
	ask("POST", "/api/takeout", `{"id":"Bag","parts":["Bag"]}`, nil)
	ask("POST", "/api/takeout", `{"id":"..","parts":[".."]}`, nil)
	ask("POST", "/api/takeout", `{"id":"Bag","parts":[]}`, nil)
	w.wait()
	w.is("folders", w.folders(), "Deep My Addon")
	if text, _ := os.ReadFile(filepath.Join(filepath.Dir(w.add), "outside.txt")); string(text) != "stays" {
		t.Error("something outside of AddOns is gone")
	}
	_, text = ask("GET", "/api/state?rev=-1", "", nil)
	var after struct {
		Compared bool
		Read     int
		Others   []struct{ Title string }
		Removed  []struct{ Key, Name string }
	}
	if err := json.Unmarshal([]byte(text), &after); err != nil || !after.Compared || after.Read != 2 || len(after.Others) != 1 || after.Others[0].Title != "Deep" || len(after.Removed) != 1 || after.Removed[0].Name != "A Bag" {
		t.Fatalf("view: %+v %v", after, err)
	}
	ask("POST", "/api/putback", `{"key":"`+after.Removed[0].Key+`"}`, nil)
	ask("POST", "/api/putback", `{"key":"nothing"}`, nil)
	w.wait()
	w.is("folders", w.folders(), "Bag Deep My Addon")
	w.clean()
}

func TestGameFolder(t *testing.T) {
	root := t.TempDir()
	game := filepath.Join(root, "Games", "Ebonhold", "Ebonhold")
	os.MkdirAll(filepath.Join(game, "interface", "Addons", "ProjectEbonhold"), 0o755)
	os.WriteFile(filepath.Join(game, "WoW.exe"), nil, 0o644)
	os.WriteFile(filepath.Join(game, "unins000.exe"), nil, 0o644)
	os.WriteFile(filepath.Join(root, "Games", "Ebonhold", "ebonhold.exe"), nil, 0o644)
	os.WriteFile(filepath.Join(root, "Games", "Ebonhold", "ebonhold_1.3.5_x64-setup.exe"), nil, 0o644)
	os.WriteFile(filepath.Join(root, "Games", "Ebonhold", "something else.exe"), nil, 0o644)
	other := filepath.Join(root, "World of Warcraft")
	os.MkdirAll(filepath.Join(other, "Interface"), 0o755)
	os.MkdirAll(filepath.Join(other, "Data"), 0o755)
	for _, from := range []string{game, filepath.Dir(game), filepath.Join(game, "interface", "Addons"), filepath.Join(game, "WoW.exe"), `"` + game + `"`} {
		if got, ok := resolveGame(from); !ok || got != game {
			t.Errorf("%s: %s %v", from, got, ok)
		}
	}
	for _, from := range []string{"", "relative", root, filepath.Join(root, "nowhere")} {
		if got, ok := resolveGame(from); ok {
			t.Errorf("%q was taken for the game: %s", from, got)
		}
	}
	if got := searchGame([]string{root, filepath.Join(root, "Games")}); len(got) != 2 || got[0] != game || got[1] != other {
		t.Errorf("search: %v", got)
	}
	if got := addonsDir(game); got != filepath.Join(game, "interface", "Addons") {
		t.Error(got)
	}
	var names []string
	for _, file := range playable(game) {
		names = append(names, filepath.Base(file))
	}
	if strings.Join(names, ", ") != "ebonhold.exe, WoW.exe" {
		t.Error(names)
	}
	for name, want := range map[string]bool{"ebonhold.exe": true, "Project Ebonhold.exe": true, "Ebonhold Launcher.exe": true, "ebonhold_1.3.5_x64-setup.exe": false, "Wow.exe": false} {
		if official.MatchString(name) != want {
			t.Errorf("%s: %v", name, !want)
		}
	}
	place := filepath.Join(root, "Local", "Ebonhold")
	os.MkdirAll(place, 0o755)
	os.WriteFile(filepath.Join(place, "Ebonhold.exe"), nil, 0o644)
	if got := officialIn([]string{place, filepath.Join(root, "nowhere"), place}); len(got) != 1 {
		t.Errorf("Ebonhold's launcher: %v", got)
	}
}

func TestList(t *testing.T) {
	c, err := parseCatalog(builtInList)
	if err != nil {
		t.Fatal(err)
	}
	var raw struct{ Addons, Posts []json.RawMessage }
	json.Unmarshal(builtInList, &raw)
	if len(c.Addons) != len(raw.Addons) || len(c.Posts) != len(raw.Posts) || len(c.Addons) < 30 {
		t.Errorf("%d of %d addons and %d of %d posts are well formed", len(c.Addons), len(raw.Addons), len(c.Posts), len(raw.Posts))
	}
	if bull := c.find("bull-necessities"); bull == nil || len(bull.Modules) != 3 {
		t.Errorf("the suite has lost its modules: %+v", bull)
	}
	for _, e := range c.Addons {
		if e.About == "" || !contains(c.Categories, e.Cat) { // some addons have no post on Discord
			t.Errorf("%s is incomplete: %+v", e.ID, e)
		}
		for _, need := range e.Needs {
			if c.find(need) == nil {
				t.Errorf("%s needs %s, which isn't in the list", e.ID, need)
			}
		}
		for _, id := range e.Modules {
			if one := c.find(id); one.Repo != e.Repo || one.Asset == "" || e.Asset == "" { // they have to come from the same release
				t.Errorf("%s is no module of %s: %+v", id, e.ID, one)
			}
		}
	}
	if !isNewer("1.10.0", "1.9.2") || isNewer("1.0.0", "1.0") || isNewer("0.9", "1.0.0") {
		t.Error("versions are compared wrong")
	}
	if !laterThan("1.5", "1.4") || laterThan("1.4", "1.4.0") || laterThan("", "1") || laterThan("beta", "1") || !laterThan("v2.0-rc1", "1.99") {
		t.Error("versions of addons are compared wrong")
	}
}

// Only its own leftovers get cleaned up, nothing else that lies next to the AddOns folder.
func TestStage(t *testing.T) {
	w := newWorld(t)
	beside := filepath.Dir(w.add)
	for _, name := range []string{"ebonforge-1234567890", "ebonforge-1.1.0", "EbonForge-1.2.0", "ebonforge-", "ebonforge-mine", "my ebonforge-12"} {
		os.MkdirAll(filepath.Join(beside, name), 0o755)
		os.WriteFile(filepath.Join(beside, name, "x.txt"), nil, 0o644)
	}
	os.WriteFile(filepath.Join(beside, "ebonforge-77"), nil, 0o644) // a file, not a folder
	made, err := w.app.stage(w.add)
	if err != nil || !stageName.MatchString(filepath.Base(made)) {
		t.Fatal(made, err)
	}
	os.Remove(made)
	entries, _ := os.ReadDir(beside)
	var left []string
	for _, e := range entries {
		left = append(left, e.Name())
	}
	w.is("left", strings.Join(left, " | "), "AddOns | EbonForge-1.2.0 | ebonforge- | ebonforge-1.1.0 | ebonforge-77 | ebonforge-mine | my ebonforge-12")
}

// When several downloads need an answer, each of them gets its turn.
func TestQuestionsInLine(t *testing.T) {
	w := newWorld(t)
	for _, name := range []string{"Foo", "Base", "Suite"} {
		w.put(name, withToc(name, "## Version: 0.1"))
		w.release(map[string]string{"Foo": "ann/foo", "Base": "ann/base", "Suite": "bob/suite"}[name], "v1", name, "new")
	}
	for _, id := range []string{"foo", "base", "suite", "base"} {
		w.app.install(id, false)
	}
	w.wait()
	order := func() string {
		w.app.mu.Lock()
		defer w.app.mu.Unlock()
		var ids []string
		for _, p := range w.app.plans {
			ids = append(ids, p.For)
		}
		return strings.Join(ids, " ")
	}
	w.is("line", order(), "foo suite base")
	w.app.answer(w.question().Key, []string{"Foo"})
	w.wait()
	w.is("first", w.file("Foo/main.lua"), "new")
	w.is("line", order(), "suite base")
	w.app.answer(w.question().Key, nil)
	w.wait()
	w.is("declined", w.file("Suite/main.lua"), "local x = 1")
	w.app.answer(w.question().Key, []string{"Base"})
	w.wait()
	w.is("last", w.file("Base/main.lua"), "new")
	w.is("line", order(), "")

	// what gets installed without a question takes an open one back
	w.app.install("suite", false)
	w.wait()
	w.app.install("suite", true)
	w.wait()
	w.is("no question left", order(), "")
	w.is("installed", w.file("Suite/main.lua"), "new")
	w.clean()
}
