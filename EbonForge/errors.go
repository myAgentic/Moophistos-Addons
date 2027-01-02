package main

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

// When something breaks in one of Moophisto's addons, the addon writes it down, and the game saves that when somebody logs
// out or reloads (Report.lua). EbonForge picks those errors up and sends them to Moophisto's service, so that they can be fixed. Like with
// the fights the window says so first, and nothing goes out before somebody has read that and said yes.
//
// An error can have anything in it: the name of a player, a line of the chat. So nothing is sent as it stands there. Every
// part is taken apart, and only what has the form of code, of a number or of the game's own words goes along.

const (
	errorsAtOnce = 40              // the service takes 50
	errorsKept   = 400             // so many are remembered as sent
	errorsDays   = 30              // older ones don't help any more
	errorsAgain  = 2 * time.Minute // when the service can't be reached
)

// ownError is an error the way it's sent. The service refuses anything else, see errors.js there.
type ownError struct {
	Addon   string `json:"addon"`            // its letter, see herds
	Version string `json:"version"`          // of the addon
	Mark    string `json:"mark"`             // the four letters that stand in a report for Discord, too
	Text    string `json:"text"`             // the file, the line and what Lua says about it
	Way     string `json:"way,omitempty"`    // which functions led there
	Hands   string `json:"hands,omitempty"`  // the variables there: numbers, yes or no, and of a text how long it is
	Before  string `json:"before,omitempty"` // which pages were opened right before, without any names
	Where   string `json:"where,omitempty"`  // the zone
	Since   int    `json:"since"`            // seconds after the login
	Count   int    `json:"count"`
	At      int64  `json:"at"` // only the day
	Forge   string `json:"forge"`
}

// id is the same for the same error in the same version. How often it came can go up.
func (e ownError) id() string {
	sum := sha256.Sum256([]byte(e.Addon + " " + e.Version + " " + e.Text))
	return hex.EncodeToString(sum[:8])
}

const (
	codeFile = `(?:[\w!.\-]+[\\/])+[\w!.\-]+\.(?:lua|xml):\d+`
	codeName = `[\w.:<>\\/]{1,80}`
)

var (
	errorPlace = regexp.MustCompile(`^(?:` + codeFile + `|\[string "[\w*:.]{1,40}"\]:\d+): `)
	// What Lua and the game say about an error. Names in single quotes are those of variables in the code. What comes after
	// the known part is cut off.
	errorWords = []*regexp.Regexp{
		regexp.MustCompile(`^attempt to (?:call|index|concatenate|compare|perform arithmetic on|get length of)(?: two)?(?: (?:global|local|field|method|upvalue) '[\w?]{1,60}'| a)?(?: \(an? [a-z]+ value\)| [a-z]+ values?\b| [a-z]+ with [a-z]+\b)?`),
		regexp.MustCompile(`^bad argument #\d+ to '[\w?.:]{1,60}'(?: \([a-z]+ expected, got [a-z ]+\))?`),
		regexp.MustCompile(`^Usage: [\w.:]{1,60}`),
		regexp.MustCompile(`^(?:<unnamed>|[\w$]{1,60}):\w{1,40}\(\)`),
		regexp.MustCompile(`^(?:stack overflow|script ran too long|not enough memory|memory allocation error|table index is (?:nil|NaN)|'for' (?:initial value|limit|step) must be a number|invalid order function for sorting|invalid key to 'next'|invalid option|invalid capture index|invalid pattern capture|malformed pattern|unfinished capture|unfinished string|missing '\[' after '%f' in pattern|string slice too long|unable to dump given function|error in error handling|C stack overflow|too many results to unpack|wrong number of arguments to '\w{1,40}'|number has no integer representation)`),
	}
	errorStopped = regexp.MustCompile(`^[\w.:]{1,80}(?:\(\))? was stopped by the game$`)
	errorVendor  = regexp.MustCompile(`^The vendor's window can't be seen: page \w+, visible \w+, the game's one \w+, alpha [\d.]+$`)
	wayStep      = regexp.MustCompile(`^[\w!.\-]+[\\/][\w!.\-]+\.lua:\d+(?: ` + codeName + `)?$`)
	handValue    = regexp.MustCompile(`^[A-Za-z_]\w{0,40}=(?:-?\d{1,15}(?:\.\d{0,15})?(?:e[+-]?\d{1,3})?|true|false|nil|table|frame|text\(\d{1,9}\))$`)
	beforeStep   = regexp.MustCompile(`^(\d\d:\d\d:\d\d )?(?:(page [a-z0-9]{1,20})|(click) .*|(a fight begins|the fight is over|auction house|bank|mailbox|vendor|trade|dead|profession)|(comes) to .*)$`)
	zoneName     = regexp.MustCompile(`^[\p{L}\p{M}\p{N} '’:,.()\-]{1,120}$`)
	addonVersion = regexp.MustCompile(`^[0-9.]{1,12}$`)
	herdThere    = regexp.MustCompile(`\["herd"\]\s*=\s*\{`)
	allDigits    = regexp.MustCompile(`[0-9]+`)
)

