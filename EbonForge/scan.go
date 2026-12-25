package main

import (
	"archive/zip"
	"bytes"
	"fmt"
	"io"
	"path"
	"regexp"
	"sort"
	"strings"
)

// The safety check. Every download goes through it before anything reaches the game folder:
//
//  1. Programs that are dressed up as pictures, sounds or text are thrown out. (Files that are openly programs never get
//     this far, see pack.go.)
//  2. The antivirus on this computer looks at every file.
//  3. The addon's code is searched for tricks known from addons that steal or spy.
//
// It is a basic check. It finds what it knows, and it can't promise that an addon is harmless.

type finding struct {
	What string `json:"what"`
	File string `json:"file"`
	Line int    `json:"line"`
}

func (f finding) String() string {
	if f.Line > 0 {
		return fmt.Sprintf("%s (%s, line %d)", f.What, f.File, f.Line)
	}
	return fmt.Sprintf("%s (%s)", f.What, f.File)
}

const maxInspect = 16 << 20 // larger files are data

// what a file really is, by its first bytes
var trueKinds = []struct{ start, what string }{
	{"\x7fELF", "a Linux program"}, {"\xcf\xfa\xed\xfe", "a Mac program"}, {"\xce\xfa\xed\xfe", "a Mac program"}, {"\xca\xfe\xba\xbe", "a Mac or Java program"},
	{"PK\x03\x04", "a zip file"}, {"Rar!\x1a", "a rar file"}, {"7z\xbc\xaf\x27\x1c", "a 7z file"}, {"MSCF\x00", "a cab file"}, {"\xd0\xcf\x11\xe0\xa1\xb1", "an installer or Office file"},
	{"L\x00\x00\x00\x01\x14\x02\x00", "a shortcut"}, {"\x1bLua", "compiled code that nobody can read"}, {"\x1bLJ", "compiled code that nobody can read"}, {"MPQ\x1a", "a game patch"},
}

var insideProgram = [][]byte{[]byte("This program cannot be run in DOS mode"), []byte("This program must be run under Win")}

// disguise says what a file really is, if that isn't what its name says.
func disguise(data []byte) string {
	head := data[:min(len(data), 256)]
	if bytes.HasPrefix(head, []byte("MZ")) && bytes.IndexByte(head, 0) >= 0 {
		return "a Windows program"
	}
	for _, k := range trueKinds {
		if bytes.HasPrefix(head, []byte(k.start)) {
			return k.what
		}
	}
	for _, words := range insideProgram {
		if i := bytes.Index(data, words); i >= 0 && bytes.IndexByte(data[max(0, i-256):i], 0) >= 0 {
			return "a file with a Windows program inside"
		}
	}
	return ""
}

var (
	playerName    = regexp.MustCompile(`^\p{L}{2,12}(-[\p{L}' ]+)?$`)
	fromPlayers   = regexp.MustCompile(`^CHAT_MSG_(ADDON|WHISPER|CHANNEL|SAY|YELL|PARTY|RAID|GUILD|OFFICER|BATTLEGROUND|EMOTE)`)
	loginSetting  = regexp.MustCompile(`(?i)^\s*(set\s+)?(realmlist|patchlist|portal|accountname|realmname)\b`)
	programLink   = regexp.MustCompile(`(?i)https?://[^\s"'<>|]+\.(exe|scr|bat|cmd|msi|ps1|vbs|jar|hta|dll)\b`)
	asksPassword  = regexp.MustCompile(`(?i)\b(account|login|e-?mail|ebonhold|your)\b.{0,40}\bpassword\b|\bpassword\b.{0,30}\b(account|login|e-?mail|ebonhold)\b`)
	interfaceFile = regexp.MustCompile(`(?i)<(?:Script|Include)\s+file\s*=\s*"([^"]*)"`)
)

// Most files are plain data. These words decide which ones get read closely; plain searching is a hundred times faster
// than reading.
var worthReading = strings.Fields(`Mail Trade loadstring RunScript Guild CursorItem strchar string.char reverse strrev realm Realm REALM patchlist
	portal accountName ConsoleExec assword ASSWORD :// SendChatMessage _G[ getglobal \0 \1 \2 \3 \4 \5 \6 \7 \8 \9`)

// programs that make code unreadable leave their name
var obfuscators = strings.Fields("Luraph luraph LURAPH IronBrew Ironbrew ironbrew MoonSec Moonsec moonsec LuaObfuscator luaobfuscator AztupBrew Aztupbrew")

func containsAny(data []byte, words []string) string {
	for _, word := range words {
		if bytes.Contains(data, []byte(word)) {
			return word
		}
	}
	return ""
}

// functions that a bad addon would rather not be seen with
var delicate = set("SendMail SetSendMailMoney AcceptTrade SetTradeMoney AddTradeMoney PickupPlayerMoney RunScript loadstring DeleteCursorItem " +
	"WithdrawGuildBankMoney GuildDisband SetCVar ConsoleExec")

