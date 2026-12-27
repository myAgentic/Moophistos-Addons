package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

const herdList = `{"format":1,"updated":"2099-01-01","launcher":{"version":"0.0.1"},"forum":"1429854156444794884","categories":["One"],"addons":[
 {"id":"bull","name":"Bull","by":"Moo","about":"","cat":"One","repo":"moo/all","folder":"Bull","asset":"Bull.zip","modules":["ranks","finder","nobody","bull"]},
 {"id":"finder","name":"Finder","by":"Moo","about":"","cat":"One","repo":"moo/all","folder":"Finder","asset":"Finder.zip"},
 {"id":"ranks","name":"Ranks","by":"Moo","about":"","cat":"One","repo":"moo/all","folder":"Ranks","asset":"Ranks.zip"},
 {"id":"foo","name":"Foo","by":"Ann","about":"","cat":"One","repo":"ann/foo","folder":"Foo"}],"posts":[]}`

// herdRelease puts a suite with two modules into one release, and each of the modules on its own.
func herdRelease(w *world, tag string) {
	version := strings.TrimPrefix(tag, "v")
	files := func(names ...string) map[string]string {
		all := map[string]string{}
		for _, name := range names {
			all[name+"/"+name+".toc"] = "## Interface: 30300\n## Title: " + name + "\n## Version: " + version + "\nmain.lua"
			all[name+"/main.lua"] = "-- " + name + " " + version
		}
		return all
	}
	w.hub.mu.Lock()
	defer w.hub.mu.Unlock()
	w.hub.projects["moo/all"] = &project{tag: tag, assets: map[string][]byte{"Bull.zip": makeZip(files("Bull", "Finder", "Ranks")), "Finder.zip": makeZip(files("Finder")), "Ranks.zip": makeZip(files("Ranks"))}}
}

func herdWorld(t *testing.T) *world {
	w := newWorld(t)
	w.hub.list = herdList
	list, err := parseCatalog([]byte(herdList))
	if err != nil {
		t.Fatal(err)
	}
	w.app.change(func() { w.app.cat = list })
	herdRelease(w, "v1.0")
	return w
}

// state is what the window says about each addon of the list, and what is looked after.
func (w *world) state() string {
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	var out []string
	for _, id := range []string{"bull", "finder", "ranks"} {
		in := w.app.s.Addons[id]
		if in == nil {
			continue
		}
		var folders []string
		for _, folder := range []string{"Bull", "Finder", "Ranks"} {
			if in.Folders[folder] != nil {
				folders = append(folders, folder)
			}
		}
		out = append(out, id+" "+in.Label+" "+strings.Join(folders, "+"))
	}
	return strings.Join(out, ", ")
}

func (w *world) lines() string {
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	var out []string
	for _, l := range w.app.s.Log {
		out = append(out, l.Text)
	}
	return strings.Join(out, "\n")
}

func TestSuite(t *testing.T) {
	w := herdWorld(t)
	w.is("modules that don't exist are left out", fmt.Sprint(w.app.cat.find("bull").Modules), "[ranks finder]")

	// two standalones, one of them put there by hand
	w.app.install("finder", false)
	w.wait()
	os.MkdirAll(filepath.Join(w.add, "Ranks"), 0o755)
	os.WriteFile(filepath.Join(w.add, "Ranks", "Ranks.toc"), []byte("## Version: 0.9\nold.lua"), 0o644)
	os.WriteFile(filepath.Join(w.add, "Finder", "mine.txt"), []byte("my own notes"), 0o644)
	w.app.look()
	w.is("a standalone", w.state(), "finder 1.0 Finder")
	w.is("the other one is known", fmt.Sprint(len(w.app.found), " ", w.app.found[0].Folder), "1 Ranks")

	// the suite takes their place without a question
	herdRelease(w, "v1.1")
	w.app.install("bull", false)
	w.wait()
	if w.question() != nil {
		t.Fatal("it asked about its own modules")
	}
	w.is("only the suite is left", w.state(), "bull 1.1 Bull+Finder+Ranks")
	w.is("with the new files", w.file("Finder/main.lua")+w.file("Ranks/main.lua"), "-- Finder 1.1-- Ranks 1.1")
	w.is("and what somebody has put into a folder", w.file("Finder/mine.txt"), "my own notes")
	if all := w.lines(); !strings.Contains(all, "Ranks and Finder are modules of Bull now, so the standalones are gone. Your settings stay.") {
		t.Errorf("nothing says where they went:\n%s", all)
	}
	w.is("each has a copy of its own", fmt.Sprint(len(w.app.backups("finder")), len(w.app.backups("ranks")), len(w.app.backups("bull"))), "1 1 0")
	w.is("nothing else to look after", fmt.Sprint(len(w.app.found)), "0")

	// updates come with the suite
	herdRelease(w, "v1.2")
	w.app.refresh()
	w.wait()
	w.is("updated as one", w.state()+" "+w.file("Ranks/main.lua"), "bull 1.2 Bull+Finder+Ranks -- Ranks 1.2")

	// one module is taken out, and comes back into the suite when somebody installs it
	if err := w.app.remove("bull", []string{"Ranks"}); err != nil {
		t.Fatal(err)
	}
	w.app.look()
	w.is("without one", w.state()+" "+w.file("Ranks/main.lua"), "bull 1.2 Bull+Finder missing")
	w.app.install("ranks", false)
	w.wait()
	w.is("back in the suite", w.state()+" "+w.file("Ranks/main.lua"), "bull 1.2 Bull+Finder+Ranks -- Ranks 1.2")

	// the suite goes, and then a standalone works again
	if err := w.app.remove("bull", nil); err != nil {
		t.Fatal(err)
	}
	w.app.look()
	w.is("all gone", w.state()+w.file("Finder/main.lua"), "missing")
	w.app.install("ranks", false)
	w.wait()
	w.is("a standalone again", w.state(), "ranks 1.2 Ranks")

	// the suite goes, but one of its modules stays: that's a standalone from then on, and it goes back into the suite with it
	w.app.install("bull", false)
	w.wait()
	if err := w.app.remove("bull", []string{"Bull", "Finder"}); err != nil {
		t.Fatal(err)
	}
	w.app.look()
	w.is("one stays", w.state()+" "+w.file("Bull/main.lua")+" "+w.file("Ranks/main.lua"), "ranks 1.2 Ranks missing -- Ranks 1.2")
	herdRelease(w, "v1.3")
	w.app.refresh()
	w.wait()
	w.is("and gets its own updates", w.state()+" "+w.file("Ranks/main.lua"), "ranks 1.3 Ranks -- Ranks 1.3")
	if err := w.app.putBack(w.app.s.Removed[0].Key); err != nil {
		t.Fatal(err)
	}
	w.app.look()
	w.is("all together again", w.state(), "bull 1.2 Bull+Finder+Ranks")
}

