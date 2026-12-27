package main

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// what Herd.lua has made out of 1, 12, 340 and 4,000 pretend players, and its own guess
var sketches = []struct {
	guess int
	text  string
}{
	{1, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"},
	{12, "AAAAAAAAAAAAAAAAAAAAAAhAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAAAAAAAAAAAADAAABhAAAAAAAQAAAIAAAAAAAGAAAAAAAAAAAAQAAAAAAAAAAADAAAAAAAAAAAAQAAAAAAAAAAAEAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAA"},
	{429, "GIZhBCEIQDEQa0DGAIQiAAAyCKIhABCEATAKMzCHAEIQhCIizDEMQAiCEABjIZqBkCEIRiAIZimEQQQiCIACjIMiiACEITCAIyjDEMIQiCIAzlTQZyhCEIRhGIZhEAIIQhCIBTDGAZCBCEAUAQAhhDAEIQiCMBBFIAQAiCEIRkEMQhBAEIQiAVRBDGAIQiCEIBGEQQhiAEIQhAMiRAKEIA"},
	{4125, "TQrCFGVqCoOZ8TpIMhjkKQzTHMRBCJIViTnMaBDnKVhzkKuzDFIeBDmKVajHQZzzlGMiTmIdqDlIZilmMVqUmOWJ0mMQQ0lbVi0lORLTkQWJTpOZ7BnEMaTEKRBjMIQ62HKVqkFIly1lEQRTFKQzDHIZqCGXQq1GQZh2DGVqBmIhiDlMdakFOVrCmTQiijIVzTlQVjTHOZa0nKV8DKGQyy"},
}

func TestSketch(t *testing.T) {
	for _, one := range sketches {
		if list := unpackSketch(one.text); list == nil || guessPlayers(list) != one.guess {
			t.Errorf("the addon guesses %d, EbonForge something else", one.guess)
		}
	}
	for _, bad := range []string{"", "abc", strings.Repeat("s", 214), sketches[0].text + "A"} {
		if unpackSketch(bad) != nil {
			t.Errorf("%.20q was taken for a sketch", bad)
		}
	}
	both := mergeSketch(unpackSketch(sketches[1].text), unpackSketch(sketches[3].text))
	if n := guessPlayers(both); n < sketches[3].guess {
		t.Errorf("together there are fewer: %d", n)
	}
}

// herdFile looks like what the game writes when somebody logs out.
func herdFile(name string, at int64, live string, sketch map[string]string) string {
	return herdFileAs("sketch2", name, at, live, sketch)
}

func herdFileAs(saved, name string, at int64, live string, sketch map[string]string) string {
	text := "\n" + name + " = {\n\t[\"note\"] = \"a } and a \\\" { in a text\",\n\t[\"live\"] = true,\n\t[\"herd\"] = {\n\t\t[\"id\"] = \"0x07.1.2\",\n"
	if at > 0 {
		text += fmt.Sprintf("\t\t[\"live\"] = {\n\t\t\t[\"at\"] = %d,\n%s\t\t},\n", at, live)
	}
	text += "\t\t[\"" + saved + "\"] = {\n"
	for letter, numbers := range sketch {
		text += fmt.Sprintf("\t\t\t[\"%s\"] = \"%s\",\n", letter, numbers)
	}
	return text + "\t\t},\n\t},\n\t[\"other\"] = {\n\t\t[\"sketch\"] = 5,\n\t},\n}\n"
}

func TestHerds(t *testing.T) {
	game := t.TempDir()
	if len(readHerds(game)) != 0 {
		t.Error("numbers out of nowhere")
	}
	put := func(account, file, text string) {
		dir := filepath.Join(game, "WTF", "Account", account, "SavedVariables")
		os.MkdirAll(dir, 0o755)
		os.WriteFile(filepath.Join(dir, file), []byte(text), 0o644)
	}
	now := time.Now().Unix()
	put("ONE", "FrostveilFinder.lua", herdFile("FrostveilFinderDB", now-7200, "\t\t\t[\"B\"] = 2,\n\t\t\t[\"F\"] = 31,\n\t\t\t[\"T\"] = 9,\n", map[string]string{"F": sketches[2].text, "T": sketches[1].text}))
	put("TWO", "MoophistosTradesmanPanel.lua", herdFile("TradesmanPanelDB", now-600, "\t\t\t[\"F\"] = 28,\n\t\t\t[\"T\"] = 14,\n", map[string]string{"F": sketches[1].text, "T": sketches[1].text}))
	put("TWO", "MooRanks.lua", "MooRanksDB = {\n\t[\"herd\"] = {\n")
	put("TWO", "Other.lua", herdFile("Other", now, "\t\t\t[\"F\"] = 999,\n", map[string]string{"M": sketches[3].text}))
	os.WriteFile(filepath.Join(game, "WTF", "Account", "SavedVariables.lua"), []byte("x"), 0o644)
	found := readHerds(game)
	if f := found["FrostveilFinder"]; f.Ever < sketches[2].guess || f.Online != 28 || f.When.Unix() != now-600 {
		t.Errorf("Frostveil Finder: %+v", f)
	}
	if p := found["MoophistosTradesmanPanel"]; p.Ever != 14 || p.Online != 14 {
		t.Errorf("more are online than there have ever been: %+v", p)
	}
	if _, there := found["MooRanks"]; there {
		t.Error("numbers for MooRanks, although nobody has any")
	}
	// the addons that are out now don't save how many are online
	os.RemoveAll(filepath.Join(game, "WTF"))
	put("ONE", "MooRanks.lua", herdFileAs("sketch", "MooRanksDB", 0, "", map[string]string{"M": sketches[1].text}))
	if m := readHerds(game)["MooRanks"]; m.Ever != sketches[1].guess || m.Online != 0 || !m.When.IsZero() {
		t.Errorf("an older addon: %+v", m)
	}
	// somebody has written nonsense into the channel that the first version listens to
	put("ONE", "MooRanks.lua", herdFileAs("sketch", "MooRanksDB", 0, "", map[string]string{"M": strings.Repeat("/", 213) + "w"}))
	if m, there := readHerds(game)["MooRanks"]; there && m.Ever > 500 {
		t.Errorf("a ruined number is believed: %+v", m)
	}
	put("ONE", "MooRanks.lua", herdFileAs("sketch", "MooRanksDB", 0, "", map[string]string{"M": sketches[3].text}))
	if m, there := readHerds(game)["MooRanks"]; there {
		t.Errorf("the first version can't know %d players", m.Ever)
	}
}

func TestDownloads(t *testing.T) {
	w := newWorld(t)
	w.app.countPause = 0
	w.hub.projects["ann/foo"] = &project{tag: "v2", counts: []map[string]int{{"Foo-2.zip": 7}, {"Foo-1.zip": 30, "Foo-1-src.zip": 5}}}
	w.hub.projects["bob/suite"] = &project{tag: "v1"}
	number := func(id string) int {
		w.app.mu.Lock()
		defer w.app.mu.Unlock()
		return w.app.downloadsOf(w.app.cat.find(id))
	}
	w.app.change(func() { w.app.cat.find("base").Downloads = 77 })
	w.app.count(context.Background())
	if foo, suite, base := number("foo"), number("suite"), number("base"); foo != 42 || suite != 0 || base != 77 {
		t.Errorf("foo %d, suite %d, base %d", foo, suite, base)
	}
	calls := w.hub.counted
	w.app.countedAt = time.Time{}
	w.app.count(context.Background())
	if w.hub.counted != calls || calls == 0 {
		t.Errorf("asked again on the same day: %d and %d", calls, w.hub.counted)
	}
	if again := loadTallies(w.app.dir); again["ann/foo"].Files["Foo-1.zip"] != 30 {
		t.Errorf("not kept for the next start: %v", again)
	}
	// several addons in one project: each file counts for the one whose name it has
	w.app.change(func() {
		e := w.app.cat.find("child")
		e.Repo, e.Folder = "ann/foo", "Bar"
		w.app.tallies["ann/foo"] = tally{time.Now(), map[string]int{"Foo-1.zip": 3, "foo.zip": 4, "Bar.zip": 10, "EbonForge.exe": 100}}
	})
	if foo, bar := number("foo"), number("child"); foo != 7 || bar != 10 {
		t.Errorf("foo %d, bar %d", foo, bar)
	}
}

func TestDownloadsWait(t *testing.T) {
	w := newWorld(t)
	w.app.countPause = 0
	w.hub.busy = true
	w.app.count(context.Background())
	if len(w.app.tallies) != 0 {
		t.Error("GitHub said no, and something was counted")
	}
	w.hub.busy = false
	asked := len(w.hub.asked)
	w.app.count(context.Background())
	if len(w.hub.asked) != asked {
		t.Error("asked again within the hour")
	}
}
