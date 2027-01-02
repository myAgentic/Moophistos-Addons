// EbonForge: installs addons for Project Ebonhold from their authors' GitHub pages, keeps them up to
// date and starts the game.
package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"time"
)

const appVersion = "2.0"

// openLauncher is how another start of the program finds the one that is open.
type openLauncher struct {
	Host    string `json:"host"`
	Key     string `json:"key"`
	Version string `json:"version"` // empty before 1.2.0
}

func main() {
	onlyUpdate := flag.Bool("update", false, "update all addons without a window, then quit")
	onlyPlay := flag.Bool("play", false, "update all addons without a window, then start the game")
	cleaning := flag.String("cleanup", "", "the uninstaller uses this")
	version := flag.Bool("version", false, "say which version this is, then quit")
	flag.Parse()
	if *version {
		fmt.Println(said)
		return
	}

	base, err := ownBase()
	if own := os.Getenv("EBONFORGE_DIR"); own != "" {
		base, err = own, nil
	}
	dir := filepath.Join(base, "EbonForge")
	if err == nil && *cleaning == "" {
		err = os.MkdirAll(dir, 0o755)
	}
	if err != nil {
		complain("EbonForge can't use its own folder: " + err.Error())
		return
	}
	if *cleaning != "" {
		if err := cleanUp(*cleaning, dir, 40*time.Second); err != nil {
			complain(err.Error())
		} else {
			tell("EbonForge is uninstalled. Your game is still there.")
		}
		return
	}
	command := "show"
	if *onlyPlay {
		command = "play"
	} else if *onlyUpdate {
		command = "check"
	}
	var seen []string // one that makes room for this one is gone a moment later, so it's written down before that where it lies
	for _, one := range openForges() {
		seen = append(seen, one.path)
	}
	if other := whoIsOpen(dir); other != nil {
		if !isNewer(appVersion, other.Version) {
			other.ask("POST", command, nil)
			return
		}
		// an older one makes room, or a new version would only ever bring back the old window
		if !other.makeRoom() {
			complain("An older EbonForge is still open. Close its window, wait a moment, and start this one again.")
			return
		}
	}
	forgetHelpers()
	a := newApp(dir, newGithub())
	a.seen = seen
	a.remember()
	if (*onlyPlay || *onlyUpdate) && a.ready() {
		quiet(a, *onlyPlay)
		return
	}
	if err := serve(a); err != nil {
		complain("EbonForge couldn't start: " + err.Error())
	}
}

func (a *app) ready() bool {
	a.mu.Lock()
	defer a.mu.Unlock()
	return !a.s.Accepted.IsZero() && a.s.Game != ""
}

// quiet is for a shortcut: no window, only a line in the log.
func quiet(a *app, play bool) {
	done := make(chan struct{})
	a.queue("", "Updating", func(ctx context.Context) error {
		defer close(done)
		if gameRunning(playable(a.game())) {
			return nil
		}
		if err := a.check(ctx); err != nil {
			return err
		}
		return a.update(ctx, a.outdated(false))
	})
	<-done
	a.keepSilence()
	if file := a.playFile(); play && file != "" {
		if err := startProgram(file); err != nil {
			complain(fmt.Sprintf("%s couldn't be started: %v", wayName(file), err))
		}
	}
	time.Sleep(300 * time.Millisecond) // the last line of the log is still being written
}

// whoIsOpen finds an EbonForge that is already open. Nil when there is none.
func whoIsOpen(dir string) *openLauncher {
	data, err := os.ReadFile(filepath.Join(dir, "open.json"))
	var other openLauncher
	if err != nil || json.Unmarshal(data, &other) != nil || other.ask("GET", "state?rev=-1", nil) != nil {
		return nil
	}
	return &other
}

func (o openLauncher) ask(method, what string, answer any) error {
	r, err := http.NewRequest(method, "http://"+o.Host+"/api/"+what, bytes.NewReader([]byte("{}")))
	if err != nil {
		return err
	}
	r.Header.Set("X-Key", o.Key)
	resp, err := (&http.Client{Timeout: 3 * time.Second}).Do(r)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return errors.New(resp.Status)
	}
	if answer != nil {
		return json.NewDecoder(resp.Body).Decode(answer)
	}
	return nil
}

// makeRoom lets an open EbonForge finish what it is doing and then ends it.
func (o openLauncher) makeRoom() bool {
	for range 240 {
		var state struct {
			Busy    any
			Waiting []string
		}
		if o.ask("GET", "state?rev=-1", &state) != nil {
			return true
		}
		if state.Busy == nil && len(state.Waiting) == 0 {
			break
		}
		time.Sleep(500 * time.Millisecond)
	}
	o.ask("POST", "quit", nil)
	for range 60 {
		if o.ask("GET", "state?rev=-1", nil) != nil {
			return true
		}
		time.Sleep(200 * time.Millisecond)
	}
	return false
}

func serve(a *app) error {
	port, err := listen()
	if err != nil {
		return err
	}
	s := &server{app: a, key: randomKey(24), host: port.Addr().String(), seen: time.Now(), quit: make(chan struct{})}
	mark := filepath.Join(a.dir, "open.json")
	data, _ := json.Marshal(openLauncher{s.host, s.key, appVersion})
	if err := os.WriteFile(mark, data, 0o600); err == nil {
		defer os.Remove(mark)
	}
	go (&http.Server{Handler: s.handler(), ReadHeaderTimeout: 10 * time.Second}).Serve(port)
	go a.keepComparing()
	if err := s.window(); err != nil {
		return err
	}
	if a.ready() {
		a.refresh()
	}
	go s.watch()
	go a.keepLooking()
	go a.lookForOlder()
	<-s.quit
	time.Sleep(200 * time.Millisecond)
	a.dropLater()
	return nil
}

// keepLooking checks for updates once an hour, and lets in what had to wait as soon as the game is closed.
func (a *app) keepLooking() {
	hour, was := time.Now(), a.ready() && a.gameOpen()
	a.keepFights()
	a.lookForErrors()
	a.keepSilence()
	for range time.Tick(15 * time.Second) {
		if !a.ready() {
			continue
		}
		running := a.gameOpen()
		closed := was && !running
		was = running
		a.mu.Lock()
		if a.running != running {
			a.running = running
			a.bump()
		}
		a.mu.Unlock()
		if closed {
			if ids := a.gameClosed(); len(ids) > 0 {
				a.queue("", "Updating", func(ctx context.Context) error { return a.update(ctx, ids) })
			}
		}
		a.keepFights()
		a.lookForErrors()
		a.keepSilence()
		go func() {
			a.shareLogs(context.Background())
			a.shareErrors(context.Background())
		}()
		if time.Since(hour) > time.Hour {
			hour = time.Now()
			a.refresh()
		}
	}
}