func cleanText(text string) string {
	if errorStopped.MatchString(text) || errorVendor.MatchString(text) {
		return text
	}
	place := errorPlace.FindString(text)
	rest := text[len(place):]
	for _, words := range errorWords {
		if known := words.FindString(rest); known != "" {
			if len(known) < len(rest) {
				known += " ..."
			}
			return place + known
		}
	}
	return place + "(other words)"
}

// keepParts takes a list apart and only keeps the parts that are in order.
func keepParts(text, between string, good *regexp.Regexp) string {
	var parts []string
	for _, part := range strings.Split(text, between) {
		if good.MatchString(part) {
			parts = append(parts, part)
		}
	}
	return strings.Join(parts, between)
}

// cleanBefore leaves out what a button said and the time. A button can have the name of a player on it.
func cleanBefore(text string) string {
	var parts []string
	for _, part := range strings.Split(text, ", ") {
		if found := beforeStep.FindStringSubmatch(part); found != nil {
			for _, words := range found[2:] {
				if words == "comes" {
					words = "comes to another zone"
				}
				if words != "" {
					parts = append(parts, words)
				}
			}
		}
	}
	return strings.Join(parts, ", ")
}

// errorMark is the same as Mark in Report.lua
func errorMark(text string) string {
	value := 7
	for _, c := range []byte(allDigits.ReplaceAllString(text, "0")) {
		value = (value*31 + int(c)) % 65521
	}
	return fmt.Sprintf("%04X", value)
}

// savedErrors returns the errors in a file that the game has saved. whole is false while the game is still writing it.
func savedErrors(text string, now time.Time) (list []ownError, whole bool) {
	herd := savedTable(text, "herd")
	if herd == "" {
		return nil, !herdThere.MatchString(text)
	}
	letters := map[string]bool{}
	for _, letter := range herds {
		letters[letter] = true
	}
	for _, one := range tableRows(savedTable(herd, "troubles")) {
		at, _ := strconv.ParseInt(one["at"], 10, 64)
		if !letters[one["letter"]] || one["text"] == "" || at > now.Unix()+86400 || at < now.Unix()-errorsDays*86400 {
			continue
		}
		number := func(name string, low, high int) int {
			n, _ := strconv.Atoi(one[name])
			return min(max(n, low), high)
		}
		e := ownError{Addon: one["letter"], Version: one["version"], Mark: errorMark(one["text"]), Text: cleanText(one["text"]), Way: keepParts(one["way"], " < ", wayStep), Hands: keepParts(one["hands"], " ", handValue),
			Before: cleanBefore(one["before"]), Where: one["where"], Since: number("since", 0, 1e7), Count: number("count", 1, 1e6), At: at - at%86400, Forge: appVersion}
		if !addonVersion.MatchString(e.Version) {
			e.Version = "0"
		}
		if !zoneName.MatchString(e.Where) {
			e.Where = ""
		}
		list = append(list, e)
	}
	return list, true
}

var rowKey = regexp.MustCompile(`^\["(\w+)"\]\s*=\s*`)
var rowValue = regexp.MustCompile(`^-?[0-9][0-9.e+\-]*`)

// tableRows reads a list of small tables: the texts and numbers in each, by their names.
func tableRows(text string) (rows []map[string]string) {
	depth := 0
	for i := 0; i < len(text); {
		switch c := text[i]; {
		case c == '{':
			if depth++; depth == 1 {
				rows = append(rows, map[string]string{})
			}
			i++
		case c == '}':
			depth--
			i++
		case c == '"':
			_, i, _ = quoted(text, i)
		case c == '[' && depth == 1:
			key := rowKey.FindStringSubmatch(text[i:])
			if key == nil {
				i++
				continue
			}
			i += len(key[0])
			if i < len(text) && text[i] == '"' {
				var value string
				value, i, _ = quoted(text, i)
				rows[len(rows)-1][key[1]] = value
			} else if value := rowValue.FindString(text[i:]); value != "" {
				rows[len(rows)-1][key[1]] = value
				i += len(value)
			}
		default:
			i++
		}
	}
	return rows
}

