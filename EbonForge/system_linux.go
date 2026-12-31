package main

import (
	"bufio"
	"bytes"
	"cmp"
	_ "embed"
	"encoding/binary"
	"errors"
	"fmt"
	"io"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"syscall"
	"time"
)

// The parts that are different on Linux: the window, starting programs, the antivirus, and seeing whether the game runs.
// The game itself is a Windows program there, too. What runs it is in runners_linux.go.

const flatpakID = "io.github.myagentic.EbonForge"

// boxed says whether this is the Flatpak. Then it runs in a box of its own, and everything outside is asked for.
var boxed = func() bool {
	_, err := os.Stat("/.flatpak-info")
	return err == nil
}()

func printing() bool { return os.Getenv("EBONFORGE_PRINT") != "" } // for tests

// ownBase is where EbonForge's own folder goes. Not the cache: programs that clean up empty that one.
func ownBase() (string, error) {
	if dir := os.Getenv("XDG_DATA_HOME"); filepath.IsAbs(dir) {
		return dir, nil
	}
	home, err := os.UserHomeDir()
	return filepath.Join(home, ".local", "share"), err
}

// outside makes a command that runs on the computer itself, also when EbonForge is in its box. It goes on when EbonForge ends.
func outside(dir string, env []string, name string, args ...string) *exec.Cmd {
	c := exec.Command(name, args...)
	if boxed {
		all := []string{"--host"}
		if dir != "" {
			all = append(all, "--directory="+dir)
		}
		for _, one := range env {
			all = append(all, "--env="+one)
		}
		c = exec.Command("flatpak-spawn", append(append(all, name), args...)...)
	} else {
		c.Dir = dir
		c.Env = append(os.Environ(), env...)
	}
	c.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	return c
}

// has says whether there is such a program on the computer.
func has(name string) bool {
	if boxed {
		return outside("", nil, "sh", "-c", `command -v "$0"`, name).Run() == nil
	}
	_, err := exec.LookPath(name)
	return err == nil
}

// begin starts something and doesn't wait for it, but collects what is left of it when it ends.
func begin(c *exec.Cmd) error {
	if err := c.Start(); err != nil {
		return err
	}
	go c.Wait()
	return nil
}

func openPath(what string) error {
	if printing() {
		fmt.Println("open", what)
		return nil
	}
	if err := begin(outside("", nil, "xdg-open", what)); err != nil {
		return errors.New("nothing on this computer could open " + what)
	}
	return nil
}

func complain(text string) { note(text, "--error") }
func tell(text string)     { note(text, "--info") }

// note says something without the window: in the terminal, and on the screen when there is a program for that.
func note(text, kind string) {
	fmt.Fprintln(os.Stderr, text)
	if printing() || os.Getenv("DISPLAY") == "" && os.Getenv("WAYLAND_DISPLAY") == "" {
		return
	}
	kde := map[string]string{"--error": "--error", "--info": "--msgbox"}[kind]
	for _, c := range [][]string{{"zenity", kind, "--title=EbonForge", "--no-markup", "--text=" + text}, {"kdialog", "--title", "EbonForge", kde, text}, {"notify-send", "EbonForge", text}} {
		if has(c[0]) && outside("", nil, c[0], c[1:]...).Run() == nil {
			return
		}
	}
}

func startHelper(program string, args ...string) error {
	c := exec.Command(program, args...)
	c.Dir = filepath.Dir(program)
	c.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	return c.Start()
}

// The window. A browser of the Chrome family can show one without tabs. Without such a browser it's a small window of its own (GTK
// with WebKit, most desktops have that, and the Flatpak always does), and at last a tab in whatever browser there is.

//go:embed linux/window.js
var windowScript []byte

var browsers = []string{"google-chrome-stable", "google-chrome", "chromium", "chromium-browser", "brave-browser", "brave", "vivaldi-stable", "vivaldi",
	"microsoft-edge-stable", "microsoft-edge", "thorium-browser", "ungoogled-chromium"}

// browsers that are Flatpaks themselves only get at files in their own folder
var boxedBrowsers = []string{"com.google.Chrome", "org.chromium.Chromium", "com.brave.Browser", "com.vivaldi.Vivaldi", "com.microsoft.Edge", "io.github.ungoogled_software.ungoogled_chromium"}

