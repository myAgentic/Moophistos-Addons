package main

import (
	"context"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func (w *world) pack(repo, tag string, files map[string]string) {
	w.hub.mu.Lock()
	defer w.hub.mu.Unlock()
	w.hub.projects[repo] = &project{tag: tag, assets: map[string][]byte{"Foo-" + strings.TrimPrefix(tag, "v") + ".zip": makeZip(files)}}
}

func (w *world) open(on bool) {
	if on {
		os.Setenv("EBONFORGE_RUNNING", "1")
	} else {
		os.Setenv("EBONFORGE_RUNNING", "")
	}
	w.app.look()
}

func (w *world) mine(id string) (next, waits string, reload bool) {
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	return "", w.app.waitsFor(id), w.app.during.reload[id]
}

// While somebody plays: what a /reload is enough for goes in, everything else waits.
func TestUpdateWhilePlaying(t *testing.T) {
	t.Setenv("EBONFORGE_PRINT", "1")
	t.Setenv("EBONFORGE_RUNNING", "")
	w := newWorld(t)
	head := "## Interface: 30300\n## SavedVariables: FooDB\n"
	w.pack("ann/foo", "v1.0", map[string]string{"Foo/Foo.toc": head + "## Version: 1.0\nmain.lua\nmore\\two.lua", "Foo/main.lua": "one", "Foo/more/two.lua": "two", "Foo/art.tga": "a"})
	w.app.install("foo", false)
	w.wait()
	w.is("installed", w.file("Foo/main.lua"), "one")
	w.is("without a word about the game", w.lastLog(), "Installed Foo 1.0.")

	w.open(true)
	w.pack("ann/foo", "v1.1", map[string]string{"Foo/Foo.toc": head + "## Version: 1.1\n## Title: New\r\nMain.lua\r\nmore/two.lua\r\n", "Foo/main.lua": "one more", "Foo/more/two.lua": "two", "Foo/art.tga": "b", "Foo/README.txt": "new for people"})
	w.app.refresh()
	w.wait()
	w.is("goes in while the game is open", w.file("Foo/main.lua"), "one more")
	w.is("says what to do", w.lastLog(), "Updated Foo from 1.0 to 1.1. Type /reload in the game to use it.")
	if _, _, reload := w.mine("foo"); !reload {
		t.Error("the window doesn't know that it takes a /reload")
	}

	for name, c := range map[string]struct {
		files map[string]string
		why   string
	}{
		"a new file":          {map[string]string{"Foo/Foo.toc": head + "main.lua\nmore/two.lua", "Foo/main.lua": "x", "Foo/more/two.lua": "x", "Foo/new.lua": "x"}, "it brings new files"},
		"a new picture":       {map[string]string{"Foo/Foo.toc": head + "main.lua\nmore/two.lua", "Foo/main.lua": "x", "Foo/more/two.lua": "x", "Foo/art/new.tga": "x"}, "it brings new files"},
		"a code for the list": {map[string]string{"Foo/Foo.toc": head + "## X-List: 0a1b2c3d\nmain.lua\nmore/two.lua", "Foo/main.lua": "x", "Foo/more/two.lua": "x"}, "its list of files has changed"},
		"another order":       {map[string]string{"Foo/Foo.toc": head + "more/two.lua\nmain.lua", "Foo/main.lua": "x", "Foo/more/two.lua": "x"}, "its list of files has changed"},
		"another setting":     {map[string]string{"Foo/Foo.toc": strings.Replace(head, "FooDB", "FooDB, FooMore", 1) + "main.lua\nmore/two.lua", "Foo/main.lua": "x", "Foo/more/two.lua": "x"}, "its list of files has changed"},
		"a second folder":     {map[string]string{"Foo/Foo.toc": head + "main.lua\nmore/two.lua", "Foo/main.lua": "x", "Foo/more/two.lua": "x", "Foo_Options/Foo_Options.toc": toc, "Foo_Options/main.lua": "x"}, "it brings a new folder"},
		"only another title":  {map[string]string{"Foo/Foo.toc": "## Title: Other\n## Notes: x\n" + head + "\n# a comment\nmain.lua\nmore/two.lua", "Foo/main.lua": "x"}, ""},
	} {
		p, err := read(t, c.files, false)
		if err != nil {
			t.Fatal(name, err)
		}
		if got := w.app.whyWait(&plan{For: "foo", pack: p}, w.app.s.Addons["foo"], nil); got != c.why {
			t.Errorf("%s: %q, want %q", name, got, c.why)
		}
	}

	w.pack("ann/foo", "v1.2", map[string]string{"Foo/Foo.toc": head + "## Version: 1.2\nmain.lua\nmore\\two.lua\nthree.lua", "Foo/main.lua": "waits", "Foo/more/two.lua": "two", "Foo/three.lua": "three"})
	w.app.refresh()
	w.wait()
	w.is("a new file waits", w.file("Foo/main.lua"), "one more")
	w.is("and says so", w.lastLog(), "Foo 1.2 waits until you close the game, because it brings new files.")
	_, why, _ := w.mine("foo")
	w.is("the window knows why", why, "it brings new files")
	lines := len(w.app.s.Log)
	w.app.refresh()
	w.wait()
	if len(w.app.s.Log) != lines {
		t.Errorf("it says it again an hour later: %v", w.lastLog())
	}
	held, _ := filepath.Glob(filepath.Join(w.app.dir, "download-*"))
	if len(held) != 1 {
		t.Errorf("the download that waits: %v", held)
	}

	w.pack("ann/foo", "v1.3", map[string]string{"Foo/Foo.toc": head + "## Version: 1.3\nmain.lua\nmore\\two.lua\nthree.lua", "Foo/main.lua": "newest", "Foo/more/two.lua": "two", "Foo/three.lua": "three"})
	w.app.refresh()
	w.wait()
	w.is("an even newer one takes its place", w.lastLog(), "Foo 1.3 waits until you close the game, because it brings new files.")
	if held, _ = filepath.Glob(filepath.Join(w.app.dir, "download-*")); len(held) != 1 {
		t.Errorf("only the newest one is kept: %v", held)
	}

	w.open(false)
	ids := w.app.gameClosed()
	w.is("what goes in when the game is closed", strings.Join(ids, " "), "foo")
	w.hub.mu.Lock()
	w.hub.projects = map[string]*project{} // it doesn't have to be downloaded again
	w.hub.mu.Unlock()
	w.app.queue("", "Updating", func(ctx context.Context) error { return w.app.update(ctx, ids) })
	w.wait()
	w.is("in it goes", w.file("Foo/main.lua")+w.file("Foo/three.lua"), "newestthree")
	w.is("log", w.lastLog(), "Updated Foo from 1.1 to 1.3.")
	if _, why, reload := w.mine("foo"); why != "" || reload {
		t.Errorf("nothing waits any more: %q %v", why, reload)
	}
	w.clean()
}

// Updates that aren't automatic only go in after the game when somebody has asked for them.
func TestWantedWhilePlaying(t *testing.T) {
	t.Setenv("EBONFORGE_PRINT", "1")
	t.Setenv("EBONFORGE_RUNNING", "")
	w := newWorld(t)
	w.release("ann/foo", "v1.0", "Foo", "one")
	w.release("ann/base", "v1.0", "Base", "one")
	w.app.install("foo", false)
	w.app.install("base", false)
	w.wait()
	w.app.change(func() { w.app.s.Addons["foo"].Auto, w.app.s.Addons["base"].Auto = false, false })
	w.open(true)
	for _, name := range []string{"foo", "base"} {
		folder := strings.ToUpper(name[:1]) + name[1:]
		w.release("ann/"+name, "v1.1", folder, "two")
		w.hub.projects["ann/"+name].assets = map[string][]byte{folder + "-1.1.zip": makeZip(map[string]string{folder + "/" + folder + ".toc": "## Interface: 30300\n## Version: 1.1\nmain.lua\nnew.lua", folder + "/main.lua": "two", folder + "/new.lua": "x"})}
	}
	w.app.refresh()
	w.wait()
	w.is("nobody has asked", w.file("Foo/main.lua")+w.file("Base/main.lua"), "oneone")
	w.app.want([]string{"foo"})
	w.app.queue("foo", "Updating", func(ctx context.Context) error { return w.app.update(ctx, []string{"foo"}) })
	w.wait()
	w.is("it waits", w.lastLog(), "Foo 1.1 waits until you close the game, because it brings new files.")
	w.open(false)
	w.is("only what was asked for", strings.Join(w.app.gameClosed(), " "), "foo")
	w.app.dropLater()
	w.clean()

	// something new while the game is open: the game doesn't know it before its next start, so there's no talk of a /reload
	w.open(true)
	w.release("bob/suite", "v1.0", "Suite", "one")
	w.app.install("suite", false)
	w.wait()
	w.is("new", w.lastLog(), "Installed Suite 1.0. The game has it at its next start.")
	w.release("bob/suite", "v1.1", "Suite", "two")
	w.app.refresh()
	w.wait()
	w.is("and its update", w.file("Suite/main.lua")+" "+w.lastLog(), "two Updated Suite from 1.0 to 1.1. The game has it at its next start.")
	w.open(false)
	w.app.gameClosed()

	// removed while its update waits
	w.open(true)
	w.app.want([]string{"foo"})
	w.app.queue("foo", "Updating", func(ctx context.Context) error { return w.app.update(ctx, []string{"foo"}) })
	w.wait()
	w.app.queue("foo", "Remove", func(context.Context) error { return w.app.remove("foo", nil) })
	w.wait()
	w.open(false)
	if ids := w.app.gameClosed(); contains(ids, "foo") {
		t.Errorf("it's gone, so it doesn't come back: %v", ids)
	}
	w.app.queue("foo", "Updating", func(ctx context.Context) error { return w.app.update(ctx, w.app.outdated(true)) })
	w.wait()
	w.is("stays away", w.file("Foo/main.lua"), "missing")
	w.app.dropLater()
	w.clean()
}
