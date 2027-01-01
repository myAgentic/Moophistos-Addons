package main

import (
	"encoding/csv"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

const (
	aBuild = `{"kind":"setup","v":1,"setup":"12345","class":"MAGE","talents":"0/51/20","echoes":[[7,"Moo \"Loud\"",[0,2,1,0,0]],[9,"=Cow()",[1,0,0,0,0]]],"gear":[]}`
	aFight = `{"kind":"fight","v":1,"at":%d,"char":"abcdefghij","setup":"12345","changed":false,"test":false,"class":"MAGE","level":80,"gear":212.5,"torment":3,"zone":"Naxxramas","players":5,"target":"=Patchwerk","boss":true,"killed":true,"seconds":60,"damage":120000,"dps":2000,"share":0.25,"auras":[[42995,"Arcane Intellect",0,0,60,1,1],[7386,"Sunder Armor",1,1,15,5,0]],"sources":[{"name":"Fireball","damage":90000}]}`
)

// asSaved is what the game makes of a text
func asSaved(text string) string {
	return `"` + strings.NewReplacer(`\`, `\\`, `"`, `\"`).Replace(text) + `"`
}

func logFile(fights ...int64) string {
	text := "\nBullNecessitiesDB = {\n\t[\"whispers\"] = {\n\t\t\"a secret\", -- [1]\n\t\t" + asSaved(fmt.Sprintf(aFight, 666)) + ", -- [2]\n\t},\n}\nBullNecessitiesLogs = {\n\t[\"fights\"] = {\n"
	for _, at := range fights {
		text += "\t\t{\n\t\t\t[\"name\"] = \"a } in \\\" a name\",\n\t\t\t[\"text\"] = " + asSaved(fmt.Sprintf(aFight, at)) + ",\n\t\t},\n"
	}
	return text + "\t},\n\t[\"setups\"] = {\n\t\t[\"12345\"] = " + asSaved(aBuild) + ",\n\t\t[\"1\"] = \"{\\\"kind\\\":\\\"setup\\\",\\\"set\",\n\t},\n\t[\"version\"] = 1,\n}\nBullNecessitiesOther = {\n\t" + asSaved(fmt.Sprintf(aFight, 777)) + ",\n}\n"
}

func TestFightLogs(t *testing.T) {
	w := newWorld(t)
	game := w.app.s.Game
	put := func(account, text string) {
		dir := filepath.Join(game, "WTF", "Account", account, "SavedVariables")
		os.MkdirAll(dir, 0o755)
		os.WriteFile(filepath.Join(dir, "BullNecessities.lua"), []byte(text), 0o644)
	}
	read := func(name string) string {
		data, _ := os.ReadFile(filepath.Join(w.app.logsDir(), name))
		return string(data)
	}
	w.app.keepFights()
	if _, err := os.Stat(w.app.logsDir()); err == nil {
		t.Error("a folder without any fights")
	}
	first := aBuild + "\n" + fmt.Sprintf(aFight, 1000) + "\n" + fmt.Sprintf(aFight, 2000) + "\n"
	put("ONE", logFile(2000, 1000))
	w.app.keepFights()
	w.is("the lines, the oldest first, and nothing else from that file", read(logLines), first)
	rows, err := csv.NewReader(strings.NewReader(strings.TrimPrefix(read(logTable), "\ufeff"))).ReadAll()
	if err != nil || len(rows) != 3 {
		t.Fatal(err, rows)
	}
	w.is("the table", strings.Join(rows[1][1:], "|"), `abcdefghij|MAGE|80|213|3|Naxxramas|'=Patchwerk|yes|no|yes|no|5|60|120000|2000|25|12345|0/51/20|Moo "Loud" x3; =Cow() x1|Fireball 75%|Arcane Intellect 100%; Sunder Armor (target) 25%`)
	w.is("the newest is on top", rows[1][0], time.Unix(2000, 0).Format("2006-01-02 15:04"))

	// the addon has dropped an old one, there's a new one, and a second account with the same build
	put("ONE", logFile(3000, 2000))
	put("TWO", logFile(1500))
	w.app.keepFights()
	w.is("only the new ones are added", read(logLines), first+fmt.Sprintf(aFight, 3000)+"\n"+fmt.Sprintf(aFight, 1500)+"\n")
	w.is("the number", fmt.Sprint(w.app.fights), "4")

	// the game is still writing
	all := logFile(4000)
	put("ONE", all[:strings.Index(all, "setups")])
	w.app.keepFights()
	w.is("half a file is left alone", fmt.Sprint(w.app.fights), "4")
	put("ONE", all)
	w.app.keepFights()
	w.is("and read when it's whole", fmt.Sprint(w.app.fights), "5")

	// a new start, and the last line was cut off by a crash
	lines := read(logLines)
	os.WriteFile(filepath.Join(w.app.logsDir(), logLines), []byte(lines[:len(lines)-9]), 0o644)
	os.Remove(filepath.Join(w.app.logsDir(), logTable))
	w.app.logStamps = nil
	w.app.keepFights()
	w.is("the cut one is there again", fmt.Sprint(w.app.fights, strings.Count(read(logLines), fmt.Sprintf(aFight, 4000)+"\n")), "5 1")
	if read(logTable) == "" {
		t.Error("the table isn't made again")
	}

	s := &server{app: w.app}
	if err := s.set("logs", "", "", false); err != nil {
		t.Fatal(err)
	}
	put("ONE", logFile(5000))
	w.app.keepFights()
	w.is("switched off", fmt.Sprint(w.app.fights), "5")
	back, _ := loadSettings(filepath.Join(w.app.dir, "settings.json"))
	w.is("and it stays off", fmt.Sprint(back.NoLogs), "true")
}
