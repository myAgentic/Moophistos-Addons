package main

import (
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// loose lists all files in Data, by their path in it.
func loose(game string) map[string]string {
	files := map[string]string{}
	root := filepath.Join(game, "Data")
	filepath.WalkDir(root, func(file string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() {
			rel, _ := filepath.Rel(root, file)
			data, _ := os.ReadFile(file)
			files[filepath.ToSlash(rel)] = string(data)
		}
		return nil
	})
	return files
}

func TestBossVoices(t *testing.T) {
	good, seen := regexp.MustCompile(`^[A-Za-z0-9_.]+/[A-Za-z0-9_ -]+\.wav$`), map[string]bool{}
	lines := strings.Split(strings.TrimSpace(bossVoices), "\n")
	for _, line := range lines {
		if !good.MatchString(line) || strings.Contains(line, "..") || seen[strings.ToLower(line)] {
			t.Errorf("not a good line: %q", line)
		}
		seen[strings.ToLower(line)] = true
	}
	if len(lines) < 1300 {
		t.Errorf("only %d lines", len(lines))
	}
	for _, one := range []string{"Cyanigosa/VH_Cyanigosa_Aggro.wav", "LichKing/IC_Lich King_Slay01.wav", "halion/RS_Halion_Aggro01.wav"} {
		if !seen[strings.ToLower(one)] {
			t.Errorf("%s is missing", one)
		}
	}
	if len(silent) != 44+2204 || len(silentBefore) != 4454 || string(silent[:4]) != "RIFF" || string(silent[36:40]) != "data" {
		t.Error("that's no sound file")
	}
}

func TestSilence(t *testing.T) {
	w := newWorld(t)
	w.wait()
	game := w.app.s.Game
	put := func(path, text string) {
		file := filepath.Join(game, "Data", filepath.FromSlash(path))
		os.MkdirAll(filepath.Dir(file), 0o755)
		os.WriteFile(file, []byte(text), 0o644)
	}
	mine := map[string]string{"patch-4.MPQ": "4", "enUS/patch-enUS.MPQ": "5", "Extra/readme.txt": "6",
		"enUS/Sound/Creature/cyanigosa/VH_Cyanigosa_Aggro.wav": "my own", "enUS/Sound/Creature/cyanigosa/other.wav": string(silent)}
	for path, text := range mine {
		put(path, text)
	}
	untouched := func(what string, others int) {
		t.Helper()
		now := loose(game)
		for path, text := range mine {
			if now[path] != text {
				t.Errorf("%s: %s was changed", what, path)
			}
		}
		if len(now) != len(mine)+others {
			t.Errorf("%s: %d files, want %d", what, len(now)-len(mine), others)
		}
	}
	all := 2*len(strings.Split(strings.TrimSpace(bossVoices), "\n")) - 1 // in both folders, without the one that was there

	w.app.keepSilence()
	untouched("off at first", 0)
	w.app.setSilence(true)
	w.wait()
	untouched("on", all)
	w.is("the log", w.lastLog(), "STFU is on: the bosses are silent from the game's next start on.")
	if now := loose(game); now["enUS/Sound/Creature/cyanigosa/VH_Cyanigosa_Slay01.wav"] != string(silent) || now["Sound/Creature/LichKing/IC_Lich King_Slay01.wav"] != string(silent) {
		t.Error("a file isn't where it belongs")
	}

	// the launcher cleans up
	os.RemoveAll(filepath.Join(game, "Data", "Sound"))
	os.Remove(filepath.Join(game, "Data", "enUS", "Sound", "Creature", "cyanigosa", "VH_Cyanigosa_Slay01.wav"))
	w.app.keepSilence()
	untouched("put back", all)
	if !strings.Contains(w.lastLog(), "silent files were gone") {
		t.Error(w.lastLog())
	}

	// the choice is still there for the next EbonForge
	s, err := loadSettings(filepath.Join(w.app.dir, "settings.json"))
	if err != nil || !s.Silence || s.SilenceIn != game {
		t.Error("the choice wasn't remembered", err)
	}

	// another game folder
	other := t.TempDir()
	os.MkdirAll(filepath.Join(other, "Data", "deDE"), 0o755)
	w.app.change(func() { w.app.s.Game = other })
	w.app.keepSilence()
	untouched("the folder from before", 0)
	if n := len(loose(other)); n != all+1 {
		t.Errorf("%d files in the new one", n)
	}
	w.app.change(func() { w.app.s.Game = game })
	w.app.keepSilence()
	if n := len(loose(other)); n != 0 {
		t.Errorf("%d files left in the other one", n)
	}

	// files from the zip that came before this go, too
	put("enUS/Sound/Creature/Erekem/VH_Erekem_Aggro.wav", string(silentBefore))
	w.app.setSilence(false)
	w.wait()
	untouched("off", 0)
	if _, err := os.Stat(filepath.Join(game, "Data", "Sound")); err == nil {
		t.Error("an empty folder stayed")
	}
	if !strings.HasPrefix(w.lastLog(), "STFU is off") {
		t.Error(w.lastLog())
	}

	// without the folder Data it says so, once
	os.RemoveAll(filepath.Join(other, "Data"))
	w.app.change(func() { w.app.s.Game, w.app.s.Silence = other, true })
	before := len(w.app.s.Log)
	if w.app.keepSilence() == "" || w.app.keepSilence() == "" || len(w.app.s.Log) != before+1 {
		t.Error("the problem should be said once", w.lastLog())
	}
}
