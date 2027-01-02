package main

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// Players share their fight logs, so that better builds can be worked out from them. The window says so first, and nothing goes
// out before somebody has read that and said yes. From then on the lines in the folder "Fight logs" go to Moophisto's service at Supabase, and nothing else (errors have a yes of their own, see errors.go): no name, no
// account, no other file, and of the time only the day. A key that's made up on this computer says which ones are yours, so
// that you can delete them again.

// shareAt is where the service is. As long as it's empty, sharing isn't offered at all.
var shareAt = "https://eiquvejegipbezyqptaz.supabase.co/functions/v1/moonet"

const (
	shareFights = 25               // at once. Each one brings its build, and the service takes 50 lines
	shareBytes  = 150 << 10        // and no more than that
	shareAgain  = time.Hour        // after an error
	shareDays   = 100              // the service doesn't take older ones
	lookAgain   = 15 * time.Minute // is the service still there?
	lookSooner  = 2 * time.Minute  // and when it wasn't
)

var (
	shareClient = &http.Client{Timeout: 30 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	errShareOff = errors.New("sharing was switched off")
)

// turnedDown is an answer of the service that isn't a yes. It's there, but it doesn't take this now.
type turnedDown struct{ status string }

func (r turnedDown) Error() string { return "the service said " + r.status }

// What the light in the window shows. Without sharing there is none of them, and nobody asks the service for anything.
const (
	linkTrying = "trying"
	linkGreen  = "green"
	linkWaits  = "waits" // the service is there, and the logs have to wait
	linkRed    = "red"
)

func (a *app) askShare(ctx context.Context, what string, body map[string]any) error {
	method, data := "GET", []byte(nil)
	if body != nil {
		var err error
		if data, err = json.Marshal(body); err != nil {
			return err
		}
		method = "POST"
	}
	r, err := http.NewRequestWithContext(ctx, method, shareAt+what, bytes.NewReader(data))
	if err != nil {
		return err
	}
	if body != nil {
		r.Header.Set("Content-Type", "application/json")
	}
	r.Header.Set("User-Agent", "EbonForge")
	resp, err := shareClient.Do(r)
	if err != nil {
		return plainNetError(err)
	}
	defer resp.Body.Close()
	io.Copy(io.Discard, io.LimitReader(resp.Body, 1<<16))
	if resp.StatusCode >= 400 && resp.StatusCode < 500 && body != nil {
		return turnedDown{resp.Status}
	}
	if resp.StatusCode != http.StatusOK {
		return errors.New("the service said " + resp.Status)
	}
	return nil
}

// shareLogs looks whether the service is there, for the light, and sends what's new in the folder. It goes on where it stopped.
// When the service doesn't want them it waits for an hour, and when it can't be reached until it's back.
func (a *app) shareLogs(ctx context.Context) {
	if shareAt == "" || !a.sharing.TryLock() {
		return
	}
	defer a.sharing.Unlock()
	a.mu.Lock()
	on, link := a.s.Share, a.link
	a.mu.Unlock()
	if !on {
		a.setLink("")
		a.lookNext = time.Time{}
		return
	}
	if link == "" {
		a.setLink(linkTrying)
	}
	if now := time.Now(); !now.Before(a.lookNext) {
		if a.askShare(ctx, "/v1/up", nil) != nil {
			a.lookNext = now.Add(lookSooner)
			a.setLink(linkRed)
			return
		}
		a.lookNext = now.Add(lookAgain)
		if now.Before(a.shareWait) {
			a.setLink(linkWaits)
		} else {
			a.setLink(linkGreen)
		}
	} else if link == linkRed {
		return
	}
	if time.Now().Before(a.shareWait) {
		return
	}
	err := a.sendLogs(ctx)
	var no turnedDown
	switch {
	case err == errShareOff:
		a.setLink("")
		a.lookNext = time.Time{}
	case errors.As(err, &no):
		a.shareWait = time.Now().Add(shareAgain)
		a.setLink(linkWaits)
	case err != nil:
		a.lookNext = time.Now().Add(lookSooner)
		a.setLink(linkRed)
	default:
		a.setLink(linkGreen)
	}
}

// setLink is for the light. It can't be lit when sharing was switched off in the meantime.
func (a *app) setLink(link string) {
	a.mu.Lock()
	defer a.mu.Unlock()
	if !a.s.Share {
		link = ""
	}
	if a.link != link {
		a.link = link
		a.bump()
	}
}

func (a *app) sendLogs(ctx context.Context) error {
	a.mu.Lock()
	on, from := a.s.Share, a.s.SharedTo
	a.mu.Unlock()
	info, err := os.Stat(filepath.Join(a.logsDir(), logLines))
	if !on || err != nil || info.Size() == from {
		return nil
	}
	a.logging.Lock() // not while lines are being added
	data, err := os.ReadFile(filepath.Join(a.logsDir(), logLines))
	a.logging.Unlock()
	if err != nil {
		return err
	}
	if from > int64(len(data)) {
		from = 0 // somebody has emptied the folder. The service knows the ones that it has already
	}
	builds := map[string]string{}
	var lines []string
	there, fights, size, at := map[string]bool{}, 0, 0, int64(0)
	send := func() error {
		a.mu.Lock()
		on, key := a.s.Share, a.s.ShareKey
		a.mu.Unlock()
		if !on {
			return errShareOff
		}
		if fights > 0 {
			if err := a.askShare(ctx, "/v1/logs", map[string]any{"key": key, "lines": lines}); err != nil {
				return err
			}
		}
		a.change(func() {
			if a.s.Share && a.s.ShareKey == key {
				a.s.SharedTo = at
				if fights > 0 {
					a.sharedAt = time.Now()
				}
				a.save()
			}
		})
		lines, there, fights, size = nil, map[string]bool{}, 0, 0
		return nil
	}
	for rest := data; len(rest) > 0; {
		end := bytes.IndexByte(rest, '\n')
		if end < 0 {
			break
		}
		line := rest[:end]
		rest = rest[end+1:]
		one, ok := readLogLine(line)
		if ok && one.Kind == "setup" {
			builds[one.Setup] = string(line)
		}
		if next := at + int64(end) + 1; next <= from {
			at = next
			continue
		}
		build := builds[one.Setup]
		if ok && one.Kind == "fight" && build != "" && time.Since(time.Unix(one.At, 0)) < shareDays*24*time.Hour {
			if fights == shareFights || size+len(line)+len(build) > shareBytes {
				if err := send(); err != nil {
					return err
				}
			}
			if !there[one.Setup] {
				there[one.Setup] = true
				lines, size = append(lines, build), size+len(build)
			}
			lines, size, fights = append(lines, onlyDay(string(line))), size+len(line), fights+1
		}
		at += int64(end) + 1
	}
	return send()
}

// setShare is the answer to the notice, and the switch in the settings. The key is made the first time.
func (a *app) setShare(on bool) error {
	if on && shareAt == "" {
		return errors.New("sharing isn't there yet")
	}
	a.change(func() {
		if on {
			a.makeShareKey()
		}
		a.s.Share, a.s.ShareSaid = on, true
		if !on {
			a.link = ""
		} else if a.link == "" {
			a.link = linkTrying
		}
		a.save()
	})
	return nil
}

// makeShareKey makes the key when there is none yet. mu has to be held.
func (a *app) makeShareKey() {
	if a.s.ShareKey == "" {
		key := make([]byte, 32)
		rand.Read(key)
		a.s.ShareKey, a.s.SharedTo, a.s.ErrorsSent = hex.EncodeToString(key), 0, nil
	}
}

// forgetShared lets the service delete everything that came from here, and switches sharing off.
func (a *app) forgetShared() {
	a.change(func() {
		a.s.Share, a.s.Errors, a.link = false, false, ""
		a.save()
	})
	a.queue("", "Deleting what you have shared", func(ctx context.Context) error {
		a.sharing.Lock() // what's on its way has to get there first
		defer a.sharing.Unlock()
		a.mu.Lock()
		key := a.s.ShareKey
		a.mu.Unlock()
		if key == "" {
			return nil
		}
		if err := a.askShare(ctx, "/v1/delete", map[string]any{"key": key}); err != nil {
			return err
		}
		a.change(func() {
			if a.s.ShareKey == key {
				a.s.ShareKey, a.s.SharedTo, a.s.Share, a.s.Errors, a.s.ErrorsSent = "", 0, false, false, nil
			}
			a.save()
		})
		a.note("ok", "What you have shared is deleted, and sharing is off.")
		return nil
	})
}

// shareSample is the newest fight, the way it would be sent.
func shareSample(lines []string) string {
	for i := len(lines) - 1; i >= 0; i-- {
		if strings.HasPrefix(lines[i], `{"kind":"fight"`) {
			return onlyDay(lines[i])
		}
	}
	return ""
}
