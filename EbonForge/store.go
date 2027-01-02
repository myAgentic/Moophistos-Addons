package main

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"time"
)

// What the launcher remembers, in one file: settings.json in its own folder, never in the game's.

type installed struct {
	Name    string                       `json:"name"`
	Repo    string                       `json:"repo,omitempty"` // empty for addons from a zip file
	Branch  bool                         `json:"branch,omitempty"`
	Version string                       `json:"version"`
	Label   string                       `json:"label"`
	When    time.Time                    `json:"when"`
	Auto    bool                         `json:"auto"`
	Skip    []string                     `json:"skip,omitempty"` // parts that are not wanted
	Folders map[string]map[string]uint32 `json:"folders"`        // folder -> file -> checksum when it was written
	LeftOut []string                     `json:"leftOut,omitempty"`
	Checked bool                         `json:"checked,omitempty"` // it went through the safety check
	Scanned bool                         `json:"scanned,omitempty"` // and the antivirus had nothing against it
	Agreed  []string                     `json:"agreed,omitempty"`  // what the check found, and somebody installed it anyway
	Can     []string                     `json:"can,omitempty"`
	Held    *heldBack                    `json:"held,omitempty"`
}

// heldBack is an update that the safety check stopped.
type heldBack struct {
	Version string   `json:"version"`
	Why     []string `json:"why"`
}

type logLine struct {
	When time.Time `json:"when"`
	Kind string    `json:"kind"` // ok, note or bad
	Text string    `json:"text"`
}

type settings struct {
	Accepted   time.Time             `json:"accepted"` // when the warning was accepted
	Game       string                `json:"game"`
	Play       string                `json:"play"`
	Command    string                `json:"command,omitempty"` // your own way to start the game, on Linux
	Auto       bool                  `json:"auto"`
	NoLogs     bool                  `json:"nologs,omitempty"`     // leave the fights of Moo's Meter where they are, see logs.go
	Share      bool                  `json:"share,omitempty"`      // send them to Moophisto's service, see share.go
	ShareSaid  bool                  `json:"sharesaid,omitempty"`  // the notice about that was read, and answered
	ShareKey   string                `json:"sharekey,omitempty"`   // says which ones there are yours
	SharedTo   int64                 `json:"sharedto,omitempty"`   // so much of the file has been sent
	Errors     bool                  `json:"errors,omitempty"`     // send the errors of Moophisto's addons, see errors.go
	ErrorsSaid bool                  `json:"errorssaid,omitempty"` // the notice about that was read, and answered
	Silence    bool                  `json:"silence,omitempty"`    // STFU, see silence.go
	SilenceIn  string                `json:"silencein,omitempty"`  // the game folder that has the silent files
	ErrorsSent map[string]int        `json:"errorssent,omitempty"` // which ones were sent, and how often they had come by then
	Addons     map[string]*installed `json:"addons"`
	Removed    []removedAddon        `json:"removed,omitempty"`
	Log        []logLine             `json:"log"`
	Copies     []string              `json:"copies,omitempty"` // where EbonForge was started from, the newest first, see older.go
	Keep       []string              `json:"keep,omitempty"`   // older ones that shall stay
}

const keepLog = 200

func loadSettings(file string) (*settings, error) {
	s := &settings{Auto: true, Addons: map[string]*installed{}}
	data, err := os.ReadFile(file)
	if errors.Is(err, os.ErrNotExist) {
		return s, nil
	}
	if err == nil {
		err = json.Unmarshal(data, s)
	}
	if err != nil {
		// keep the broken file for a look, and start over rather than not at all
		os.Rename(file, file+".broken")
		return &settings{Auto: true, Addons: map[string]*installed{}}, err
	}
	if s.Addons == nil {
		s.Addons = map[string]*installed{}
	}
	return s, nil
}

func (s *settings) save(file string) error {
	if len(s.Log) > keepLog {
		s.Log = s.Log[len(s.Log)-keepLog:]
	}
	data, err := json.MarshalIndent(s, "", " ")
	if err != nil {
		return err
	}
	return writeFile(file, data)
}

// writeFile replaces a file as a whole, so a crash never leaves half of it.
func writeFile(file string, data []byte) error {
	if err := os.MkdirAll(filepath.Dir(file), 0o755); err != nil {
		return err
	}
	fresh := file + ".new"
	if err := os.WriteFile(fresh, data, 0o644); err != nil {
		return err
	}
	return os.Rename(fresh, file)
}
