package main

import (
	"bytes"
	"context"
	_ "embed"
	"encoding/binary"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"
)

// STFU, Silence The File Update: the bosses of the raids and of the Violet Hold keep their mouths shut. The game takes a sound that lies
// loose in its folder Data before the one in its archives, so silent files under the same names are all it takes. The game's
// own files stay as they are, and above all nobody touches its archives: the server compares some of those.
//
// An update by Ebonhold's launcher may take such files away again. So EbonForge looks before it starts the game and every now and then
// while it's open, and puts back what's missing. It never replaces a file that's there, and it only deletes
// those that are exactly its own.

// bossVoices has a line for each file, below Data/Sound/Creature: what bosses say, without the noises of their fights.
//
//go:embed bossvoices.txt
var bossVoices string

// loose sounds are looked for in Data and in the folder of the language. Which one counts depends on the archive that the game has
// them in, so they go into both.
var languageFolder = regexp.MustCompile(`^[a-zA-Z]{4}$`)

var languages = set("enus engb dede frfr eses esmx ruru kokr zhcn zhtw encn entw")

var silent, silentBefore = silence(1102), silence(2205) // the second one was in the zip that came before this

// silence is a sound file with nothing in it: 16 bits, one channel, 22050 a second.
func silence(samples int) []byte {
	var out bytes.Buffer
	size := uint32(samples * 2)
	out.WriteString("RIFF")
	binary.Write(&out, binary.LittleEndian, 36+size)
	out.WriteString("WAVEfmt ")
	binary.Write(&out, binary.LittleEndian, struct {
		Size           uint32
		Kind, Channels uint16
		Rate, Bytes    uint32
		Block, Bits    uint16
	}{16, 1, 1, 22050, 44100, 2, 16})
	out.WriteString("data")
	binary.Write(&out, binary.LittleEndian, size)
	out.Write(make([]byte, size))
	return out.Bytes()
}

// voiceFolders says which silent files belong into which folder. Folders that are there keep their spelling, which
// matters on Linux.
func voiceFolders(game string) map[string][]string {
	data, _ := inDir(game, "Data")
	if data == "" {
		return nil
	}
	roots := []string{data}
	entries, _ := os.ReadDir(data)
	for _, e := range entries {
		if e.IsDir() && languageFolder.MatchString(e.Name()) && languages[strings.ToLower(e.Name())] {
			roots = append(roots, filepath.Join(data, e.Name()))
		}
	}
	files := map[string][]string{}
	for _, line := range strings.Fields(strings.ReplaceAll(bossVoices, " ", "\x00")) {
		boss, file, _ := strings.Cut(strings.ReplaceAll(line, "\x00", " "), "/")
		files[boss] = append(files[boss], file)
	}
	into := func(dir, name string) string {
		if there, _ := inDir(dir, name); there != "" {
			return there
		}
		return filepath.Join(dir, name)
	}
	folders := map[string][]string{}
	for _, root := range roots {
		creature := into(into(root, "Sound"), "Creature")
		for boss, names := range files {
			folders[into(creature, boss)] = names
		}
	}
	return folders
}

// silenceBosses puts in what's missing and says how many files that were.
func silenceBosses(game string) (int, error) {
	folders, n := voiceFolders(game), 0
	if folders == nil {
		return 0, fmt.Errorf("there is no folder Data in your game folder")
	}
	for dir, names := range folders {
		there := map[string]bool{}
		entries, _ := os.ReadDir(dir)
		for _, e := range entries {
			there[strings.ToLower(e.Name())] = true
		}
		for _, name := range names {
			if there[strings.ToLower(name)] {
				continue
			}
			if err := os.MkdirAll(dir, 0o755); err != nil {
				return n, err
			}
			if err := writeFile(filepath.Join(dir, name), silent); err != nil {
				return n, err
			}
			n++
		}
	}
	return n, nil
}

// letBossesSpeak takes the silent files out again, and the folders that are empty after that.
func letBossesSpeak(game string) error {
	var failed error
	for dir, names := range voiceFolders(game) {
		ours := map[string]bool{}
		for _, name := range names {
			ours[strings.ToLower(name)] = true
			ours[strings.ToLower(name)+".new"] = true // half a file, after a crash
		}
		entries, err := os.ReadDir(dir)
		if err != nil {
			continue
		}
		for _, e := range entries {
			file := filepath.Join(dir, e.Name())
			if info, err := e.Info(); err != nil || !info.Mode().IsRegular() || !ours[strings.ToLower(e.Name())] || info.Size() > int64(len(silentBefore)) {
				continue
			}
			if data, err := os.ReadFile(file); err != nil || !bytes.Equal(data, silent) && !bytes.Equal(data, silentBefore) {
				continue
			}
			if err := os.Remove(file); err != nil {
				failed = err
			}
		}
		for up := 0; up < 3; up++ { // the boss, Creature and Sound. A folder with something in it can't be removed like this
			if os.Remove(dir) != nil {
				break
			}
			dir = filepath.Dir(dir)
		}
	}
	return failed
}

// keepSilence makes the game folder fit the checkbox. Nothing is said as long as there is nothing to do, and a problem only once. It's what is returned.
func (a *app) keepSilence() (problem string) {
	a.hushing.Lock()
	defer a.hushing.Unlock()
	a.mu.Lock()
	on, in, game := a.s.Silence, a.s.SilenceIn, a.s.Game
	a.mu.Unlock()
	var err error
	if in != "" && (!on || in != game) {
		if err = letBossesSpeak(in); err == nil {
			a.change(func() { a.s.SilenceIn = ""; a.save() })
			if !on {
				a.note("ok", "STFU is off: the silent files are out of your game folder, and the bosses speak again after the game's next start.")
			}
		}
	}
	if on && game != "" && err == nil {
		if in != game {
			a.change(func() { a.s.SilenceIn = game; a.save() }) // before the first file, so they're all found again after a crash
		}
		var n int
		n, err = silenceBosses(game)
		if n > 0 && in != game {
			a.note("ok", "STFU is on: the bosses are silent from the game's next start on.")
		} else if n > 0 && time.Since(a.hushSaid) > time.Hour {
			a.hushSaid = time.Now()
			a.note("note", "STFU: %d silent files were gone, so EbonForge has put them back.", n)
		}
	}
	said := ""
	if err != nil {
		said = plainFileError(err).Error()
	}
	if said != "" && said != a.hushError {
		a.note("bad", "STFU: %s.", strings.TrimSuffix(said, "."))
	}
	a.hushError = said
	return said
}

// setSilence is the checkbox.
func (a *app) setSilence(on bool) {
	a.change(func() { a.s.Silence = on; a.save() })
	text := "Letting the bosses speak"
	if on {
		text = "Silencing the bosses"
	}
	a.queue("", text, func(context.Context) error { a.keepSilence(); return nil })
}
