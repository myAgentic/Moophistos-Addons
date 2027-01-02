package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// errorFileOf is what the game saves for an addon with these errors, the newest first.
func errorFileOf(table string, errors ...map[string]any) string {
	text := "\n" + table + " = {\n\t[\"whispers\"] = {\n\t\t\"[\\\"herd\\\"] = { a secret\", -- [1]\n\t},\n\t[\"herd\"] = {\n\t\t[\"live\"] = {\n\t\t\t[\"at\"] = 5,\n\t\t},\n\t\t[\"troubles\"] = {\n"
	for i, one := range errors {
		text += "\t\t\t{\n"
		for key, value := range one {
			if words, ok := value.(string); ok {
				value = asSaved(words)
			}
			text += fmt.Sprintf("\t\t\t\t[\"%s\"] = %v,\n", key, value)
		}
		text += fmt.Sprintf("\t\t\t}, -- [%d]\n", i+1)
	}
	return text + "\t\t},\n\t},\n}\n"
}

func TestCleanText(t *testing.T) {
	for text, want := range map[string]string{
		`BullNecessities\Moo.lua:12: attempt to index field 'none' (a nil value)`:                   `BullNecessities\Moo.lua:12: attempt to index field 'none' (a nil value)`,
		`BullNecessities\Moo.lua:12: attempt to call a nil value`:                                   `BullNecessities\Moo.lua:12: attempt to call a nil value`,
		`MooRanks\Job.lua:7: attempt to compare number with nil`:                                    `MooRanks\Job.lua:7: attempt to compare number with nil`,
		`MooRanks\Job.lua:7: attempt to compare two nil values`:                                     `MooRanks\Job.lua:7: attempt to compare two nil values`,
		`FrostveilFinder\Core.lua:3: attempt to perform arithmetic on local 'x' (a string value)`:   `FrostveilFinder\Core.lua:3: attempt to perform arithmetic on local 'x' (a string value)`,
		`BullNecessities\Data\A.lua:1: bad argument #1 to 'format' (string expected, got no value)`: `BullNecessities\Data\A.lua:1: bad argument #1 to 'format' (string expected, got no value)`,
		`BullNecessities\A.lua:1: bad argument #2 to 'date' (invalid option Heiferlyn)`:             `BullNecessities\A.lua:1: bad argument #2 to 'date' ...`,
		`BullNecessities\A.lua:1: Usage: GetItemInfo(itemID|"name")`:                                `BullNecessities\A.lua:1: Usage: GetItemInfo ...`,
		`BullNecessities\A.lua:1: BullPage:SetPoint(): Couldn't find region named 'Heiferlyn'`:      `BullNecessities\A.lua:1: BullPage:SetPoint() ...`,
		`BullNecessities\A.lua:1: Heiferlyn said: my password is moo`:                               `BullNecessities\A.lua:1: (other words)`,
		`[string "*:OnClick"]:1: attempt to call global 'Moo' (a nil value)`:                        `[string "*:OnClick"]:1: attempt to call global 'Moo' (a nil value)`,
		`[string "/w Heiferlyn hi"]:1: attempt to call global 'Moo' (a nil value)`:                  `(other words)`,
		`C:\Users\Heiferlyn\AddOns\BullNecessities\A.lua:1: stack overflow`:                         `(other words)`,
		`UseAction() was stopped by the game`:                                                       `UseAction() was stopped by the game`,
		`The vendor's window can't be seen: page true, visible 1, the game's one nil, alpha 0`:      `The vendor's window can't be seen: page true, visible 1, the game's one nil, alpha 0`,
		`BullNecessities\A.lua:1: attempt to call a nil value and Heiferlyn`:                        `BullNecessities\A.lua:1: attempt to call a nil value ...`,
	} {
		if got := cleanText(text); got != want {
			t.Errorf("%s\nbecame %s\ninstead of %s", text, got, want)
		}
	}
	// the same number as in the game: Mark in Report.lua
	if got := errorMark("a1") + errorMark("a22"); got[:4] != got[4:] {
		t.Error("the mark depends on the line", got)
	}
}

