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

func TestShare(t *testing.T) {
	type upload struct {
		Key   string
		Lines []string
	}
	var got []upload
	up := 200
	status, deleted, looked := 200, "", 0
	hub := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method == "GET" {
			looked++
			w.WriteHeader(up)
			return
		}
		var one upload
		json.NewDecoder(r.Body).Decode(&one)
		if status == 200 && r.URL.Path == "/v1/logs" {
			got = append(got, one)
		} else if status == 200 {
			deleted = one.Key
		}
		w.WriteHeader(status)
	}))
	defer hub.Close()
	w := newWorld(t)
	real := shareAt
	shareAt = ""
	if (&server{app: w.app}).setShare(true) == nil {
		t.Error("sharing without a service")
	}
	shareAt = hub.URL
	defer func(at string) { shareAt = at }(real)
	now := time.Now().Unix()
	put := func(fights ...int64) {
		dir := filepath.Join(w.app.s.Game, "WTF", "Account", "ONE", "SavedVariables")
		os.MkdirAll(dir, 0o755)
		os.WriteFile(filepath.Join(dir, "BullNecessities.lua"), []byte(logFile(fights...)), 0o644)
		w.app.keepFights()
		w.app.shareLogs(context.Background())
	}
	put(now-100, now-50)
	w.is("nothing goes out by itself", fmt.Sprint(len(got))+w.app.s.ShareKey, "0")
	w.is("nobody even asks for the service, and the light is out", fmt.Sprint(looked, w.app.link, w.app.s.ShareSaid), "0false")
	w.app.setShare(true)
	w.is("it's trying", w.app.link, linkTrying)
	put(now-100, now-50, now-200*86400)
	w.is("one upload", fmt.Sprint(len(got), len(got[0].Lines), len(got[0].Key)), "1 3 64")
	w.is("the build first, and then only the day", strings.Join(got[0].Lines, "\n"), aBuild+"\n"+onlyDay(fmt.Sprintf(aFight, now-100))+"\n"+onlyDay(fmt.Sprintf(aFight, now-50)))
	if strings.Contains(strings.Join(got[0].Lines, ""), fmt.Sprint(now-50)) {
		t.Error("the time is in it")
	}
	w.is("green", fmt.Sprint(w.app.link, looked, w.app.sharedAt.IsZero(), w.app.s.ShareSaid), "green1 false true")
	put(now-100, now-50)
	w.is("not a second time", fmt.Sprint(len(got)), "1")
	status = 429
	put(now - 40)
	status = 200
	put(now - 30)
	w.is("when it's too much it waits", fmt.Sprint(len(got), w.app.link), "1waits")
	w.app.shareWait, status = time.Time{}, 503
	put(now - 30)
	status = 200
	put(now - 30)
	w.is("red after an error", fmt.Sprint(len(got), w.app.link), "1red")
	w.app.lookNext, up = time.Time{}, 503
	put(now - 30)
	w.is("still red", fmt.Sprint(len(got), w.app.link), "1red")
	w.app.lookNext, up = time.Time{}, 200
	put(now - 30)
	w.is("and then goes on with the build", fmt.Sprint(len(got), len(got[1].Lines), w.app.link), "2 3green")
	var many []int64
	for i := range int64(60) {
		many = append(many, now-1000-i)
	}
	put(many...)
	w.is("in parts", fmt.Sprint(len(got), len(got[2].Lines), len(got[3].Lines), len(got[4].Lines)), "5 26 26 11")
	w.app.setShare(false)
	put(now - 20)
	n := looked
	w.app.lookNext = time.Time{}
	put(now - 20)
	w.is("off is off, and the light is out", fmt.Sprint(len(got), looked-n, "["+w.app.link+"]"), "5 0[]")
	key := w.app.s.ShareKey
	w.app.forgetShared()
	w.wait()
	w.is("deleted with the same key, and it's forgotten", fmt.Sprintf("%v [%s] %v", deleted == key, w.app.s.ShareKey, w.app.s.Share), "true [] false")
}