func openWindow(address, dir string, closed func()) error {
	if printing() {
		fmt.Println("window", address)
		return nil
	}
	chrome := func(folder string) []string {
		return []string{"--app=" + address, "--user-data-dir=" + folder, "--window-size=1240,820", "--class=" + flatpakID,
			"--no-first-run", "--no-default-browser-check", "--disable-sync", "--disable-extensions", "--disable-background-mode"}
	}
	start := func(c *exec.Cmd) bool {
		c.Dir = dir
		if c.Start() != nil {
			return false
		}
		go waitFor(c, closed)
		return true
	}
	if !boxed && os.Getenv("EBONFORGE_WINDOW") != "own" {
		for _, name := range browsers {
			if browser, err := exec.LookPath(name); err == nil && start(exec.Command(browser, chrome(filepath.Join(dir, "window"))...)) {
				return nil
			}
		}
		home, _ := os.UserHomeDir()
		for _, id := range boxedBrowsers {
			for _, base := range []string{filepath.Join(home, ".local/share/flatpak"), "/var/lib/flatpak"} {
				browser := filepath.Join(base, "exports", "bin", id)
				if _, err := os.Stat(browser); err == nil && start(exec.Command(browser, chrome(filepath.Join(home, ".var/app", id, "cache", "EbonForge"))...)) {
					return nil
				}
			}
		}
	}
	if version := webkit(); version != "" {
		script := filepath.Join(dir, "window.js")
		if writeFile(script, windowScript) == nil {
			c := exec.Command("gjs", "-m", script, address, flatpakID, version)
			// some graphics drivers only show an empty window otherwise
			c.Env = append(os.Environ(), "WEBKIT_DISABLE_DMABUF_RENDERER=1")
			// and without a language that knows UTF-8 WebKit doesn't start at all in the Flatpak
			if language := strings.ToUpper(cmp.Or(os.Getenv("LC_ALL"), os.Getenv("LC_CTYPE"), os.Getenv("LANG"))); !strings.Contains(language, "UTF") {
				c.Env = append(c.Env, "LC_ALL=C.UTF-8")
			}
			if start(c) {
				return nil
			}
		}
	}
	return openPath(address)
}

// webkit says which version of WebKit a small window could use here. Empty without one.
func webkit() string {
	if _, err := exec.LookPath("gjs"); err != nil {
		return ""
	}
	for _, one := range [][2]string{{"6.0", "imports.gi.versions.Gtk='4.0'; imports.gi.versions.WebKit='6.0'; imports.gi.WebKit"},
		{"4.1", "imports.gi.versions.Gtk='3.0'; imports.gi.versions.WebKit2='4.1'; imports.gi.WebKit2"}} {
		if exec.Command("gjs", "-c", one[1]).Run() == nil {
			return one[0]
		}
	}
	return ""
}

// processes lists the programs that run on this computer, each with the words that it was started with.
func processes() []string {
	var list []string
	if boxed {
		text, _ := outside("", nil, "ps", "-eo", "args=").Output()
		for lines := bufio.NewScanner(bytes.NewReader(text)); lines.Scan(); {
			list = append(list, lines.Text())
		}
		return list
	}
	files, _ := filepath.Glob("/proc/[0-9]*/cmdline")
	for _, file := range files {
		if text, err := os.ReadFile(file); err == nil && len(text) > 0 {
			list = append(list, strings.ReplaceAll(strings.TrimRight(string(text), "\x00"), "\x00", " "))
		}
	}
	return list
}

// A Windows program that runs shows up with its Windows path, or as what Wine was started with. Other programs that only have the
// name somewhere in their words don't count.
var (
	windowsProgram = regexp.MustCompile(`(?i)^"?[a-z]:\\.*?([^\\/]+\.exe)(?:["\s]|$)`)
	wineProgram    = regexp.MustCompile(`(?i)^\S*/?wine(?:64)?(?:-preloader)?\s.*?([^\\/\s]+\.exe)(?:["\s]|$)`)
)

// runsIn finds one of these programs (in small letters) in a list of processes.
func runsIn(list []string, names map[string]bool) bool {
	for _, line := range list {
		for _, kind := range []*regexp.Regexp{windowsProgram, wineProgram} {
			if found := kind.FindStringSubmatch(line); found != nil && names[strings.ToLower(found[1])] {
				return true
			}
		}
	}
	return false
}

func gameRunning(programs []string) bool {
	if printing() {
		return os.Getenv("EBONFORGE_RUNNING") != ""
	}
	names := map[string]bool{"wow.exe": true}
	for _, file := range programs { // launchers may stay open, only the game itself counts
		if name := strings.ToLower(filepath.Base(file)); !strings.Contains(name, "launcher") && !official.MatchString(name) {
			names[name] = true
		}
	}
	return runsIn(processes(), names)
}

