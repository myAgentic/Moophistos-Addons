//go:build !windows && !linux

package main

import (
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
)

func opener() string {
	if runtime.GOOS == "darwin" {
		return "open"
	}
	return "xdg-open"
}

func openPath(what string) error {
	if os.Getenv("EBONFORGE_PRINT") != "" { // for tests
		fmt.Println("open", what)
		return nil
	}
	return exec.Command(opener(), what).Start()
}

func complain(text string) { fmt.Fprintln(os.Stderr, text) }
func tell(text string)     { fmt.Println(text) }

func startHelper(program string, args ...string) error {
	return exec.Command(program, args...).Start()
}

func openWindow(address, dir string, closed func()) error {
	if os.Getenv("EBONFORGE_PRINT") != "" {
		fmt.Println("window", address)
		return nil
	}
	for _, name := range []string{"microsoft-edge", "google-chrome", "chromium", "chromium-browser", "brave-browser"} {
		if browser, err := exec.LookPath(name); err == nil {
			c := exec.Command(browser, "--app="+address, "--user-data-dir="+filepath.Join(dir, "window"), "--window-size=1240,820",
				"--no-first-run", "--no-default-browser-check")
			if c.Start() == nil {
				go waitFor(c, closed)
				return nil
			}
		}
	}
	return openPath(address)
}

func startProgram(file string) error {
	if os.Getenv("EBONFORGE_PRINT") != "" {
		fmt.Println("start", file)
		return nil
	}
	return errors.New("starting the game only works on Windows. Start it the way you always do")
}

func usualPlaces() []string {
	home, _ := os.UserHomeDir()
	places := []string{home}
	for _, name := range []string{"Games", "Downloads", "Desktop", ".wine/drive_c", ".wine/drive_c/Games"} {
		places = append(places, filepath.Join(home, name))
	}
	return places
}

func startPlaces() []string {
	home, _ := os.UserHomeDir()
	return []string{home, "/"}
}

func launcherPlaces() []string { return nil }

func newVirusScanner() virusScanner { return testScanner }

var testScanner virusScanner // only set in tests

func gameRunning([]string) bool { return os.Getenv("EBONFORGE_RUNNING") != "" }

const boxed = false

func antivirusThere() bool { return testScanner != nil }

func ownBase() (string, error)                                     { return os.UserCacheDir() }
func waysToStart(programs []string, game, command string) []string { return programs }
func wayName(way string) string                                    { return programName(way) }
func hiddenFolder(name string) bool                                { return strings.HasPrefix(name, ".") }
func inMenu() string                                               { return "" }
func toMenu(bool) error                                            { return nil }
func leaveSystem() bool                                            { return false }

func forgePlaces() []forgePlace                 { return nil }
func openForges() []openForge                   { return nil }
func forgeShortcuts() []forgeLink               { return nil }
func leadHere(link forgeLink, own string) error { return nil }
