package main

import (
	"context"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"slices"
	"strings"
	"testing"
	"time"
)

// buildForge makes a real EbonForge, for this system or for another one.
func buildForge(t *testing.T, system string) string {
	t.Helper()
	if testing.Short() {
		t.Skip("builds a program")
	}
	file := filepath.Join(t.TempDir(), "EbonForge"+map[bool]string{true: ".exe"}[system == "windows"])
	c := exec.Command("go", "build", "-trimpath", "-ldflags", "-s -w", "-o", file, ".")
	c.Env = append(os.Environ(), "GOOS="+system, "GOARCH=amd64", "CGO_ENABLED=0")
	if out, err := c.CombinedOutput(); err != nil {
		t.Fatalf("%v: %s", err, out)
	}
	return file
}

func TestForgeAt(t *testing.T) {
	for _, system := range []string{"windows", "linux"} {
		file := buildForge(t, system)
		if v, ok := forgeAt(file); !ok || v != appVersion {
			t.Errorf("%s: %q %v", system, v, ok)
		}
		if v := resourceVersion(file); system == "windows" && !strings.HasPrefix(v, appVersion) || system == "linux" && v != "" {
			t.Errorf("%s: the properties say %q", system, v)
		}
	}
	// a program that isn't EbonForge, whatever its name is
	other := filepath.Join(t.TempDir(), "EbonForge")
	program, _ := exec.LookPath("go")
	if err := copyFile(program, other); err != nil {
		t.Fatal(err)
	}
	if _, ok := forgeAt(other); ok {
		t.Error("it takes another program for EbonForge")
	}
	if _, ok := forgeAt(filepath.Join(t.TempDir(), "EbonForge")); ok {
		t.Error("it finds one that isn't there")
	}
}

// old puts copies of this test into a home folder, dressed up as older versions of EbonForge.
func old(t *testing.T) (home string, a *app, put func(where, version string) string) {
	t.Helper()
	if runtime.GOOS != "linux" {
		t.Skip("the folders are those of Linux")
	}
	own, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	was := forgeProgram
	forgeProgram += ".test"
	t.Cleanup(func() { forgeProgram = was })
	home = t.TempDir()
	t.Setenv("HOME", home)
	t.Setenv("XDG_DATA_HOME", filepath.Join(home, ".local", "share"))
	t.Setenv("XDG_CONFIG_HOME", filepath.Join(home, ".config"))
	a = newApp(filepath.Join(home, ".local", "share", "EbonForge"), newGithub())
	return home, a, func(where, version string) string {
		dir := filepath.Join(home, filepath.FromSlash(where))
		os.MkdirAll(filepath.Join(dir, "licenses"), 0o755)
		for _, name := range []string{"README.txt", "LICENSE.txt", "licenses/go-license.txt"} {
			os.WriteFile(filepath.Join(dir, filepath.FromSlash(name)), []byte("EbonForge "+version+"\nfor Project Ebonhold\n"), 0o644)
		}
		file := filepath.Join(dir, "EbonForge")
		if err := copyFile(own, file); err != nil {
			t.Fatal(err)
		}
		// the test has the version of now in it, as every EbonForge has
		data, _ := os.ReadFile(file)
		os.WriteFile(file, []byte(strings.ReplaceAll(string(data), said, strings.Repeat("x", len(said)))), 0o755)
		os.Chmod(file, 0o755)
		return file
	}
}

func there(path string) bool { _, err := os.Lstat(path); return err == nil }

func TestFindOlder(t *testing.T) {
	home, a, put := old(t)
	one := put("Downloads/EbonForge-1.4.2-Linux/EbonForge-1.4.2", "1.4.2")
	two := put("Games/Tools/EbonForge-1.3.0", "1.3.0")
	three := put("Desktop/EbonForge", "1.4.3")
	put("Downloads/EbonForge-9.0", "9.0")                  // a newer one
	put("Downloads/EbonForge-"+appVersion, appVersion)     // the same version once more
	put(".local/share/EbonForge/EbonForge-1.0.0", "1.0.0") // that's where the settings are
	os.WriteFile(filepath.Join(home, "Downloads", "EbonForge"), []byte("no program"), 0o755)
	far := put("somewhere/quite/far/away/EbonForge-1.2.0", "1.2.0")
	paths := func() (list []string) {
		for _, o := range a.findOlder() {
			list = append(list, o.Path+" "+o.Version)
		}
		return list
	}
	want := []string{three + " 1.4.3", one + " 1.4.2", two + " 1.3.0"}
	if got := paths(); !slices.Equal(got, want) {
		t.Errorf("found\n%s\ninstead of\n%s", strings.Join(got, "\n"), strings.Join(want, "\n"))
	}
	// one that lies far away was open when this one started, or has written down where it is
	a.seen = []string{far}
	if got := paths(); !slices.Contains(got, far+" 1.2.0") {
		t.Error("it forgets the one that was open:", got)
	}
	a.seen, a.s.Copies = nil, []string{far}
	if got := paths(); !slices.Contains(got, far+" 1.2.0") {
		t.Error("it forgets the one that has written down where it is:", got)
	}
}

func TestRemember(t *testing.T) {
	_, a, _ := old(t)
	own, _ := os.Executable()
	a.s.Copies = []string{"/one", own, "/two"}
	a.remember()
	a.remember()
	if !slices.Equal(a.s.Copies, []string{own, "/one", "/two"}) {
		t.Error(a.s.Copies)
	}
}