func TestErrors(t *testing.T) {
	type upload struct {
		Key    string
		Errors []map[string]any
	}
	var got []upload
	status, deleted := 200, ""
	hub := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var one upload
		json.NewDecoder(r.Body).Decode(&one)
		if status == 200 && r.URL.Path == "/v1/errors" {
			got = append(got, one)
		} else if r.URL.Path == "/v1/delete" {
			deleted = one.Key
		}
		w.WriteHeader(status)
	}))
	defer hub.Close()
	w := newWorld(t)
	defer func(at string) { shareAt = at }(shareAt)
	shareAt = hub.URL
	now := time.Now().Unix()
	put := func(account, name, text string) {
		dir := filepath.Join(w.app.s.Game, "WTF", "Account", account, "SavedVariables")
		os.MkdirAll(dir, 0o755)
		os.WriteFile(filepath.Join(dir, name), []byte(text), 0o644)
	}
	look := func() {
		w.app.lookForErrors()
		w.app.shareErrors(context.Background())
	}
	bug := func(n, count int) map[string]any {
		return map[string]any{"letter": "B", "version": "1.8", "text": fmt.Sprintf(`BullNecessities\Moo.lua:%d: attempt to index field 'none' (a nil value)`, n), "count": count, "at": now - int64(n), "since": 61,
			"way": `BullNecessities\Moo.lua:12 Go < Omen\Omen.lua:3 <Omen\Omen.lua:1> < Heiferlyn was here`, "hands": `gold=12 who=text(9) list=table x=1e+20 secret=Heiferlyn "moo"`, "where": "Dalaran (party), in a fight",
			"before": "19:03:01 page tomes, 19:03:02 click Invite Heiferlyn, 19:03:03 comes to Dalaran, 19:03:04 a fight begins, 19:03:05 whispers Heiferlyn", "name": "Heiferlyn"}
	}
	put("ONE", "BullNecessities.lua", errorFileOf("BullNecessitiesDB", bug(1, 1), bug(2, 3)))
	put("TWO", "MooRanks.lua", errorFileOf("MooRanksDB", map[string]any{"letter": "M", "text": "moo", "at": now - 90*86400}, map[string]any{"letter": "Z", "text": "theirs", "at": now}))
	look()
	w.is("nothing goes out by itself, but they're found", fmt.Sprint(len(got), len(w.app.errs), w.app.s.ErrorsSaid, "["+w.app.s.ShareKey+"]"), "0 2 false[]")
	w.app.setErrors(true)
	look()
	w.is("one upload with both, and a key", fmt.Sprint(len(got), len(got[0].Errors), len(got[0].Key), w.app.s.Share), "1 2 64 false")
	all, _ := json.Marshal(got)
	if strings.Contains(string(all), "Heiferlyn") {
		t.Error("a name is in it", string(all))
	}
	first := w.app.errs[0]
	for what, pair := range map[string][2]string{"way": {first.Way, `BullNecessities\Moo.lua:12 Go < Omen\Omen.lua:3 <Omen\Omen.lua:1>`}, "hands": {first.Hands, "gold=12 who=text(9) list=table x=1e+20"}, "before": {first.Before, "page tomes, click, comes to another zone, a fight begins"},
		"where": {first.Where, "Dalaran (party), in a fight"}, "only the day": {fmt.Sprint(first.At % 86400), "0"}, "version": {first.Version, "1.8"}} {
		w.is(what, pair[0], pair[1])
	}
	look()
	put("ONE", "BullNecessities.lua", errorFileOf("BullNecessitiesDB", bug(1, 1), bug(2, 3))+"\n")
	look()
	w.is("not a second time", fmt.Sprint(len(got)), "1")
	put("ONE", "BullNecessities.lua", errorFileOf("BullNecessitiesDB", bug(1, 4), bug(2, 3)))
	look()
	w.is("but when it came again", fmt.Sprint(len(got), len(got[1].Errors), got[1].Errors[0]["count"]), "2 1 4")
	text := errorFileOf("BullNecessitiesDB", bug(5, 1))
	put("ONE", "BullNecessities.lua", text[:len(text)-9])
	look()
	w.is("half a file waits", fmt.Sprint(len(got), len(w.app.errs)), "2 2")
	status = 503
	put("ONE", "BullNecessities.lua", text)
	look()
	status = 200
	look()
	w.is("after an error it waits", fmt.Sprint(len(got)), "2")
	w.app.errWait = time.Time{}
	look()
	w.is("and then goes on", fmt.Sprint(len(got), len(got[2].Errors)), "3 1")
	var many []map[string]any
	for i := range 100 {
		many = append(many, bug(1000+i, 1))
	}
	put("ONE", "BullNecessities.lua", errorFileOf("BullNecessitiesDB", many...))
	look()
	w.is("in parts", fmt.Sprint(len(got), len(got[3].Errors), len(got[4].Errors), len(got[5].Errors)), "6 40 40 20")
	w.app.setErrors(false)
	put("TWO", "MooRanks.lua", errorFileOf("MooRanksDB", map[string]any{"letter": "M", "version": "1.3", "text": `MooRanks\Job.lua:1: stack overflow`, "at": now}))
	look()
	w.is("off is off", fmt.Sprint(len(got), len(w.app.errs)), "6 101")
	key := w.app.s.ShareKey
	w.app.forgetShared()
	w.wait()
	w.is("deleted with the same key", fmt.Sprintf("%v [%s] %v %d", deleted == key, w.app.s.ShareKey, w.app.s.Errors, len(w.app.s.ErrorsSent)), "true [] false 0")
}