// what an addon can do with the functions it uses, for people
var abilities = map[string]string{
	"SendMail": "send mail", "SetSendMailMoney": "put gold into mail", "DeleteCursorItem": "delete items",
	"WithdrawGuildBankMoney": "take gold from the guild bank", "AutoStoreGuildBankItem": "take items from the guild bank", "PickupGuildBankItem": "take items from the guild bank",
	"SendChatMessage": "write in chat",
}

type report struct {
	bad []finding
	can map[string]bool
}

func (r *report) add(file string, line int, what string, args ...any) {
	f := finding{fmt.Sprintf(what, args...), file, line}
	for _, one := range r.bad { // once per file is enough
		if one.What == f.What && one.File == f.File {
			return
		}
	}
	r.bad = append(r.bad, f)
}

// inspect looks at one file of an addon.
func (r *report) inspect(file string, data []byte) {
	text := string(data)
	switch strings.ToLower(path.Ext(file)) {
	case ".lua":
		if m := containsAny(data, obfuscators); m != "" {
			r.add(file, 0, "its code went through a program that makes code unreadable (%s)", m)
		}
		if containsAny(data, worthReading) != "" {
			r.code(file, readLua(text), 0)
		}
	case ".xml":
		for _, m := range interfaceFile.FindAllStringSubmatch(text, -1) {
			r.reach(file, m[1])
		}
		if containsAny(data, worthReading) != "" {
			r.code(file, readXML(text), 0)
		}
	case ".toc":
		for _, line := range strings.Split(text, "\n") {
			if line = strings.TrimSpace(line); line != "" && line[0] != '#' {
				r.reach(file, line)
			}
		}
	}
}

