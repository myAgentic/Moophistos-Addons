package main

import (
	"errors"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"
)

// Whoever wants to help with better builds can send their fight logs to Moophisto. EbonForge only makes the file, the
// player sends it. Of the time it has only the day, and nothing in it is a name of a player.

const (
	sendName   = "Send to Moophisto "
	sendAtMost = 8 << 20 // Discord takes files up to 10 MB. With more than that the oldest fights stay out
)

var lineTime = regexp.MustCompile(`"at":([0-9]+)`)

// onlyDay makes the time of a fight a day.
func onlyDay(line string) string {
	at := lineTime.FindStringSubmatchIndex(line)
	if at == nil {
		return line
	}
	n, _ := strconv.ParseInt(line[at[2]:at[3]], 10, 64)
	return line[:at[2]] + strconv.FormatInt(n-n%86400, 10) + line[at[3]:]
}

// linesToSend are the newest fights that fit, each build before its first fight.
func linesToSend(all []string, most int) (lines []string, fights int) {
	builds, used := map[string]string{}, map[string]bool{}
	for _, line := range all {
		if one, ok := readLogLine([]byte(line)); ok && one.Kind == "setup" {
			builds[one.Setup] = line
		}
	}
	size := 0
	for i := len(all) - 1; i >= 0; i-- {
		one, ok := readLogLine([]byte(all[i]))
		build := builds[one.Setup]
		if !ok || one.Kind != "fight" || build == "" {
			continue
		}
		more := len(all[i]) + 1
		if !used[one.Setup] {
			more += len(build) + 1
		}
		if size += more; size > most {
			break
		}
		if !used[one.Setup] {
			used[one.Setup] = true
			lines = append([]string{build}, lines...)
		}
		lines = append(lines, onlyDay(all[i]))
		fights++
	}
	return lines, fights
}

// fileToSend makes the file and shows its folder. The one from the last time goes, so that nobody sends that one.
func (a *app) fileToSend(now time.Time) (string, error) {
	a.keepFights()
	a.logging.Lock()
	defer a.logging.Unlock()
	data, err := os.ReadFile(filepath.Join(a.logsDir(), logLines))
	if err != nil && !os.IsNotExist(err) {
		return "", err
	}
	lines, fights := linesToSend(strings.Split(string(data), "\n"), sendAtMost)
	if fights == 0 {
		return "", errors.New("there are no fights yet. Play with Moo's Meter on, then log out or /reload")
	}
	old, _ := os.ReadDir(a.logsDir())
	for _, e := range old {
		if strings.HasPrefix(e.Name(), sendName) && strings.HasSuffix(e.Name(), ".jsonl") {
			os.Remove(filepath.Join(a.logsDir(), e.Name()))
		}
	}
	file := filepath.Join(a.logsDir(), sendName+now.Format("2006-01-02")+".jsonl")
	return file, writeFile(file, []byte(strings.Join(lines, "\n")+"\n"))
}