// The antivirus: ClamAV, when its service runs. It takes a file through a socket and says what it thinks.

var testScanner virusScanner // only set in tests

var clamSockets = []string{"/run/clamav/clamd.ctl", "/run/clamd.scan/clamd.sock", "/run/clamav/clamd.sock", "/var/run/clamav/clamd.ctl", "/var/run/clamd.scan/clamd.sock"}

type clamd struct{ socket string } // without a socket it's asked with its own program, from out of the box

func newVirusScanner() virusScanner {
	if printing() || testScanner != nil {
		return testScanner
	}
	if boxed {
		if has("clamdscan") && outside("", nil, "clamdscan", "--ping", "1").Run() == nil {
			return clamd{}
		}
		return nil
	}
	for _, socket := range clamSockets {
		if one := (clamd{socket}); one.answers() {
			return one
		}
	}
	return nil
}

func antivirusThere() bool {
	scanner := newVirusScanner()
	if scanner == nil {
		return false
	}
	scanner.close()
	return true
}

func (c clamd) ask(words string, data []byte) (string, error) {
	line, err := net.DialTimeout("unix", c.socket, 3*time.Second)
	if err != nil {
		return "", err
	}
	defer line.Close()
	line.SetDeadline(time.Now().Add(2 * time.Minute))
	if _, err := io.WriteString(line, "z"+words+"\x00"); err != nil {
		return "", err
	}
	if data != nil {
		for part := range slices.Chunk(data, 64<<10) {
			if err := binary.Write(line, binary.BigEndian, uint32(len(part))); err != nil {
				return "", err
			}
			if _, err := line.Write(part); err != nil {
				return "", err
			}
		}
		binary.Write(line, binary.BigEndian, uint32(0))
	}
	answer, err := io.ReadAll(io.LimitReader(line, 4096))
	return strings.Trim(string(answer), "\x00\n "), err
}

func (c clamd) answers() bool {
	answer, err := c.ask("PING", nil)
	return err == nil && answer == "PONG"
}

func (c clamd) infected(name string, data []byte) (bool, error) {
	if c.socket == "" {
		scan := outside("", nil, "clamdscan", "--no-summary", "-")
		scan.Stdin = bytes.NewReader(data)
		err := scan.Run()
		var ended *exec.ExitError
		if errors.As(err, &ended) && ended.ExitCode() == 1 {
			return true, nil
		}
		return false, err
	}
	answer, err := c.ask("INSTREAM", data)
	switch {
	case err != nil:
		return false, err
	case strings.HasSuffix(answer, " FOUND"):
		return true, nil
	case strings.HasSuffix(answer, " OK"):
		return false, nil
	}
	return false, fmt.Errorf("the antivirus gave no answer (%s)", answer)
}

func (c clamd) close() {}

// The app menu, for the version without a box: an entry with a picture, so that nobody has to look for the file.

//go:embed ui/icon.png
var menuIcon []byte

func menuFiles() (entry, icon string) {
	base, err := ownBase()
	if err != nil {
		return "", ""
	}
	return filepath.Join(base, "applications", flatpakID+".desktop"), filepath.Join(base, "icons", "hicolor", "128x128", "apps", flatpakID+".png")
}

// inMenu says whether the app menu has this very program: "yes", "no", or empty when that isn't up to EbonForge.
func inMenu() string {
	entry, _ := menuFiles()
	program, err := os.Executable()
	if boxed || entry == "" || err != nil || printing() {
		return ""
	}
	text, err := os.ReadFile(entry)
	if err == nil && strings.Contains(string(text), "Exec="+quoteExec(program)+"\n") {
		return "yes"
	}
	return "no"
}

