//go:build linux

package main

import (
	"bytes"
	"encoding/binary"
	"io"
	"net"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"
)

// put writes files below a folder, and makes the folders on the way.
func put(t *testing.T, root string, files map[string]string) {
	t.Helper()
	for name, text := range files {
		file := filepath.Join(root, name)
		if err := os.MkdirAll(filepath.Dir(file), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(file, []byte(text), 0o644); err != nil {
			t.Fatal(err)
		}
	}
}

// shortcut writes one game the way Steam does.
func shortcut(id uint32, name, exe string) string {
	var out bytes.Buffer
	out.WriteString("\x000\x00\x02appid\x00")
	binary.Write(&out, binary.LittleEndian, id)
	out.WriteString("\x01AppName\x00" + name + "\x00\x01Exe\x00" + exe + "\x00\x01StartDir\x00\"/\"\x00\x02IsHidden\x00\x00\x00\x00\x00\x00tags\x00\x010\x00Games\x00\x08\x08")
	return out.String()
}

func TestGamesOnLinux(t *testing.T) {
	place := t.TempDir()
	t.Setenv("HOME", place)
	game := func(dir string) map[string]string {
		return map[string]string{dir + "/Wow.exe": "", dir + "/Data/common.MPQ": "", dir + "/Interface/AddOns/ProjectEbonhold/x.toc": ""}
	}
	put(t, place, game("Games/ebonhold/drive_c/Ebonhold"))
	put(t, place, game(".wine/drive_c/Program Files (x86)/World of Warcraft"))
	put(t, place, game(".local/share/Steam/steamapps/compatdata/3000000001/pfx/drive_c/Games/Project Ebonhold"))
	put(t, place, game(".var/app/com.usebottles.bottles/data/bottles/bottles/Raids/drive_c/WotLK"))
	put(t, place, map[string]string{
		".config/lutris/games/project-ebonhold-1766000000.yml":                                 "game:\n  exe: drive_c/Ebonhold/Wow.exe\n  prefix: " + place + "/Games/ebonhold\nsystem: {}\n",
		".var/app/net.lutris.Lutris/data/lutris/games/another-game-1766000001.yml":             "game:\n  exe: '/somewhere/else.exe'\n",
		".local/share/Steam/userdata/77/config/shortcuts.vdf":                                  "\x00shortcuts\x00" + shortcut(3000000001, "My Ebonhold", `"`+place+`/.local/share/Steam/steamapps/compatdata/3000000001/pfx/drive_c/Games/Project Ebonhold/Wow.exe" -opengl`) + "\x08\x08",
		".var/app/com.usebottles.bottles/data/bottles/bottles/Raids/bottle.yml":                "Name: Raids\nExternal_Programs:\n  abc:\n    executable: Wow.exe\n    path: " + place + "/.var/app/com.usebottles.bottles/data/bottles/bottles/Raids/drive_c/WotLK/Wow.exe\n",
		".config/heroic/sideload_apps/library.json":                                            `{"games":[{"app_name":"x1Y","title":"Fresh I","install":{"executable":"` + place + `/Games/ebonhold/drive_c/Ebonhold/Wow.exe"}}]}`,
		"Games/ebonhold/drive_c/users/me/AppData/Local/Programs/Project Ebonhold/Ebonhold.exe": "",
	})
	found := searchGame(usualPlaces())
	for _, want := range []string{"Games/ebonhold/drive_c/Ebonhold", ".wine/drive_c/Program Files (x86)/World of Warcraft", ".local/share/Steam/steamapps/compatdata/3000000001/pfx/drive_c/Games/Project Ebonhold",
		".var/app/com.usebottles.bottles/data/bottles/bottles/Raids/drive_c/WotLK"} {
		if !slices.Contains(found, filepath.Join(place, want)) {
			t.Errorf("didn't find %s, only %q", want, found)
		}
	}
	if len(found) != 4 {
		t.Errorf("found %d games: %q", len(found), found)
	}
	names := func(game string) (list []string) {
		dir := filepath.Join(place, game)
		for _, way := range waysToStart(playable(dir), dir, "") {
			list = append(list, wayName(way))
		}
		return list
	}
	if got := names("Games/ebonhold/drive_c/Ebonhold"); !slices.Equal(got, []string{"Lutris: project ebonhold", "Heroic: Fresh I", "Ebonhold's launcher with Wine", "Wow.exe with Wine"}) {
		t.Errorf("ways in Lutris' prefix: %q", got)
	}
	if got := names(".local/share/Steam/steamapps/compatdata/3000000001/pfx/drive_c/Games/Project Ebonhold"); len(got) < 2 || got[0] != "Steam: My Ebonhold" {
		t.Errorf("ways with Steam: %q", got)
	}
	if got := names(".var/app/com.usebottles.bottles/data/bottles/bottles/Raids/drive_c/WotLK"); len(got) < 2 || got[0] != "Bottles: Raids" {
		t.Errorf("ways with Bottles: %q", got)
	}
	dir := filepath.Join(place, "Games/ebonhold/drive_c/Ebonhold")
	if got := waysToStart(playable(dir), dir, "my own | way"); got[0] != "command:my own | way" || wayName(got[0]) != "Your own command" {
		t.Errorf("the own command: %q", got)
	}
}

// Play hands the right words to the right program.
func TestStartingOnLinux(t *testing.T) {
	place, tools := t.TempDir(), t.TempDir()
	t.Setenv("HOME", place)
	log := filepath.Join(tools, "log")
	for _, name := range []string{"lutris", "steam", "wine", "bottles-cli", "xdg-open"} {
		os.WriteFile(filepath.Join(tools, name), []byte("#!/bin/sh\necho \"$(basename \"$0\")|$PWD|$WINEPREFIX|$*\" >> "+log+"\n"), 0o755)
	}
	t.Setenv("PATH", tools+":/usr/bin:/bin")
	exe := filepath.Join(place, "Games/a b/drive_c/Ebonhold/Wow.exe")
	put(t, place, map[string]string{"Games/a b/drive_c/Ebonhold/Wow.exe": ""})
	for way, want := range map[string]string{
		"lutris:ebonhold|Ebonhold":                    "lutris|" + place + "||lutris:rungame/ebonhold",
		"steam:12884901888033554432|My Ebonhold":      "steam|" + place + "||steam://rungameid/12884901888033554432",
		"wine:" + exe:                                 "wine|" + filepath.Dir(exe) + "|" + filepath.Join(place, "Games/a b") + "|" + exe,
		"bottles:Raids>" + exe + "|Raids":             "bottles-cli|" + place + "||run -b Raids -e " + exe,
		"heroic:x1Y|Fresh I":                          "xdg-open|" + place + "||heroic://launch/sideload/x1Y",
		"command:wine 'Games/x.exe' -opengl; exit 0 ": "wine|" + place + "||Games/x.exe -opengl",
	} {
		os.Remove(log)
		if err := startProgram(way); err != nil {
			t.Errorf("%s: %v", way, err)
			continue
		}
		var got string
		for range 100 {
			if text, _ := os.ReadFile(log); len(text) > 0 {
				got = strings.TrimSpace(string(text))
				break
			}
			time.Sleep(20 * time.Millisecond)
		}
		if got != want {
			t.Errorf("%s started\n%s\nand not\n%s", way, got, want)
		}
	}
	os.Remove(filepath.Join(tools, "wine"))
	t.Setenv("PATH", tools)
	if err := startProgram("wine:" + exe); err == nil || !strings.Contains(err.Error(), "no Wine on this computer") {
		t.Errorf("without Wine: %v", err)
	}
	if err := startProgram("something old"); err == nil {
		t.Error("nonsense was started")
	}
}

func TestProcessesOnLinux(t *testing.T) {
	names := map[string]bool{"wow.exe": true, "ebonhold-hd.exe": true}
	for line, want := range map[string]bool{
		`C:\Ebonhold\Wow.exe`:                        true,
		`Z:\home\me\Games\WoW 3.3.5\WoW.exe -opengl`: true,
		`/home/me/.local/share/lutris/runners/wine/bin/wine-preloader /home/me/Games/Wow.exe`: true,
		`D:\Games\Ebonhold-HD.exe`:                  true,
		`C:\windows\system32\explorer.exe /desktop`: false,
		`/bin/bash -c echo C:\Ebonhold\Wow.exe`:     false,
		`/usr/bin/python3 notes about wow`:          false,
		`C:\Ebonhold\Repair.exe`:                    false,
		"":                                          false,
	} {
		if got := runsIn([]string{"init", line}, names); got != want {
			t.Errorf("%q: %v", line, got)
		}
	}
	if len(processes()) == 0 {
		t.Error("not even this test runs")
	}
}

// A stand-in for ClamAV's service: it calls everything malicious that has the word in it.
func TestClamAV(t *testing.T) {
	socket := filepath.Join(t.TempDir(), "clamd.ctl")
	service, err := net.Listen("unix", socket)
	if err != nil {
		t.Fatal(err)
	}
	defer service.Close()
	go func() {
		for {
			line, err := service.Accept()
			if err != nil {
				return
			}
			go func() {
				defer line.Close()
				word := make([]byte, 0, 20)
				for one := make([]byte, 1); ; {
					if _, err := io.ReadFull(line, one); err != nil || one[0] == 0 {
						break
					}
					word = append(word, one[0])
				}
				if string(word) == "zPING" {
					io.WriteString(line, "PONG\x00")
					return
				}
				var all []byte
				for {
					var size uint32
					if binary.Read(line, binary.BigEndian, &size) != nil || size == 0 {
						break
					}
					part := make([]byte, size)
					io.ReadFull(line, part)
					all = append(all, part...)
				}
				if bytes.Contains(all, []byte("virus")) {
					io.WriteString(line, "stream: Test.Sign FOUND\x00")
				} else {
					io.WriteString(line, "stream: OK\x00")
				}
			}()
		}
	}()
	before := clamSockets
	clamSockets = []string{filepath.Join(t.TempDir(), "nobody"), socket}
	defer func() { clamSockets = before }()
	scanner := newVirusScanner()
	if scanner == nil || !antivirusThere() {
		t.Fatal("the service wasn't found")
	}
	for text, want := range map[string]bool{"print('hello')": false, strings.Repeat("x", 200_000) + "virus": true} {
		if bad, err := scanner.infected("a.lua", []byte(text)); err != nil || bad != want {
			t.Errorf("%d bytes: %v, %v", len(text), bad, err)
		}
	}
	service.Close()
	if _, err := scanner.infected("a.lua", []byte("x")); err == nil {
		t.Error("a service that's gone has said yes")
	}
	if clamSockets = nil; newVirusScanner() != nil {
		t.Error("an antivirus out of nothing")
	}
}

func TestAppMenu(t *testing.T) {
	place := t.TempDir()
	t.Setenv("XDG_DATA_HOME", place)
	if inMenu() != "no" {
		t.Error("in the menu before anybody has asked")
	}
	if err := toMenu(true); err != nil || inMenu() != "yes" {
		t.Fatalf("not in the menu: %v", err)
	}
	entry, icon := menuFiles()
	text, _ := os.ReadFile(entry)
	if data, err := os.ReadFile(icon); err != nil || len(data) < 500 || !strings.Contains(string(text), "-play\n") {
		t.Errorf("the entry isn't whole: %v\n%s", err, text)
	}
	if err := toMenu(false); err != nil || inMenu() != "no" {
		t.Errorf("still in the menu: %v", err)
	}
	if got := quoteExec(`/home/a b/$x"y%`); got != `"/home/a b/\\$x\\"y%%"` {
		t.Errorf("quoted as %s", got)
	}
}
