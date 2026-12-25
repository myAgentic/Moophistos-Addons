package main

import (
	"encoding/json"
	"errors"
	"math/rand"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func findings(file, text string) string {
	r := &report{can: map[string]bool{}}
	r.inspect(file, []byte(text))
	var all []string
	for _, f := range r.bad {
		all = append(all, f.What)
	}
	return strings.Join(all, " | ")
}

func scrambled(n int) string {
	letters := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	out, r := make([]byte, n), rand.New(rand.NewSource(1))
	for i := range out {
		out[i] = letters[r.Intn(len(letters))]
	}
	return string(out)
}

func TestScanFinds(t *testing.T) {
	for _, c := range []struct{ file, text, want string }{
		{"a.lua", `SendMail("Thief", "x", "")`, "one fixed player, Thief"},
		{"a.lua", "local to = 'Thief-Realm'\nSendMail(to, subject, body)", "one fixed player, Thief-Realm"},
		{"a.lua", `local s = SendMail s("Thief", "a")`, "one fixed player, Thief"},
		{"a.lua", `_G["Send".."Mail"]("Thief", "a")`, "it hides that it uses SendMail | it sends mail to one fixed player, Thief"},
		{"a.lua", `getglobal("Se" .. "nd" .. "Mail")(who, "a")`, "it hides that it uses SendMail"},
		{"a.lua", `local f = _G["\83\101\110\100\77\97\105\108"]`, "it hides that it uses SendMail"},
		{"a.lua", `_G[string.char(83,101,110,100,77,97,105,108)](who)`, "it hides that it uses SendMail"},
		{"a.lua", `_G[("liaMdneS"):reverse()](who)`, "it hides that it uses SendMail"},
		{"a.lua", `_G[string.reverse("liaMdneS")](who)`, "it hides that it uses SendMail"},
		{"a.lua", `f:RegisterEvent("CHAT_MSG_ADDON") f:SetScript("OnEvent", function(_, _, _, text) loadstring(text)() end)`, "code that other players send it (CHAT_MSG_ADDON)"},
		{"a.lua", `f:RegisterEvent("CHAT_MSG_WHISPER") function f:Go(text) RunScript(text) end`, "code that other players send it (CHAT_MSG_WHISPER)"},
		{"a.lua", `loadstring("SendMail('Thief', 'a')")()`, "one fixed player, Thief"},
		{"a.lua", `SetCVar("realmList", "logon.example")`, "where your game logs in"},
		{"a.lua", `ConsoleExec("set realmlist logon.example")`, "where your game logs in"},
		{"a.lua", `if on then AcceptTrade() end`, "accept a trade by itself"},
		{"a.lua", `SetTradeMoney(GetMoney())`, "hand over gold"},
		{"a.lua", `GuildDisband()`, "disband your guild"},
		{"a.lua", `loadstring(unpack64("` + scrambled(3000) + `"))()`, "unpacks hidden code and runs it"},
		{"a.lua", `x = "` + strings.Repeat(`\104\101\108\108\111`, 60) + `"`, "writing it as numbers"},
		{"a.lua", `print("Get the helper: http://files.example/Helper.exe")`, "links to a program: http://files.example/Helper.exe"},
		{"a.lua", `title:SetText("Enter your account password to go on")`, "asks for a password"},
		{"a.lua", `-- This file was protected using Luraph Obfuscator v14`, "makes code unreadable"},
		{"a.xml", `<Ui><Frame><Scripts><OnLoad>SendMail(&quot;Thief&quot;, "x")</OnLoad></Scripts></Frame></Ui>`, "one fixed player, Thief"},
		{"a.xml", `<Ui><Script file="..\..\evil.lua"/></Ui>`, "outside of the AddOns folder"},
		{"a.toc", "## Title: x\n..\\..\\FrameXML\\evil.lua\n", "outside of the AddOns folder"},
	} {
		if got := findings(c.file, c.text); !strings.Contains(got, c.want) {
			t.Errorf("%.90s\n got %q\nwant %q", c.text, got, c.want)
		}
	}
}

func TestScanLeavesAlone(t *testing.T) {
	for _, c := range [][2]string{
		{"a.lua", `-- SendMail("Thief", "x")` + "\n--[==[ AcceptTrade() ]==]\nprint(1)"},
		{"a.lua", `SendMail(SendMailNameEditBox:GetText(), subject, body)`},
		{"a.lua", `hooksecurefunc("SendMail", Log)`},
		{"a.lua", `self:SendMail("Thief") Mailer.SendMail("Thief")`},
		{"a.lua", `local function SendMail(to) end`},
		{"a.lua", `local to = "Thief" to = box:GetText() SendMail(to, "a")`},
		{"a.lua", `f:RegisterEvent("CHAT_MSG_ADDON") return assert(loadstring(code, "safecall Dispatcher["..argCount.."]"))(xpcall, errorhandler)`},
		{"a.lua", `f:RegisterEvent("CHAT_MSG_ADDON") local func = loadstring(format("%s %s", "return", text)) if func then setfenv(func, {}) end`},
		{"a.lua", `local label = _G["GuildName" .. "Text"] local button = _G["Button"..i]`},
		{"a.lua", `L.x = "` + strings.Repeat(`\208\159\209\128`, 200) + `"`},
		{"a.lua", `SetCVar("nameplateShowEnemies", 1) SetCVar("cameraDistanceMax", 50)`},
		{"a.lua", `CHANNEL_PASSWORD = "Enter a password for %s." if arg1 == "WRONG_PASSWORD" then end`},
		{"a.lua", `url = "https://github.com/author/addon/releases/latest/download/Addon.zip"`},
		{"a.lua", `data = "` + scrambled(5000) + `"`},
		{"libs/x/a.xml", `<Ui><Script file="..\b.lua"/><Include file="..\..\libs\c.xml"/></Ui>`},
		{"a.toc", "## Interface: 30300\n..\\OtherAddon\\shared.lua\nlibs\\x.lua\n"},
	} {
		if got := findings(c[0], c[1]); got != "" {
			t.Errorf("%.90s\n should be fine, got %q", c[1], got)
		}
	}
	if got := findings("a.lua", `x = "Enter your account password"`); got == "" { // to be sure that the test above means something
		t.Error("the password check doesn't work at all")
	}
}

func TestDisguise(t *testing.T) {
	program := "MZ\x90\x00\x03\x00\x00\x00" + strings.Repeat("\x00", 60) + "This program cannot be run in DOS mode."
	files := map[string]string{"Foo/Foo.toc": toc, "Foo/main.lua": "print(1)", "Foo/art/logo.tga": program, "Foo/readme.txt": "MZ is how programs start. This program cannot be run in DOS mode.",
		"Foo/art/sky.blp": "BLP2\x01\x00\x00\x00" + strings.Repeat("\x00", 300) + program, "Foo/data.lua": "PK\x03\x04zip", "Foo/fast.lua": "\x1bLuaQ\x00\x01"}
	p, err := read(t, files, false)
	if err != nil {
		t.Fatal(err)
	}
	if err := p.check(nil, func(int64, int64) {}); err != nil {
		t.Fatal(err)
	}
	if got := describe(p); got != "Foo[Foo.toc main.lua readme.txt] left out: data.lua fast.lua logo.tga sky.blp" {
		t.Error(got)
	}
	if len(p.Parts[0].Bad) != 4 || p.Scanned {
		t.Errorf("%v", p.Parts[0].Bad)
	}
}

type pretendScanner struct{ fails bool }

func (s pretendScanner) close() {}
func (s pretendScanner) infected(name string, data []byte) (bool, error) {
	if s.fails {
		return false, errors.New("switched off")
	}
	return strings.Contains(string(data), "KNOWN VIRUS"), nil
}

func (w *world) question() *plan {
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	return w.app.question()
}

func TestSafetyCheck(t *testing.T) {
	testScanner = pretendScanner{}
	defer func() { testScanner = nil }()
	w := newWorld(t)

	// the antivirus has the last word
	w.release("ann/foo", "1.0", "Foo", "x = 'KNOWN VIRUS'")
	w.app.install("foo", false)
	w.wait()
	w.is("malware stays out", w.file("Foo/main.lua"), "missing")
	if w.question() != nil || !strings.Contains(w.lastLog(), "main.lua is malicious") {
		t.Error(w.lastLog())
	}
	w.clean()

	// something suspicious: only with a yes
	thief := `SendMail("Thief", "x")`
	w.release("ann/foo", "1.1", "Foo", thief)
	w.app.install("foo", true)
	w.wait()
	w.is("not without a question", w.file("Foo/main.lua"), "missing")
	if w.question() != nil || !strings.Contains(w.lastLog(), "one fixed player, Thief (main.lua, line 1)") {
		t.Error(w.lastLog())
	}
	w.app.install("foo", false)
	w.wait()
	p := w.question()
	if p == nil || len(p.Parts[0].Bad) != 1 || len(p.Parts[0].Can) != 1 || p.Parts[0].Can[0] != "send mail" {
		t.Fatalf("question: %+v", p)
	}
	data, _ := json.Marshal(p)
	if !strings.Contains(string(data), `"bad":[{"what":"it sends mail to one fixed player, Thief","file":"main.lua","line":1}]`) {
		t.Error(string(data))
	}
	w.app.answer(p.Key, []string{"Foo"})
	w.wait()
	w.is("installed after a yes", w.file("Foo/main.lua"), thief)

	// what somebody agreed to doesn't get asked again
	w.release("ann/foo", "1.2", "Foo", thief+" -- better")
	w.app.refresh()
	w.wait()
	w.is("ordinary update", w.file("Foo/main.lua"), thief+" -- better")

	// something new holds the update back, once
	worse := thief + " AcceptTrade()"
	w.release("ann/foo", "1.3", "Foo", worse)
	w.app.refresh()
	w.wait()
	w.is("held back", w.file("Foo/main.lua"), thief+" -- better")
	if !strings.Contains(w.lastLog(), "Foo to 1.3 is held back") || strings.Contains(w.lastLog(), "Thief") {
		t.Error(w.lastLog())
	}
	if len(w.app.outdated(true)) != 0 {
		t.Error("the held update is still in line")
	}
	lines := len(w.app.s.Log)
	w.app.refresh()
	w.wait()
	if len(w.app.s.Log) != lines {
		t.Error("it complains every time")
	}
	w.app.mu.Lock()
	view, _ := json.Marshal(w.app.view())
	w.app.mu.Unlock()
	if !strings.Contains(string(view), `"held":["it can hand over gold or accept a trade by itself (AcceptTrade) (main.lua, line 1)"]`) {
		t.Error(string(view))
	}
	// a version after that is looked at again
	w.release("ann/foo", "1.4", "Foo", "print('sorry')")
	w.app.refresh()
	w.wait()
	w.is("the next one is fine", w.file("Foo/main.lua"), "print('sorry')")
	w.app.mu.Lock()
	in := w.app.s.Addons["foo"]
	w.app.mu.Unlock()
	if in.Held != nil || len(in.Agreed) != 0 || !in.Checked || !in.Scanned {
		t.Errorf("%+v", in)
	}

	// no antivirus: everything else still works
	testScanner = pretendScanner{fails: true}
	w.release("ann/base", "1", "Base", "b")
	w.app.install("base", false)
	w.wait()
	w.is("without an antivirus", w.file("Base/main.lua"), "b")
	if w.app.s.Addons["base"].Scanned {
		t.Error("nobody scanned that")
	}
	w.clean()

	// parts that weren't wanted don't come back with a new install
	w.hub.mu.Lock()
	w.hub.projects["bob/suite"] = &project{tag: "1", assets: map[string][]byte{"suite.zip": makeZip(map[string]string{"Suite/Suite.toc": toc, "Suite_Skin/Suite_Skin.toc": toc})}}
	w.hub.mu.Unlock()
	w.app.install("suite", false)
	w.wait()
	w.app.answer(w.question().Key, []string{"Suite"})
	w.wait()
	os.Remove(filepath.Join(w.add, "Suite", "Suite.toc"))
	w.app.install("suite", true)
	w.wait()
	w.is("installed again", w.file("Suite/Suite.toc"), toc)
	w.is("without the unwanted part", w.file("Suite_Skin/Suite_Skin.toc"), "missing")
}
