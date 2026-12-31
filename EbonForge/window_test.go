package main

import (
	"archive/zip"
	"cmp"
	"fmt"
	"math/rand"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// TestWindow serves the real window with invented downloads, to look at it in a browser. It only runs when asked:
// EBONFORGE_SHOW=600 go test -run TestWindow -v . keeps it open for ten minutes or until the window is closed.
func TestWindow(t *testing.T) {
	var seconds int
	if fmt.Sscan(os.Getenv("EBONFORGE_SHOW"), &seconds); seconds == 0 {
		t.Skip("only by hand")
	}
	os.Setenv("EBONFORGE_PRINT", "1")
	testScanner = pretendScanner{}
	hub, gh := newHub(t)
	hub.list = string(builtInList)
	hub.slow = 1500 * time.Millisecond
	place := t.TempDir()
	os.Setenv("HOME", place)
	dir, game := filepath.Join(place, "EbonForge"), filepath.Join(place, "Games", "Ebonhold")
	addons := filepath.Join(game, "Interface", "AddOns")
	os.MkdirAll(dir, 0o755)
	os.MkdirAll(addons, 0o755)
	os.MkdirAll(filepath.Join(place, "Games", "Another game"), 0o755)
	for _, name := range []string{"Wow.exe", "Repair.exe"} {
		os.WriteFile(filepath.Join(game, name), nil, 0o644)
	}
	os.WriteFile(filepath.Join(place, "Games", "ebonhold.exe"), nil, 0o644)
	w := &world{t, hub, nil, addons}
	noise := make([]byte, 400_000)
	rand.New(rand.NewSource(1)).Read(noise)
	for i, e := range storedCatalog(dir).Addons {
		w.release(e.Repo, fmt.Sprintf("v1.%d", i%7), e.Folder, string(noise[:100_000+i*5000]))
		hub.projects[e.Repo].sha = strings.Repeat(fmt.Sprintf("%02x", i+1), 20)
		hub.projects[e.Repo].source = makeZip(map[string]string{"x/" + e.Folder + ".toc": "## Version: 0." + fmt.Sprint(i), "x/a.lua": string(noise[:50_000])})
		// with EBONFORGE_PROJECTS=folder the downloads are real ones: owner~project.zip
		if real, err := os.ReadFile(filepath.Join(os.Getenv("EBONFORGE_PROJECTS"), strings.Replace(e.Repo, "/", "~", 1)+".zip")); err == nil {
			hub.projects[e.Repo] = &project{sha: hub.projects[e.Repo].sha, source: real}
		}
	}
	// with EBONFORGE_OURS=folder these zips are the files of Moophisto's newest release
	if ours, _ := filepath.Glob(filepath.Join(os.Getenv("EBONFORGE_OURS"), "*.zip")); os.Getenv("EBONFORGE_OURS") != "" {
		assets := map[string][]byte{}
		for _, file := range ours {
			assets[filepath.Base(file)], _ = os.ReadFile(file)
		}
		hub.projects["myAgentic/Moophistos-Addons"] = &project{tag: "FrostveilFinder-v2.2", assets: assets}
	}
	for _, name := range strings.Fields(cmp.Or(os.Getenv("EBONFORGE_HAS"), "EbonBags Questie-335 AffixLens Nexus")) {
		os.MkdirAll(filepath.Join(addons, name), 0o755)
		os.WriteFile(filepath.Join(addons, name, name+".toc"), []byte("## Version: 0.9\n"), 0o644)
	}
	if zips := os.Getenv("EBONFORGE_ZIPS"); zips != "" { // real addons, as if somebody had unpacked them by hand
		files, _ := filepath.Glob(filepath.Join(zips, "*.zip"))
		for _, file := range files {
			z, err := zip.OpenReader(file)
			if err != nil {
				continue
			}
			if p, err := readPack(&z.Reader, true); err == nil {
				for _, one := range p.Parts {
					if there, _ := inDir(addons, one.Name); there == "" {
						one.unpack(filepath.Join(addons, one.Name))
					}
				}
			}
			z.Close()
		}
	}
	if os.Getenv("EBONFORGE_PLAIN") == "" { // for pictures that get published: no invented players and downloads
		// what Moophisto's addons save, as if somebody had played an hour ago
		saved := filepath.Join(game, "WTF", "Account", "SOMEBODY", "SavedVariables")
		os.MkdirAll(saved, 0o755)
		os.WriteFile(filepath.Join(saved, "FrostveilFinder.lua"), []byte(herdFile("FrostveilFinderDB", time.Now().Unix()-3700, "\t\t\t[\"F\"] = 31,\n\t\t\t[\"T\"] = 5,\n\t\t\t[\"M\"] = 2,\n", map[string]string{"F": sketches[2].text, "T": sketches[1].text})), 0o644)
		os.WriteFile(filepath.Join(saved, "MooRanks.lua"), []byte(herdFile("MooRanksDB", 0, "", map[string]string{"M": sketches[1].text})), 0o644)
		hub.projects["myAgentic/Moophistos-Addons"].counts = []map[string]int{{"FrostveilFinder.zip": 212, "MooRanks.zip": 41, "MoophistosTradesmanPanel.zip": 96}, {"EbonForge.exe": 133, "FrostveilFinder-2.0.zip": 301}}
	}
	a := newApp(dir, gh)
	go a.keepComparing()
	if os.Getenv("EBONFORGE_READY") != "" {
		a.change(func() { a.s.Game, a.s.Accepted = game, time.Now(); a.save() })
	}
	a.look()
	port, err := listen()
	if err != nil {
		t.Fatal(err)
	}
	s := &server{app: a, key: randomKey(24), host: port.Addr().String(), seen: time.Now(), quit: make(chan struct{})}
	go http.Serve(port, s.handler())
	if a.ready() {
		a.refresh()
	}
	fmt.Println("window", s.address())
	fmt.Println("game", game)
	fmt.Println("hub", hub.URL)
	http.DefaultServeMux.HandleFunc("/release", func(rw http.ResponseWriter, r *http.Request) { // a new version of something
		q := r.URL.Query()
		folder, body := q.Get("folder"), q.Get("code")+"\n--"+strings.ReplaceAll(string(noise[:200_000]), "\n", "")
		w.release(q.Get("repo"), q.Get("tag"), folder, body)
		if q.Get("more") != "" { // with a new file, so it has to wait for the game's next start
			hub.mu.Lock()
			hub.projects[q.Get("repo")].assets = map[string][]byte{folder + "-new.zip": makeZip(map[string]string{
				folder + "/" + folder + ".toc": "## Interface: 30300\n## Version: " + strings.TrimPrefix(q.Get("tag"), "v") + "\nmain.lua\nnew.lua", folder + "/main.lua": body, folder + "/new.lua": "x"})}
			hub.mu.Unlock()
		}
	})
	http.DefaultServeMux.HandleFunc("/running", func(rw http.ResponseWriter, r *http.Request) {
		os.Setenv("EBONFORGE_RUNNING", r.URL.Query().Get("is"))
		a.look()
	})
	side, _ := listen()
	fmt.Println("side", side.Addr())
	go http.Serve(side, nil)
	select {
	case <-s.quit:
	case <-time.After(time.Duration(seconds) * time.Second):
	}
}