// quoteExec writes a path the way an entry of the app menu wants it.
func quoteExec(path string) string {
	return `"` + strings.NewReplacer(`\`, `\\\\`, `"`, `\\"`, "`", "\\\\`", "$", `\\$`, "%", "%%").Replace(path) + `"`
}

func toMenu(on bool) error {
	entry, icon := menuFiles()
	program, err := os.Executable()
	if err != nil {
		return err
	}
	if !on {
		os.Remove(icon)
		if err := os.Remove(entry); err != nil && !errors.Is(err, os.ErrNotExist) {
			return err
		}
		return nil
	}
	text := "[Desktop Entry]\nType=Application\nName=EbonForge\nComment=Addons for Project Ebonhold, always up to date\nExec=" + quoteExec(program) + "\nIcon=" + flatpakID +
		"\nTerminal=false\nCategories=Game;\nKeywords=Ebonhold;WoW;Addons;\nStartupWMClass=" + flatpakID + "\nActions=play;\n\n[Desktop Action play]\nName=Update addons and play\nExec=" + quoteExec(program) + " -play\n"
	if err := writeFile(icon, menuIcon); err != nil {
		return err
	}
	return writeFile(entry, []byte(text))
}

// leaveSystem is what an uninstall takes along besides the program itself. When it returns true everything is taken care of.
func leaveSystem() bool {
	if boxed {
		// it can't delete itself in there, so the one who has installed it takes it away
		return begin(outside("", nil, "sh", "-c", `sleep 3; flatpak uninstall -y --delete-data "$0" || flatpak uninstall --user -y --delete-data "$0"`, flatpakID)) == nil
	}
	toMenu(false)
	return false
}

// Everything below is for older copies of EbonForge, see older.go.

func forgePlaces() []forgePlace {
	home, err := os.UserHomeDir()
	if err != nil {
		return nil
	}
	places := []forgePlace{{home, true}}
	// the desktop and the downloads have other names in other languages
	config := os.Getenv("XDG_CONFIG_HOME")
	if !filepath.IsAbs(config) {
		config = filepath.Join(home, ".config")
	}
	text, _ := os.ReadFile(filepath.Join(config, "user-dirs.dirs"))
	for _, m := range regexp.MustCompile(`(?m)^XDG_(?:DESKTOP|DOWNLOAD|DOCUMENTS)_DIR="(.*)"`).FindAllStringSubmatch(string(text), -1) {
		if dir := strings.Replace(m[1], "$HOME", home, 1); filepath.IsAbs(dir) && filepath.Clean(dir) != home {
			places = append(places, forgePlace{dir, true})
		}
	}
	for _, name := range []string{"Desktop", "Downloads", "Documents", "Games", "Applications", "Apps"} {
		places = append(places, forgePlace{filepath.Join(home, name), true})
	}
	return append(places, forgePlace{filepath.Join(home, ".local", "bin"), false}, forgePlace{filepath.Join(home, "bin"), false}, forgePlace{"/opt", false})
}

// openForges is every EbonForge that is running right now, with the file that it was started from.
func openForges() []openForge {
	if boxed {
		return nil
	}
	links, _ := filepath.Glob("/proc/[0-9]*/exe")
	var found []openForge
	for _, link := range links {
		path, err := os.Readlink(link)
		if err != nil || !strings.Contains(strings.ToLower(filepath.Base(path)), "ebonforge") || strings.HasSuffix(path, " (deleted)") {
			continue
		}
		if pid, err := strconv.Atoi(filepath.Base(filepath.Dir(link))); err == nil {
			found = append(found, openForge{pid, path})
		}
	}
	return found
}

var execLine = regexp.MustCompile(`(?m)^Exec="([^"]*)"`)

// forgeShortcuts is the entry of the app menu, and links to EbonForge in the folders for programs.
func forgeShortcuts() []forgeLink {
	var found []forgeLink
	entry, _ := menuFiles()
	if text, err := os.ReadFile(entry); err == nil && !boxed {
		if m := execLine.FindStringSubmatch(string(text)); m != nil {
			found = append(found, forgeLink{entry, strings.NewReplacer(`\\\\`, `\`, "\\\\`", "`", `\\$`, "$", "%%", "%").Replace(m[1])})
		}
	}
	home, err := os.UserHomeDir()
	if err != nil {
		return found
	}
	for _, dir := range []string{filepath.Join(home, ".local", "bin"), filepath.Join(home, "bin"), filepath.Join(home, "Desktop")} {
		entries, _ := os.ReadDir(dir)
		for _, e := range entries {
			if e.Type()&os.ModeSymlink == 0 || !strings.Contains(strings.ToLower(e.Name()), "ebonforge") {
				continue
			}
			file := filepath.Join(dir, e.Name())
			if to, err := os.Readlink(file); err == nil {
				if !filepath.IsAbs(to) {
					to = filepath.Join(dir, to)
				}
				found = append(found, forgeLink{file, to})
			}
		}
	}
	return found
}

func leadHere(link forgeLink, own string) error {
	if strings.HasSuffix(link.file, ".desktop") {
		return toMenu(true)
	}
	fresh := link.file + ".new"
	if err := os.Symlink(own, fresh); err != nil {
		return err
	}
	return os.Rename(fresh, link.file)
}