func TestRemoveOlder(t *testing.T) {
	home, a, put := old(t)
	own, _ := os.Executable()
	one := put("Downloads/EbonForge-1.4.2-Linux/EbonForge-1.4.2", "1.4.2")
	two := put("Desktop/EbonForge", "1.4.3")
	os.WriteFile(filepath.Join(filepath.Dir(two), "my notes.txt"), nil, 0o644)
	settings := filepath.Join(a.dir, "settings.json")
	a.note("ok", "the settings are there")
	// the app menu leads to an old one, and so does a link
	os.MkdirAll(filepath.Join(home, ".local", "bin"), 0o755)
	link := filepath.Join(home, ".local", "bin", "ebonforge")
	os.Symlink(one, link)
	entry, _ := menuFiles()
	os.MkdirAll(filepath.Dir(entry), 0o755)
	os.WriteFile(entry, []byte("[Desktop Entry]\nName=EbonForge\nExec="+quoteExec(one)+"\n"), 0o644)
	a.lookForOlder()
	if len(a.older) != 2 || !a.olderOnes()[0].Asks {
		t.Fatal(a.older)
	}
	// it never touches something that it hasn't found itself
	stranger := filepath.Join(home, "stranger")
	os.WriteFile(stranger, []byte("x"), 0o644)
	if err := a.removeOlder(context.Background(), []string{stranger}); err == nil || !there(stranger) {
		t.Error("it deletes what the window asks for:", err)
	}
	// "Keep it" is remembered, and the settings still offer it
	a.keepOlder([]string{two, stranger})
	if list := a.olderOnes(); list[0].Path != two || list[0].Asks || !list[1].Asks || len(a.s.Keep) != 1 {
		t.Error(list, a.s.Keep)
	}
	if err := a.removeOlder(context.Background(), []string{one}); err != nil {
		t.Fatal(err)
	}
	if there(filepath.Join(home, "Downloads", "EbonForge-1.4.2-Linux")) || !there(two) || !there(settings) || !there(filepath.Join(home, "Downloads")) {
		t.Error("something is left, or too much is gone")
	}
	if to, _ := os.Readlink(link); to != own {
		t.Error("the link leads to", to)
	}
	if text, _ := os.ReadFile(entry); !strings.Contains(string(text), quoteExec(own)) || strings.Contains(string(text), "1.4.2") {
		t.Errorf("the app menu says %s", text)
	}
	if last := a.s.Log[len(a.s.Log)-1]; last.Kind != "ok" || !strings.Contains(last.Text, "EbonForge 1.4.2 is gone from") || !strings.Contains(last.Text, "2 shortcuts") {
		t.Error(last)
	}
	// somebody's own file stays, and so does the folder around it
	if err := a.removeOlder(context.Background(), []string{two}); err != nil {
		t.Fatal(err)
	}
	if there(two) || !there(filepath.Join(filepath.Dir(two), "my notes.txt")) || there(filepath.Join(filepath.Dir(two), "README.txt")) {
		t.Error("the wrong files are gone")
	}
	if len(a.older) != 0 || len(a.s.Keep) != 0 {
		t.Error("it still knows them:", a.older, a.s.Keep)
	}
	// one that has become another file since then stays
	three := put("Games/EbonForge-1.3.0", "1.3.0")
	a.lookForOlder()
	os.WriteFile(three, []byte("somebody else's"), 0o755)
	if err := a.removeOlder(context.Background(), []string{three}); err == nil || !there(three) {
		t.Error("it deletes another file:", err)
	}
}

func TestRemoveOpenOne(t *testing.T) {
	_, a, put := old(t)
	file := put("Downloads/EbonForge-1.4.2", "1.4.2")
	c := exec.Command(file, "-test.run", "^TestStaysOpen$")
	c.Env = append(os.Environ(), "EBONFORGE_STAY=1")
	if err := c.Start(); err != nil {
		t.Fatal(err)
	}
	ended := make(chan bool)
	go func() { c.Wait(); close(ended) }()
	defer c.Process.Kill()
	others := func() []openForge { // this test has the name, too
		return slices.DeleteFunc(openForges(), func(o openForge) bool { return o.pid == os.Getpid() })
	}
	for range 50 {
		if len(others()) > 0 {
			break
		}
		time.Sleep(100 * time.Millisecond)
	}
	if open := others(); len(open) != 1 || open[0].path != file || open[0].pid != c.Process.Pid {
		t.Fatal(open)
	}
	a.lookForOlder()
	if err := a.removeOlder(context.Background(), []string{file}); err != nil {
		t.Fatal(err)
	}
	select {
	case <-ended:
	case <-time.After(5 * time.Second):
		t.Error("the old one is still open")
	}
	if there(file) {
		t.Error("the old one is still there")
	}
}

// TestStaysOpen is an old EbonForge that somebody has left open.
func TestStaysOpen(t *testing.T) {
	if os.Getenv("EBONFORGE_STAY") != "" {
		time.Sleep(time.Minute)
	}
}

// this one in the same folder as the old one: what came along in the zip is its own now
func TestSameFolder(t *testing.T) {
	_, _, put := old(t)
	file := put("Downloads/EbonForge", "1.4.2")
	dir := filepath.Dir(file)
	own := filepath.Join(dir, "EbonForge-new")
	os.WriteFile(own, nil, 0o755)
	if err := deleteForge(file, own, time.Second); err != nil || there(file) || !there(filepath.Join(dir, "README.txt")) || !there(own) {
		t.Error("the new one's own files are gone:", err)
	}
}
