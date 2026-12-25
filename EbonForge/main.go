// EbonForge: installs addons for Project Ebonhold from their authors' GitHub pages, keeps them up to
// date and starts the game.
package main

import (
	"bytes"
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"time"
)

const appVersion = "1.1.1"

type openLauncher struct {
	Host string `json:"host"`
	Key  string `json:"key"`
}

func main() {
	onlyUpdate := flag.Bool("update", false, "update all addons without a window, then quit")
	onlyPlay := flag.Bool("play", false, "update all addons without a window, then start the game")
	flag.Parse()

	base, err := os.UserCacheDir()
	if own := os.Getenv("EBONFORGE_DIR"); own != "" {
		base, err = own, nil
	}
	dir := filepath.Join(base, "EbonForge")
	if err == nil {
		err = os.MkdirAll(dir, 0o755)
	}
	if err != nil {
		complain("EbonForge can't use its own folder: " + err.Error())
		return
	}
	command := "show"
	if *onlyPlay {
		command = "play"
	} else if *onlyUpdate {
		command = "check"
	}
	if handOver(dir, command) {
		return
	}
	a := newApp(dir, newGithub())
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
	if file := a.playFile(); play && file != "" {
		if err := startProgram(file); err != nil {
			complain(fmt.Sprintf("%s couldn't be started: %v", filepath.Base(file), err))
		}
	}
	time.Sleep(300 * time.Millisecond) // the last line of the log is still being written
}

// handOver passes the command on to a launcher that is already open.
func handOver(dir, command string) bool {
	data, err := os.ReadFile(filepath.Join(dir, "open.json"))
	var other openLauncher
	if err != nil || json.Unmarshal(data, &other) != nil {
		return false
	}
	r, err := http.NewRequest("POST", "http://"+other.Host+"/api/"+command, bytes.NewReader([]byte("{}")))
	if err != nil {
		return false
	}
	r.Header.Set("X-Key", other.Key)
	resp, err := (&http.Client{Timeout: 2 * time.Second}).Do(r)
	if err != nil {
		return false
	}
	resp.Body.Close()
	return resp.StatusCode == http.StatusOK
}

func serve(a *app) error {
	port, err := listen()
	if err != nil {
		return err
	}
	s := &server{app: a, key: randomKey(24), host: port.Addr().String(), seen: time.Now(), quit: make(chan struct{})}
	mark := filepath.Join(a.dir, "open.json")
	data, _ := json.Marshal(openLauncher{s.host, s.key})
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
	<-s.quit
	time.Sleep(200 * time.Millisecond)
	return nil
}

// keepLooking checks for updates once an hour, and waits with installing them while the game is open.
func (a *app) keepLooking() {
	hour := time.Now()
	for range time.Tick(15 * time.Second) {
		if !a.ready() {
			continue
		}
		running := gameRunning(playable(a.game()))
		a.mu.Lock()
		closed := a.running && !running
		if a.running != running {
			a.running = running
			a.bump()
		}
		auto := a.s.Auto
		a.mu.Unlock()
		if time.Since(hour) > time.Hour {
			hour = time.Now()
			a.refresh()
		} else if closed && auto {
			a.queue("", "Updating", func(ctx context.Context) error { return a.update(ctx, a.outdated(false)) })
		}
	}
}