// somebody who has both: from an older EbonForge, or because a removed standalone was put back
func TestSuiteGathers(t *testing.T) {
	w := herdWorld(t)
	w.app.install("bull", true)
	w.wait()
	w.app.change(func() {
		bull := w.app.s.Addons["bull"]
		w.app.s.Addons["ranks"] = &installed{Name: "Ranks", Repo: "moo/all", Label: "0.9", Folders: map[string]map[string]uint32{"Ranks": bull.Folders["Ranks"]}, Auto: true}
		delete(bull.Folders, "Ranks")
		bull.Skip = []string{"Ranks"}
	})
	w.is("both of them", w.state(), "bull 1.0 Bull+Finder, ranks 0.9 Ranks")
	w.app.look()
	w.is("handed over", w.state()+fmt.Sprint(w.app.s.Addons["bull"].Skip), "bull 1.0 Bull+Finder+Ranks[]")
	if all := w.lines(); !strings.Contains(all, "Ranks is a module of Bull now, so the standalone is gone.") {
		t.Errorf("nothing says where it went:\n%s", all)
	}
	before := len(w.app.s.Log)
	w.app.look()
	w.is("it says so once", fmt.Sprint(len(w.app.s.Log)-before), "0")
}

// all of it unpacked by hand: one row for the suite, and one question
func TestSuiteByHand(t *testing.T) {
	w := herdWorld(t)
	for _, name := range []string{"Bull", "Finder", "Ranks"} {
		os.MkdirAll(filepath.Join(w.add, name), 0o755)
		os.WriteFile(filepath.Join(w.add, name, name+".toc"), []byte("## Version: 0.9\n"), 0o644)
	}
	w.app.look()
	w.is("only the suite is offered", fmt.Sprint(len(w.app.found), " ", w.app.found[0].Folder), "1 Bull")
	w.is("the others belong to it", fmt.Sprint(w.app.beside), "[finder ranks]")
	w.app.install("bull", false)
	w.wait()
	q := w.question()
	if q == nil {
		t.Fatal("it didn't ask before it replaced what somebody had put there")
	}
	for _, one := range q.Parts {
		if one.Module != (one.Name != "Bull") || one.Replaces != "yours" {
			t.Errorf("%s: module %v, replaces %q", one.Name, one.Module, one.Replaces)
		}
	}
	w.app.answer(q.Key, []string{"Bull", "Finder", "Ranks"})
	w.wait()
	w.is("taken over", w.state(), "bull 1.0 Bull+Finder+Ranks")

	// a module that's newer than the one in the suite isn't replaced without a word
	w = herdWorld(t)
	os.MkdirAll(filepath.Join(w.add, "Ranks"), 0o755)
	os.WriteFile(filepath.Join(w.add, "Ranks", "Ranks.toc"), []byte("## Version: 2.0\n"), 0o644)
	w.app.look()
	w.app.install("bull", false)
	w.wait()
	if q := w.question(); q == nil {
		t.Fatal("a newer module would have been replaced by an older one")
	}
}
