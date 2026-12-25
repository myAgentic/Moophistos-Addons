package main

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func TestCleanUp(t *testing.T) {
	own, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	place := func(folder string) (string, string) {
		root := t.TempDir()
		dir := filepath.Join(root, folder)
		os.MkdirAll(filepath.Join(dir, "licenses"), 0o755)
		for _, name := range []string{"README.txt", "LICENSE.txt", "licenses/go-license.txt"} {
			os.WriteFile(filepath.Join(dir, filepath.FromSlash(name)), []byte("EbonForge 1.2.0\n"), 0o644)
		}
		program := filepath.Join(dir, "EbonForge.exe")
		if err := copyFile(own, program); err != nil {
			t.Fatal(err)
		}
		data := filepath.Join(root, "Local", "EbonForge")
		os.MkdirAll(filepath.Join(data, "backups", "x"), 0o755)
		os.WriteFile(filepath.Join(data, "settings.json"), []byte("{}"), 0o644)
		return program, data
	}
	there := func(path string) bool { _, err := os.Lstat(path); return err == nil }

	// the folder from the zip goes as a whole
	program, data := place("EbonForge-1.2.0")
	if err := cleanUp(program, data, time.Second); err != nil {
		t.Error(err)
	}
	if there(filepath.Dir(program)) || there(data) || !there(filepath.Dir(data)) {
		t.Error("something is left, or too much is gone")
	}
	// but not when somebody has put something in there
	program, data = place("EbonForge")
	os.WriteFile(filepath.Join(filepath.Dir(program), "my notes.txt"), nil, 0o644)
	os.WriteFile(filepath.Join(filepath.Dir(program), "licenses", "mine.txt"), nil, 0o644)
	if err := cleanUp(program, data, time.Second); err != nil {
		t.Error(err)
	}
	if there(program) || !there(filepath.Join(filepath.Dir(program), "my notes.txt")) || !there(filepath.Join(filepath.Dir(program), "licenses", "mine.txt")) || there(filepath.Join(filepath.Dir(program), "LICENSE.txt")) {
		t.Error("the wrong files are gone")
	}
	// on a desktop only the program goes
	program, data = place("Desktop")
	if err := cleanUp(program, data, time.Second); err != nil {
		t.Error(err)
	}
	if there(program) || !there(filepath.Join(filepath.Dir(program), "README.txt")) {
		t.Error("it touched files on the desktop")
	}
	// and nothing at all when it isn't the same program
	program, data = place("EbonForge")
	os.WriteFile(program, []byte("another program"), 0o755)
	if err := cleanUp(program, data, time.Second); err == nil || !there(program) || !there(data) {
		t.Error("deleted something else:", err)
	}
	if err := cleanUp(own, data, time.Second); err == nil || !there(data) {
		t.Error("it would delete itself:", err)
	}
}

func TestSameContent(t *testing.T) {
	dir := t.TempDir()
	file := func(name, text string) string {
		os.WriteFile(filepath.Join(dir, name), []byte(text), 0o644)
		return filepath.Join(dir, name)
	}
	long := strings.Repeat("x", 200_000)
	a := file("a", long)
	for text, want := range map[string]bool{long: true, long + "y": false, long[1:]: false, "": false, strings.Repeat("x", 199_999) + "y": false} {
		if got := sameContent(a, file("b", text)); got != want {
			t.Errorf("%d bytes: %v", len(text), got)
		}
	}
	if sameContent(a, filepath.Join(dir, "nothing")) {
		t.Error("the same as a file that isn't there")
	}
}

// An open EbonForge finishes its work, and then a newer one takes its place.
func TestMakeRoom(t *testing.T) {
	var asked atomic.Int32
	var web *httptest.Server
	var quit atomic.Bool
	web = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("X-Key") != "k" {
			w.WriteHeader(403)
			return
		}
		switch r.URL.Path {
		case "/api/state":
			if asked.Add(1) < 4 { // whoIsOpen has asked once
				fmt.Fprint(w, `{"busy":{"text":"Installing"},"waiting":["x"]}`)
			} else {
				fmt.Fprint(w, `{"busy":null,"waiting":[]}`)
			}
		case "/api/quit":
			if asked.Load() < 4 {
				t.Error("ended while it was busy")
			}
			quit.Store(true)
			go func() { time.Sleep(50 * time.Millisecond); web.Listener.Close() }()
		}
	}))
	defer web.Close()
	web.Config.SetKeepAlivesEnabled(false)
	dir := t.TempDir()
	write := func(o map[string]string) {
		data, _ := json.Marshal(o)
		os.WriteFile(filepath.Join(dir, "open.json"), data, 0o600)
	}
	if whoIsOpen(dir) != nil {
		t.Error("nobody is open")
	}
	host := strings.TrimPrefix(web.URL, "http://")
	write(map[string]string{"host": host, "key": "wrong"})
	if whoIsOpen(dir) != nil {
		t.Error("that's somebody else")
	}
	write(map[string]string{"host": host, "key": "k"}) // the way 1.0.0 and 1.1.1 write it
	other := whoIsOpen(dir)
	if other == nil || !isNewer(appVersion, other.Version) {
		t.Fatalf("not seen as older: %+v", other)
	}
	if !other.makeRoom() || !quit.Load() {
		t.Error("it's still there")
	}
	if whoIsOpen(dir) != nil {
		t.Error("it's gone, but still found")
	}
}
