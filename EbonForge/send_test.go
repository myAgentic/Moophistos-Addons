package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestFileToSend(t *testing.T) {
	w := newWorld(t)
	now := time.Date(2027, 1, 2, 12, 0, 0, 0, time.UTC)
	if _, err := w.app.fileToSend(now); err == nil {
		t.Error("a file without any fights")
	}
	dir := filepath.Join(w.app.s.Game, "WTF", "Account", "ONE", "SavedVariables")
	os.MkdirAll(dir, 0o755)
	os.WriteFile(filepath.Join(dir, "BullNecessities.lua"), []byte(logFile(86400*3+77, 86400*4+5)), 0o644)
	w.app.fileToSend(now.AddDate(0, 0, -1))
	file, err := w.app.fileToSend(now)
	if err != nil {
		t.Fatal(err)
	}
	data, _ := os.ReadFile(file)
	w.is("the build, then the fights with only the day", string(data), aBuild+"\n"+fmt.Sprintf(aFight, 86400*4)+"\n"+fmt.Sprintf(aFight, 86400*3)+"\n")
	files, _ := filepath.Glob(filepath.Join(w.app.logsDir(), sendName+"*"))
	w.is("only one of them", fmt.Sprint(len(files)), "1")
	if strings.Contains(string(data), "secret") {
		t.Error("something else from the saved file is in it")
	}
	t.Setenv("EBONFORGE_PRINT", "1")
	if err := (&server{app: w.app}).openThing("send", ""); err != nil {
		t.Error(err)
	}
	one := len(fmt.Sprintf(aFight, 86400)) + 1
	_, n := linesToSend([]string{aBuild, fmt.Sprintf(aFight, 86400), fmt.Sprintf(aFight, 86401)}, len(aBuild)+1+one)
	w.is("too many: the newest stay", fmt.Sprint(n), "1")
}