// lookForErrors reads what the addons have saved. Only a file that has changed since the last time is read.
func (a *app) lookForErrors() {
	a.mu.Lock()
	game := a.s.Game
	a.mu.Unlock()
	if game == "" || shareAt == "" {
		return
	}
	a.erring.Lock()
	defer a.erring.Unlock()
	if a.errGame != game {
		a.errGame, a.errFiles = game, map[string]errorFile{}
	}
	there, fresh := map[string]errorFile{}, false
	for folder := range herds {
		for _, file := range savedFiles(game, folder+".lua") {
			info, err := os.Stat(file)
			if err != nil || info.IsDir() || info.Size() > savedAtMost {
				continue
			}
			was := a.errFiles[file]
			stamp := fmt.Sprint(info.Size(), info.ModTime().UnixNano())
			if was.stamp != stamp {
				if data, err := os.ReadFile(file); err == nil {
					if list, whole := savedErrors(string(data), time.Now()); whole {
						was, fresh = errorFile{stamp, list}, true
					}
				}
			}
			there[file] = was
		}
	}
	if !fresh && len(there) == len(a.errFiles) {
		return
	}
	a.errFiles = there
	all := map[string]ownError{}
	for _, file := range there {
		for _, one := range file.list {
			if was, ok := all[one.id()]; !ok || one.Count > was.Count {
				all[one.id()] = one
			}
		}
	}
	list := make([]ownError, 0, len(all))
	for _, one := range all {
		list = append(list, one)
	}
	sort.Slice(list, func(i, j int) bool {
		return list[i].At > list[j].At || list[i].At == list[j].At && list[i].id() < list[j].id()
	})
	a.change(func() { a.errs = list })
}

type errorFile struct {
	stamp string
	list  []ownError
}

// setErrors is the answer to the notice, and the switch in the settings.
func (a *app) setErrors(on bool) error {
	if on && shareAt == "" {
		return errors.New("sharing isn't there yet")
	}
	a.change(func() {
		if on {
			a.makeShareKey()
		}
		a.s.Errors, a.s.ErrorsSaid = on, true
		a.save()
	})
	return nil
}

// shareErrors sends the errors that are new, and those that came again.
func (a *app) shareErrors(ctx context.Context) {
	if shareAt == "" || !a.sharing.TryLock() {
		return
	}
	defer a.sharing.Unlock()
	if time.Now().Before(a.errWait) {
		return
	}
	for {
		a.mu.Lock()
		on, key := a.s.Errors, a.s.ShareKey
		var next []ownError
		for _, one := range a.errs {
			if a.s.ErrorsSent[one.id()] < one.Count && len(next) < errorsAtOnce {
				next = append(next, one)
			}
		}
		a.mu.Unlock()
		if !on || key == "" || len(next) == 0 {
			return
		}
		if err := a.askShare(ctx, "/v1/errors", map[string]any{"key": key, "errors": next}); err != nil {
			a.errWait = time.Now().Add(errorsAgain)
			if no := (turnedDown{}); errors.As(err, &no) {
				a.errWait = time.Now().Add(shareAgain)
			}
			return
		}
		a.change(func() {
			if a.s.ShareKey != key {
				return
			}
			sent := map[string]int{}
			if len(a.s.ErrorsSent) < errorsKept {
				sent = a.s.ErrorsSent
			} else { // only those that are still there
				for _, one := range a.errs {
					if n := a.s.ErrorsSent[one.id()]; n > 0 {
						sent[one.id()] = n
					}
				}
			}
			if sent == nil {
				sent = map[string]int{}
			}
			for _, one := range next {
				sent[one.id()] = one.Count
			}
			a.s.ErrorsSent = sent
			a.save()
		})
	}
}

// errorSample is the newest error, the way it would be sent.
func errorSample(list []ownError) string {
	if len(list) == 0 {
		return ""
	}
	line, _ := json.MarshalIndent(list[0], "", "  ")
	return string(line)
}
