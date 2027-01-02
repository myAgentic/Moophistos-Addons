package main

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"time"
)

// Getting rid of EbonForge itself. A program can't delete itself while it runs, so a copy of it in the temp folder does
// that as soon as this one has ended. Most uninstallers work that way.

// uninstall ends EbonForge and deletes it with everything it has saved. addons says whether the addons that it looks
// after leave the game, too.
func (s *server) uninstall(addons bool) error {
	if addons {
		var ids []string
		s.mu.Lock()
		for id := range s.s.Addons {
			ids = append(ids, id)
		}
		s.mu.Unlock()
		slices.Sort(ids)
		for _, id := range ids {
			if err := s.remove(id, nil); err != nil {
				return fmt.Errorf("not every addon could be removed, so EbonForge stays: %w", plainFileError(err))
			}
		}
	}
	s.change(func() { s.s.Silence = false; s.save() })
	if problem := s.keepSilence(); problem != "" { // nobody would know these files afterwards
		return fmt.Errorf("the silent files of STFU couldn't be removed, so EbonForge stays: %s", problem)
	}
	if leaveSystem() {
		s.leave()
		return nil
	}
	program, err := os.Executable()
	if err != nil {
		return err
	}
	helper, err := helperFrom(program)
	if err != nil {
		return err
	}
	if err := startHelper(helper, "-cleanup", program); err != nil {
		os.RemoveAll(filepath.Dir(helper))
		return fmt.Errorf("the uninstaller couldn't start: %w", err)
	}
	s.leave()
	return nil
}

// forgetHelpers deletes what earlier uninstalls have left in the temp folder. A program that still runs stays.
func forgetHelpers() {
	old, _ := filepath.Glob(filepath.Join(os.TempDir(), "EbonForge-uninstall-*"))
	for _, dir := range old {
		os.RemoveAll(dir)
	}
}

func helperFrom(program string) (string, error) {
	dir, err := os.MkdirTemp("", "EbonForge-uninstall-")
	if err != nil {
		return "", err
	}
	helper := filepath.Join(dir, "EbonForge-uninstall"+filepath.Ext(program))
	if err := copyFile(program, helper); err != nil {
		os.RemoveAll(dir)
		return "", err
	}
	return helper, os.Chmod(helper, 0o755)
}

// cleanUp is what that copy does. dir is EbonForge's own folder with its settings and saved copies.
func cleanUp(program, dir string, patience time.Duration) error {
	own, err := os.Executable()
	if err != nil || filepath.Clean(own) == filepath.Clean(program) || !sameContent(own, program) {
		return errors.New("this isn't EbonForge") // it only ever deletes the program that it is a copy of
	}
	until := time.Now().Add(patience)
	var left []string
	for _, one := range []struct {
		path string
		do   func(string) error
	}{{program, os.Remove}, {dir, os.RemoveAll}} {
		for {
			one.do(one.path)
			if _, err := os.Lstat(one.path); err != nil {
				break
			}
			if time.Now().After(until) {
				left = append(left, one.path)
				break
			}
			time.Sleep(200 * time.Millisecond) // the program or its window still has it open
		}
	}
	for !tidy(filepath.Dir(program)) && time.Now().Before(until) {
		time.Sleep(200 * time.Millisecond)
	}
	if len(left) > 0 {
		return fmt.Errorf("EbonForge is uninstalled, but something still has these open. Delete them yourself:\n\n%s", strings.Join(left, "\n"))
	}
	return nil
}

func sameContent(one, other string) bool {
	a, err := os.Open(one)
	if err != nil {
		return false
	}
	defer a.Close()
	b, err := os.Open(other)
	if err != nil {
		return false
	}
	defer b.Close()
	x, y := make([]byte, 64<<10), make([]byte, 64<<10)
	for {
		n, errA := io.ReadFull(a, x)
		m, errB := io.ReadFull(b, y)
		if !bytes.Equal(x[:n], y[:m]) {
			return false
		}
		if errA != nil || errB != nil {
			return n == m && (errors.Is(errA, io.EOF) || errors.Is(errA, io.ErrUnexpectedEOF)) && errors.Is(errB, errA)
		}
	}
}

var ownFolder = regexp.MustCompile(`(?i)^EbonForge(-[0-9.]+)?$`)

// tidy deletes what came with the program in its zip, and their folder if nothing else is in it. It only touches a
// folder that is named like the one in the zip. False means that it's worth another try.
func tidy(dir string) bool {
	if !ownFolder.MatchString(filepath.Base(dir)) {
		return true
	}
	if readme, err := os.ReadFile(filepath.Join(dir, "README.txt")); err == nil && bytes.HasPrefix(readme, []byte("EbonForge ")) {
		for _, name := range []string{"LICENSE.txt", "licenses/go-license.txt", "licenses/germania-one-license.txt", "licenses/alegreya-sans-license.txt", "licenses", "README.txt"} {
			os.Remove(filepath.Join(dir, filepath.FromSlash(name))) // a folder only goes when it's empty
		}
	}
	left, err := os.ReadDir(dir)
	return err != nil || len(left) > 0 || os.Remove(dir) == nil
}