// reach notices code that gets loaded from outside of the AddOns folder.
func (r *report) reach(file, other string) {
	depth := strings.Count(file, "/")
	for _, piece := range strings.Split(strings.ReplaceAll(other, `\`, "/"), "/") {
		if piece == ".." {
			depth--
		} else if piece != "." && piece != "" {
			depth++
		}
		if depth < -1 {
			r.add(file, 0, "it loads code from outside of the AddOns folder: %s", other)
			return
		}
	}
}

func (r *report) code(file string, t []token, deep int) {
	at := func(i int) token {
		if i < 0 || i >= len(t) {
			return token{}
		}
		return t[i]
	}
	alias := map[string]string{} // local mail = SendMail
	fixed := map[string]string{} // local to = "Somebody"
	varied := map[string]bool{}
	hears, runs := "", 0
	for i := range t {
		switch {
		case t[i].kind == 'n' && at(i+1).kind == '=' && at(i+2).kind != '=' && at(i-1).kind != '.' && at(i-1).kind != ':':
			value, next := at(i+2), at(i+3).kind
			if value.kind == 'n' && delicate[value.text] && next != '(' && next != '.' && next != ':' && next != '[' {
				alias[t[i].text] = value.text
			}
			if value.kind == 's' && next != '~' && len(value.text) < 60 && playerName.MatchString(value.text) && (fixed[t[i].text] == "" || fixed[t[i].text] == value.text) {
				fixed[t[i].text] = value.text
			} else if value.text != "nil" {
				varied[t[i].text] = true
			}
		case t[i].kind == 's' && strings.HasPrefix(t[i].text, "CHAT_MSG_") && fromPlayers.MatchString(t[i].text):
			hears = t[i].text
		}
	}
	for i := range t {
		one := t[i]
		if one.kind == 's' {
			r.words(file, one, delicate[one.text])
			continue
		}
		if one.kind != 'n' || at(i-1).kind == '.' || at(i-1).kind == ':' || at(i-1).text == "function" {
			continue
		}
		if one.hidden && delicate[one.text] {
			r.add(file, one.line, "it hides that it uses %s", one.text)
		}
		what := one.text
		if other := alias[what]; other != "" {
			what = other
		}
		open := at(i + 1).kind
		if open != '(' && open != 's' {
			continue
		}
		first, after := at(i+2), at(i+3)
		if open == 's' {
			first, after = at(i+1), token{kind: ')'}
		}
		whole := after.kind == ',' || after.kind == ')' // the first value stands alone, nothing gets added to it
		if name := abilities[what]; name != "" {
			r.can[name] = true
		}
		switch what {
		case "SendMail":
			to := ""
			if first.kind == 's' && whole {
				to = first.text
			} else if first.kind == 'n' && whole && !varied[first.text] {
				to = fixed[first.text]
			}
			if playerName.MatchString(to) {
				r.add(file, one.line, "it sends mail to one fixed player, %s", to)
			}
		case "AcceptTrade", "SetTradeMoney", "AddTradeMoney":
			r.add(file, one.line, "it can hand over gold or accept a trade by itself (%s)", what)
		case "GuildDisband":
			r.add(file, one.line, "it can disband your guild")
		case "SetCVar", "RegisterCVar", "ConsoleExec":
			if first.kind == 's' && loginSetting.MatchString(first.text) {
				r.add(file, one.line, "it changes where your game logs in (%s)", strings.TrimSpace(first.text))
			}
		case "loadstring", "RunScript":
			if first.kind == 's' && deep < 3 { // code inside a text: look at that, too
				if whole {
					inner := readLua(first.text)
					for k := range inner {
						inner[k].line += first.line - 1
					}
					r.code(file, inner, deep+1)
				}
			} else if name := at(i + 4); after.kind == ',' && name.kind == 's' && strings.HasPrefix(name.text, "safecall ") || caged(t, i) {
				continue // Ace's own use, or code that can't reach anything
			} else {
				runs = one.line
			}
		}
	}
	if runs == 0 {
		return
	}
	if hears != "" {
		r.add(file, runs, "it may run code that other players send it (%s)", hears)
	}
	for _, one := range t {
		if one.kind == 's' && len(one.text) > 1500 && packedText(one.text) {
			r.add(file, one.line, "it unpacks hidden code and runs it")
			break
		}
	}
}

// caged: setfenv(code, {}) comes right after loadstring, so the code only gets to see an empty table.
func caged(t []token, i int) bool {
	for j := i + 1; j < min(i+60, len(t)-5); j++ {
		if t[j].text == "setfenv" && t[j+1].kind == '(' && t[j+3].kind == ',' && t[j+4].kind == '{' && t[j+5].kind == '}' {
			return true
		}
	}
	return false
}

// words looks at a text inside the code.
func (r *report) words(file string, one token, isDelicate bool) {
	text := one.text
	switch {
	case one.hidden && isDelicate:
		r.add(file, one.line, "it hides that it uses %s", text)
	case one.coded > 200:
		r.add(file, one.line, "it hides a long text by writing it as numbers")
	}
	if strings.HasPrefix(text, "\x1bLua") {
		r.add(file, one.line, "it carries compiled code that nobody can read")
	}
	if len(text) < 5000 && strings.Contains(text, "://") {
		if m := programLink.FindString(text); m != "" {
			r.add(file, one.line, "it links to a program: %s", m)
		}
	}
	if len(text) < 5000 && (strings.Contains(text, "assword") || strings.Contains(text, "ASSWORD")) && asksPassword.MatchString(text) {
		r.add(file, one.line, "it asks for a password: %q", shorten(text, 80))
	}
}

// packedText: no spaces, many different characters, as code looks after packing
func packedText(text string) bool {
	seen := [256]bool{}
	different, gaps := 0, 0
	for i := 0; i < len(text); i++ {
		if c := text[i]; c <= ' ' {
			gaps++
		} else if !seen[c] {
			seen[c] = true
			different++
		}
	}
	return different > 40 && gaps < len(text)/200
}

func shorten(text string, n int) string {
	if r := []rune(text); len(r) > n {
		return string(r[:n]) + "..."
	}
	return text
}

// virusScanner asks the antivirus program on this computer. Nil where there is none to ask.
type virusScanner interface {
	infected(name string, data []byte) (bool, error)
	close()
}

// check runs the safety check over everything that would be installed. Files in disguise are taken out right here.
func (p *pack) check(scanner virusScanner, progress func(done, total int64)) error {
	var done, total int64
	p.Scanned = scanner != nil
	for _, one := range p.Parts {
		total += one.Bytes
	}
	for _, one := range p.Parts {
		r := &report{can: map[string]bool{}}
		keep := one.files[:0]
		for _, f := range one.files {
			data, err := readEntry(f.entry)
			if err != nil {
				return err
			}
			if scanner != nil && len(data) > 0 {
				bad, err := scanner.infected(f.entry.Name, data)
				if err != nil {
					p.Scanned = false
				} else if bad {
					return fmt.Errorf("the antivirus on this computer says that %s is malicious. Nothing was installed, and the download was deleted", path.Base(f.rel))
				}
			}
			done += int64(len(data))
			progress(done, total)
			if what := disguise(data); what != "" {
				r.add(f.rel, 0, "%s is really %s. It was thrown out", path.Base(f.rel), what)
				p.LeftOut = append(p.LeftOut, path.Base(f.rel))
				one.Bytes -= int64(len(data))
				continue
			}
			if len(data) <= maxInspect {
				r.inspect(f.rel, data)
			}
			keep = append(keep, f)
		}
		one.files = keep
		one.Bad = r.bad
		for what := range r.can {
			one.Can = append(one.Can, what)
		}
		sort.Strings(one.Can)
	}
	sort.Strings(p.LeftOut)
	return nil
}

func readEntry(entry *zip.File) ([]byte, error) {
	in, err := entry.Open()
	if err != nil {
		return nil, fmt.Errorf("the download is damaged (%s)", path.Base(entry.Name))
	}
	defer in.Close()
	data, err := io.ReadAll(io.LimitReader(in, int64(entry.UncompressedSize64)+1))
	if err != nil || uint64(len(data)) != entry.UncompressedSize64 {
		return nil, fmt.Errorf("the download is damaged (%s)", path.Base(entry.Name))
	}
	return data, nil
}
