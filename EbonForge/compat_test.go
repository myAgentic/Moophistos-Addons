package main

import (
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"sort"
	"strings"
	"testing"
	"time"
)

// addon makes a source from file names and contents. The .toc lists all .lua and .xml files that aren't listed already.
func addon(folder, head string, files map[string]string) *fileSource {
	all := map[string]string{}
	var list []string
	for name, text := range files {
		all[name] = text
		if strings.HasSuffix(name, ".lua") || strings.HasSuffix(name, ".xml") {
			list = append(list, strings.ReplaceAll(name, "/", `\`))
		}
	}
	sort.Strings(list)
	if _, own := all[folder+".toc"]; !own {
		all[folder+".toc"] = "## Interface: 30300\r\n" + strings.ReplaceAll(head, "\n", "\r\n") + "\r\n" + strings.Join(list, "\r\n") + "\r\n"
	}
	names := make([]string, 0, len(all))
	for name := range all {
		names = append(names, name)
	}
	return newSource(names, func(name string) []byte { return []byte(all[name]) })
}

func lua(folder, code string) *facts {
	return readFacts(folder, addon(folder, "", map[string]string{"main.lua": code}))
}

func TestReadNames(t *testing.T) {
	for code, want := range map[string]string{
		// commands, in all the ways they are written
		`SLASH_FOO1 = "/foo"; SLASH_FOO2 = "/F"`:                     "/f /foo",
		`SLASH_FOO1, SLASH_FOO2 = "/foo", "/fo"`:                     "/fo /foo",
		`_G["SLASH_FOO1"] = "/foo" _G.SLASH_BAR1 = "/bar"`:           "/bar /foo",
		`function A:On() self:RegisterChatCommand("foo", "x") end`:   "/foo A.On",
		`X:RegisterChatCommand({"/foo", "/fo"}, {type = "group"})`:   "/fo /foo",
		`local function on() SLASH_LATE1 = "/late" end`:              "/late",
		`-- SLASH_FOO1 = "/foo"` + "\n" + `local t = {SLASH_A1 = 1}`: "",
		// what everybody sees
		`Foo = {} Foo.Bar = 1 function Foo.Baz() end function Foo:Qux() end`: "Foo Foo.Bar Foo.Baz Foo.Qux",
		`local Foo = {} Foo.Bar = 1 function Foo.Baz() end`:                  "",
		`local Foo = _G.Foo Foo.Bar = 1`:                                     "Foo.Bar",
		`local _, ns = ... ns.x = 1 function ns.y() z = 1 end`:               "",
		`for i = 1, 3 do x = i end if a then b = 2 end`:                      "b x",
		`function f(a, b) a = 1 c = 2 end`:                                   "f",
		`A, B = 1, 2 if A == B then return end`:                              "A B",
		`CreateFrame("Frame", "FooFrame", UIParent) CreateFrame("Frame")`:    "FooFrame",
		`local f = function() CreateFrame("Frame", "Later", UIParent) end`:   "",
		`StaticPopupDialogs["FOO_ASK"] = {text = "x", OnAccept = 1}`:         "StaticPopupDialogs.FOO_ASK",
		`local s = "Foo = 1" local l = [[Bar = 2]] --[==[ Baz = 3 ]==]`:      "",
		`t[1] = 2 t[k].x = 3`:                                                "",
		`C_Timer = {} function C_Timer.After() end`:                          "",
		// functions of the game count wherever they are replaced
		`local function on() ToggleBackpack = mine end`:      "ToggleBackpack",
		`hooksecurefunc("ToggleBackpack", mine)`:             "",
		`do local ToggleBackpack = 1 ToggleBackpack = 2 end`: "",
	} {
		f := lua("Foo", code)
		got := []string{}
		for name := range f.Slash {
			got = append(got, name)
		}
		for name := range f.Writes {
			got = append(got, name)
		}
		sort.Strings(got)
		if strings.Join(got, " ") != want {
			t.Errorf("%s\n got %q\nwant %q", code, strings.Join(got, " "), want)
		}
	}
	// files come in through the .toc and through other files, libraries don't count, and case doesn't matter
	f := readFacts("Foo", newSource([]string{"Foo.toc", "all.xml", "Sub/A.lua", "Sub/Loose.lua", "Libs/AceAddon-3.0/AceAddon-3.0.lua", "Ui.xml"}, func(name string) []byte {
		return []byte(map[string]string{
			"Foo.toc": "\uFEFF## Interface: 30300\n## Title: |cff00ff00Foo|r [v1.2.3]\n## Version: 1.2.3\n## Dependencies: Base, Other\n## RequiredDeps: More\n## SavedVariables: FooDB, FooChars\n## SavedVariablesPerCharacter: FooMine\nALL.XML\nLibs\\AceAddon-3.0\\AceAddon-3.0.lua\nMissing.lua\n",
			"all.xml": `<Ui><Script file="sub\a.LUA"/><Include file="ui.xml"/></Ui>`, "Sub/A.lua": "InA = 1", "Sub/Loose.lua": "NotLoaded = 1",
			"Libs/AceAddon-3.0/AceAddon-3.0.lua": "AceAddon = 1", "Ui.xml": `<Ui><Frame name="FooWindow" parent="UIParent"><Button name="$parentClose"/></Frame></Ui>`}[name])
	}))
	names := []string{}
	for name, w := range f.Writes {
		names = append(names, fmt.Sprintf("%s@%s:%d", name, w.File, w.Line))
	}
	sort.Strings(names)
	if got := fmt.Sprint(f.Title, "|", f.Version, "|", names, f.Needs, f.Saved); got != "Foo|1.2.3|[FooWindow@Ui.xml:1 InA@Sub/A.lua:1] [Base Other More] [FooDB FooChars FooMine]" {
		t.Error(got)
	}
	if readFacts("Foo", newSource([]string{"readme.txt"}, func(string) []byte { return nil })) != nil {
		t.Error("a folder without a .toc is an addon")
	}
}

func TestVet(t *testing.T) {
	many := ""
	for i := range 9 {
		many += fmt.Sprintf("Thing.part%d = %d\n", i, i)
	}
	type set map[string]string // folder -> code, or "## ..." lines and then code
	for name, c := range map[string]struct {
		addons set
		want   string
	}{
		"strangers": {set{"A": "SLASH_A1 = '/a' ADB = {} function A() end", "B": "SLASH_B1 = '/b' BDB = {} function B() end"}, ""},
		"the same command": {set{"A": "SLASH_A1 = '/x' SLASH_A2 = '/aa'", "B": "SLASH_B1 = '/X'"},
			"maybe slash A+B: Both use the command /x, and only one of them gets it. A also has /aa."},
		"the same settings": {set{"A": "## SavedVariables: DB", "B": "## SavedVariables: DB"},
			"BAD saved A+B: Both keep their settings under the same name (DB). Each one overwrites the settings of the other."},
		"two versions of one": {set{"Thing": "## SavedVariables: DB\nThing = {} SLASH_T1 = '/t'", "Thing-Fork": "## SavedVariables: DB\nThing = {} SLASH_T1 = '/t'"},
			"BAD twice Thing+Thing-Fork: They look like two versions of the same addon. They use the same names for their parts, so they break each other. Keep only one."},
		"two versions with other settings": {set{"One": many, "Two": "Extra = 1\n" + many},
			"BAD twice One+Two: They look like two versions of the same addon. They use the same names for their parts, so they break each other. Keep only one."},
		"the same name": {set{"A": "Print = function() end", "B": "function Print() end"},
			"maybe names A+B: Both use the name Print for a part of theirs. B loads later and takes it away from A."},
		"the same name, only if it's free": {set{"A": "Shared = Shared or {}", "B": "Shared = Shared or {}", "C": "if not Other then Other = 1 end", "D": "if not Other then Other = 1 end"}, ""},
		"a function of the game": {set{"A": "ToggleBackpack = function() end", "B": "function ToggleBackpack() end"},
			"maybe game A+B: Both replace a function of the game (ToggleBackpack). B comes last and doesn't pass it on, so A may lose that part."},
		"a function of the game, passed on": {set{"A": "ToggleBackpack = function() end", "B": "local old = ToggleBackpack\nfunction ToggleBackpack() old() end"}, ""},
		"a function of the game, the first one does it later": {set{"A": "local function on() ToggleBackpack = mine end", "B": "function ToggleBackpack() end"},
			"maybe game A+B: Both replace a function of the game (ToggleBackpack). A comes last and doesn't pass it on, so B may lose that part."},
		"made for the same job": {set{"A": "function ToggleBackpack() end function OpenBackpack() end function OpenAllBags() end function CloseAllBags() end",
			"B": "function ToggleBackpack() end function OpenBackpack() end function OpenAllBags() end function CloseAllBags() end"},
			"maybe job A+B: Both take over the same parts of the game (CloseAllBags, OpenAllBags, OpenBackpack and 1 more). They seem to be made for the same job, so you'll want only one of them."},
		"a question window": {set{"A": "StaticPopupDialogs['ASK'] = {}", "B": "StaticPopupDialogs.ASK = {}"},
			"maybe popup A+B: Both have a question window called ASK. One of them may show the other one's question."},
		"the server's interface": {set{"A": "ProjectEbonhold.Show = function() end", "B": "function ProjectEbonhold.Show() end"},
			"maybe ebonhold A+B: Both replace a function of Ebonhold's own interface (Show). B comes last and doesn't pass it on, so A may lose that part."},
		"an addon and its plugin": {set{"Core": "Core = {} SLASH_C1 = '/c'", "Core_Extra": "## Dependencies: Core\nCore = {} SLASH_C1 = '/c'"}, ""},
		"modules of one addon":    {set{"DBM-Core": "DBM = 1", "DBM-Party": "## RequiredDeps: DBM-Core\nMod = 1", "DBM-Raid": "## RequiredDeps: DBM-Core\nMod = 1"}, ""},
		"one that follows another": {set{"New": "## X-EbonAPI-Legacy: Old\nThing = 1 SLASH_T1 = '/t'", "Old": "Thing = 1 SLASH_T1 = '/t'"},
			"maybe twice New+Old: New is made to take the place of Old, and stays off as long as both are there. Keep only one."},
		"something is missing": {set{"A": "## Dependencies: Base", "C": "## Dependencies: ProjectEbonhold, Blizzard_TradeSkillUI"},
			"BAD needs A: It needs Base, and that isn't in your AddOns folder. The game won't load it without that."},
		"for another game": {set{"A": "## Interface: 110002", "B": "## Interface: 20400", "C": "## Interface: 30200"},
			"BAD version A: It's made for version 11.0.2 of the game, and Ebonhold runs 3.3.5. It will most likely not work." +
				" / maybe version B: It's made for version 2.4.0 of the game, and Ebonhold runs 3.3.5. It may not work."},
	} {
		var all []*facts
		for folder, text := range c.addons {
			head, code := "", ""
			for _, line := range strings.Split(text, "\n") {
				if strings.HasPrefix(line, "## ") {
					head += line + "\n"
				} else {
					code += line + "\n"
				}
			}
			files := map[string]string{"main.lua": code}
			if strings.Contains(head, "Interface") {
				files[folder+".toc"] = head + "main.lua"
			}
			all = append(all, readFacts(folder, addon(folder, head, files)))
		}
		if got := spell(vet(all)); got != c.want {
			t.Errorf("%s:\n got %s\nwant %s", name, got, c.want)
		}
	}
}

func spell(list []clash) string {
	var lines []string
	for _, c := range list {
		kind := "maybe"
		if c.Bad {
			kind = "BAD"
		}
		lines = append(lines, kind+" "+c.Kind+" "+strings.Join(c.Folders, "+")+": "+c.Text)
	}
	return strings.Join(lines, " / ")
}

// put writes an addon into the game folder, the way people do it by hand.
func (w *world) put(folder string, files map[string]string) {
	w.Helper()
	for name, text := range files {
		file := filepath.Join(w.add, folder, filepath.FromSlash(name))
		os.MkdirAll(filepath.Dir(file), 0o755)
		if err := os.WriteFile(file, []byte(text), 0o644); err != nil {
			w.Fatal(err)
		}
	}
}

func (w *world) others() string {
	w.app.compareAll()
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	var lines []string
	for _, o := range w.app.around.others {
		line := o.Title + "[" + strings.Join(o.Folders, " ") + "]"
		for word, is := range map[string]bool{"known": o.Known, "empty": o.Empty, "broken": o.Broken, "kept": o.Kept != ""} {
			if is {
				line += word
			}
		}
		lines = append(lines, line)
	}
	return strings.Join(lines, " ")
}

func (w *world) clashes() string {
	w.app.compareAll()
	w.app.mu.Lock()
	defer w.app.mu.Unlock()
	return spell(w.app.around.clashes)
}

func (w *world) folders() string {
	entries, _ := os.ReadDir(w.add)
	var names []string
	for _, e := range entries {
		names = append(names, e.Name())
	}
	return strings.Join(names, " ")
}

func plain(version string) map[string]string {
	return map[string]string{"main.lua": version, "sub/a.tga": "picture"}
}

func withToc(folder, more string) map[string]string {
	files := plain("local x = 1")
	files[folder+".toc"] = "## Interface: 30300\n" + more + "\nmain.lua\n"
	return files
}

func TestOthers(t *testing.T) {
	w := newWorld(t)
	w.release("ann/foo", "v1.0", "Foo", "one")
	w.app.install("foo", false)
	w.wait()
	w.put("Bag", withToc("Bag", "## Title: |cffff0000Bag|r 2.1\n## Version: 2.1"))
	w.put("Bag_Config", withToc("Bag_Config", "## Dependencies: Bag"))
	w.put("Bag_Skin", withToc("Bag_Skin", "## Dependencies: Bag, Foo"))
	w.put("Base", withToc("Base", ""))
	w.put("Leftover", map[string]string{"readme.txt": ""})
	w.put("ProjectEbonhold", withToc("ProjectEbonhold", ""))
	w.put("Blizzard_AuctionUI", withToc("Blizzard_AuctionUI", ""))
	w.put("Mine", withToc("Mine", ""))
	os.MkdirAll(filepath.Join(w.add, "Mine", ".git"), 0o755)
	w.is("others", w.others(), "Bag[Bag Bag_Skin Bag_Config] Base[Base]known Leftover[Leftover]empty Mine[Mine]kept")
	w.is("needed", fmt.Sprint(w.app.around.needed), "map[bag:[Bag_Config Bag_Skin] foo:[Bag_Skin]]")
	w.is("read", fmt.Sprint(w.app.around.read), "6")

	// only a part of it leaves, then the rest
	before := w.folders()
	if err := w.app.removeOther("Bag", []string{"Bag_Config"}); err != nil {
		t.Fatal(err)
	}
	w.is("one part", w.folders(), strings.Replace(before, "Bag_Config ", "", 1))
	if err := w.app.removeOther("Bag", []string{"Bag", "bag_skin"}); err != nil {
		t.Fatal(err)
	}
	w.is("the rest", w.folders(), "Base Blizzard_AuctionUI Foo Leftover Mine ProjectEbonhold")
	w.is("log", w.lastLog(), "Removed Bag. You can put it back under My addons. Its settings are still in the game's WTF folder.")

	// not everything can be removed
	for folder, want := range map[string]string{
		"ProjectEbonhold": "ProjectEbonhold belongs to the game, so it stays", "Blizzard_AuctionUI": "Blizzard_AuctionUI belongs to the game, so it stays",
		"Foo": "Foo is part of an addon that EbonForge looks after. Remove that one instead", "Mine": "Mine is somebody's git project, so it's left alone",
		"Gone": "there is no folder Gone in AddOns any more", "..": "there is no folder .. in AddOns any more", "Base/../../..": "there is no folder Base/../../.. in AddOns any more", "": "there is no folder  in AddOns any more",
	} {
		if err := w.app.removeOther(folder, []string{folder}); err == nil || err.Error() != want {
			t.Errorf("removing %q: %v", folder, err)
		}
	}
	if err := w.app.removeOther("Base", nil); err == nil {
		t.Error("removed nothing at all")
	}
	w.is("nothing else changed", w.folders(), "Base Blizzard_AuctionUI Foo Leftover Mine ProjectEbonhold")

	// the managed one leaves and comes back, with its updates
	if err := w.app.remove("foo", nil); err != nil {
		t.Fatal(err)
	}
	w.is("gone", w.file("Foo/main.lua"), "missing")
	w.app.mu.Lock()
	removed := append([]removedAddon{}, w.app.s.Removed...)
	w.app.mu.Unlock()
	if len(removed) != 3 || removed[0].Name != "Foo" || removed[1].Name != "Bag" || removed[2].Name != "Bag_Config" {
		t.Fatalf("removed: %+v", removed)
	}
	if err := w.app.putBack(removed[0].Key); err != nil {
		t.Fatal(err)
	}
	w.is("back", w.file("Foo/main.lua"), "one")
	if in := w.app.s.Addons["foo"]; in == nil || in.Label != "1.0" || !in.Auto || len(in.Folders) != 1 {
		t.Errorf("it isn't looked after any more: %+v", in)
	}
	w.is("others after that", w.others(), "Base[Base]known Leftover[Leftover]empty Mine[Mine]kept")

	// something else has taken its place
	w.put("Bag", withToc("Bag", "## Version: 3"))
	if err := w.app.putBack(removed[1].Key); err == nil || !strings.Contains(err.Error(), "there is a folder Bag in AddOns again") {
		t.Error(err)
	}
	w.is("untouched", strings.Split(w.file("Bag/Bag.toc"), "\n")[1], "## Version: 3")
	os.RemoveAll(filepath.Join(w.add, "Bag"))
	if err := w.app.putBack(removed[1].Key); err != nil {
		t.Fatal(err)
	}
	w.is("all of it", w.file("Bag/sub/a.tga")+w.file("Bag_Skin/sub/a.tga"), "picturepicture")
	if err := w.app.putBack(removed[1].Key); err == nil {
		t.Error("the same copy came back twice")
	}

	// a copy that somebody deleted disappears from the list
	os.RemoveAll(filepath.Join(w.app.dir, "backups"))
	w.app.look()
	if n := len(w.app.s.Removed); n != 0 {
		t.Errorf("%d copies left in the list", n)
	}
	w.clean()
}

func TestFix(t *testing.T) {
	w := newWorld(t)
	w.put("Foo-main", withToc("Foo", "## Title: Foo"))
	w.put("Deep-1.2", map[string]string{"README.md": "", "Deep/Deep.toc": "## Interface: 30300", "Deep/a.lua": "a", "Deep_Options/Deep_Options.toc": "## Dependencies: Deep"})
	w.put("Same", map[string]string{"Same/Same.toc": "## Interface: 30300", "Same/a.lua": "a"})
	w.put("Quest-335-master", map[string]string{"Quest.toc": "## Interface: 00000", "Quest-335.toc": "## Interface: 30300", "Quest-335-TBC.toc": "## Interface: 20400"})
	w.put("Base", withToc("Base", ""))
	w.put("Base-master", withToc("Base", ""))
	w.put("ProjectEbonhold-main", withToc("ProjectEbonhold", ""))
	w.put("Child", withToc("Child", "## Dependencies: Foo"))
	w.is("what's wrong", strings.ReplaceAll(w.clashes(), " / ", "\n"), strings.Join([]string{
		"BAD broken Base-master: This is a second copy of Base, and the game ignores it because of its folder's name. You can remove it.",
		"BAD needs Child: It needs Foo, and that isn't in your AddOns folder. The game won't load it without that.",
		"BAD broken Deep-1.2: The game can't load it, because there is another folder around Deep and Deep_Options.",
		"BAD broken Foo-main: The game can't load it, because its folder has the wrong name. It has to be called Foo, like the file Foo.toc in it.",
		"BAD broken ProjectEbonhold-main: The game can't load it, because its folder has the wrong name. It has to be called ProjectEbonhold, like the file ProjectEbonhold.toc in it.",
		"BAD broken Quest-335-master: The game can't load it, because its folder has the wrong name. It has to be called Quest-335, like the file Quest-335.toc in it.",
		"BAD broken Same: The game can't load it, because there is another folder around Same."}, "\n"))
	var can []string
	for _, c := range w.app.around.clashes {
		if c.Fix {
			can = append(can, c.Folders[0])
		}
	}
	w.is("what can be repaired", strings.Join(can, " "), "Deep-1.2 Foo-main Quest-335-master Same")
	for _, folder := range can {
		if err := w.app.fix(folder); err != nil {
			t.Error(folder, err)
		}
	}
	w.is("folders", w.folders(), "Base Base-master Child Deep Deep_Options Foo ProjectEbonhold-main Quest-335 Same")
	w.is("contents", w.file("Deep/a.lua")+w.file("Same/a.lua")+w.file("Foo/sub/a.tga"), "aapicture")
	w.is("nothing else is wrong", fmt.Sprint(strings.Count(w.clashes(), "BAD")), "2")
	for folder, want := range map[string]string{"Base-master": "there is a folder Base in AddOns already. Remove one of the two", "ProjectEbonhold-main": "an addon can't be called ProjectEbonhold",
		"Base": "Base has changed in the meantime", "Nothing": "there is no folder Nothing in AddOns any more"} {
		if err := w.app.fix(folder); err == nil || err.Error() != want {
			t.Errorf("%s: %v", folder, err)
		}
	}
	w.clean()
}

func TestClashQuestion(t *testing.T) {
	w := newWorld(t)
	bags := "function ToggleBackpack() end function OpenAllBags() end function OpenBackpack() end function CloseAllBags() end"
	w.put("Old", map[string]string{"Old.toc": "## Interface: 30300\n## Title: The Old One\nmain.lua", "main.lua": "SLASH_OLD1 = '/foo' " + bags})
	w.release("ann/foo", "v1.0", "Foo", "SLASH_FOO1 = '/foo' "+bags)
	w.app.install("foo", false)
	w.wait()
	p := w.question()
	w.is("asks first", spell(p.Clashes), "maybe job Foo+Old: Both take over the same parts of the game (CloseAllBags, OpenAllBags, OpenBackpack and 1 more). They seem to be made for the same job, so you'll want only one of them."+
		" / maybe slash Foo+Old: Both use the command /foo, and only one of them gets it.")
	w.is("names", strings.Join(p.Clashes[0].Names, "+"), "Foo+The Old One")
	w.app.answer(p.Key, []string{"Foo"})
	w.wait()
	w.is("installed", w.file("Foo/main.lua"), "SLASH_FOO1 = '/foo' "+bags)
	w.is("still there afterwards", w.clashes(), spell(p.Clashes))

	// an update doesn't stop for that, and its own older version doesn't count
	w.release("ann/foo", "v2.0", "Foo", "SLASH_FOO1 = '/foo' New = 1")
	w.app.refresh()
	w.wait()
	w.is("updated", w.lastLog(), "Updated Foo from 1.0 to 2.0.")

	// the same command alone is no reason to stop
	w.is("less", w.clashes(), "maybe slash Foo+Old: Both use the command /foo, and only one of them gets it.")
	if err := w.app.remove("foo", nil); err != nil {
		t.Fatal(err)
	}
	w.app.install("foo", false)
	w.wait()
	w.is("no question", w.lastLog(), "Installed Foo 2.0.")

	// what comes along isn't missing
	w.release("ann/base", "v1", "Base", "")
	w.hub.projects["ann/child"] = &project{tag: "v1", assets: map[string][]byte{"Child.zip": makeZip(map[string]string{"Child/Child.toc": "## Interface: 30300\n## Dependencies: Base\n"})}}
	w.app.install("child", false)
	w.wait()
	w.is("both", w.file("Base/Base.toc")[:5]+w.file("Child/Child.toc")[:5], "## In## In")

	// a zip is compared, too
	pack, err := read(t, map[string]string{"New/New.toc": "## Interface: 30300\n## Dependencies: Nobody\nmain.lua", "New/main.lua": "SLASH_NEW1 = '/foo'"}, false)
	if err != nil {
		t.Fatal(err)
	}
	kinds := []string{}
	for _, c := range w.app.wouldClash(pack, "zip:New", nil) {
		kinds = append(kinds, c.Kind+" "+strings.Join(c.Folders, "+"))
	}
	w.is("zip", strings.Join(kinds, ", "), "needs New, slash Foo+New, slash New+Old")
}

// The same facts are used again until something in the folder changes.
func TestReadsOnlyWhatChanged(t *testing.T) {
	w := newWorld(t)
	w.put("A", withToc("A", ""))
	w.put("B", withToc("B", ""))
	w.app.compareAll()
	first := w.app.around.facts
	w.put("B", map[string]string{"new.lua": "x"})
	w.app.compareAll()
	second := w.app.around.facts
	if first["a"].facts != second["a"].facts || first["b"].facts == second["b"].facts {
		t.Error("read the wrong ones again")
	}
	if !slices.Contains(addonFolders(w.add), "A") {
		t.Error("lost a folder")
	}
	w.app.change(func() { w.app.s.Game = "" })
	w.app.compareAll()
	if w.app.around.facts != nil {
		t.Error("still knows the old game folder")
	}
}

// Some parts of an addon can go while the rest stays and gets updated.
func TestRemovePart(t *testing.T) {
	w := newWorld(t)
	suite := func(tag, body string) {
		w.hub.mu.Lock()
		defer w.hub.mu.Unlock()
		files := map[string]string{}
		for _, folder := range []string{"Suite", "Suite_Bags", "Suite_Map"} {
			files[folder+"/"+folder+".toc"] = "## Interface: 30300\n## Title: The " + folder + "\n## Version: " + tag + "\nmain.lua"
			files[folder+"/main.lua"] = body
		}
		w.hub.projects["bob/suite"] = &project{tag: tag, assets: map[string][]byte{"Suite.zip": makeZip(files)}}
	}
	suite("1", "one")
	w.app.install("suite", true)
	w.wait()
	w.is("all of it", w.folders(), "Suite Suite_Bags Suite_Map")
	w.app.compareAll()
	if err := w.app.remove("suite", []string{"suite_bags"}); err != nil {
		t.Fatal(err)
	}
	w.is("one part less", w.folders(), "Suite Suite_Map")
	w.is("log", w.lastLog(), "Removed The Suite_Bags. You can put it back under My addons. Its settings are still in the game's WTF folder.")
	in := w.app.s.Addons["suite"]
	w.is("skips", fmt.Sprint(in.Skip, len(in.Folders), len(w.app.backups("suite"))), "[Suite_Bags] 2 0")

	// updates leave it out
	suite("2", "two")
	w.app.refresh()
	w.wait()
	w.is("updated", w.lastLog(), "Updated Suite from 1 to 2.")
	w.is("still one part less", w.folders(), "Suite Suite_Map")
	w.app.install("suite", false)
	w.wait()
	p := w.question()
	w.is("the question knows", fmt.Sprint(p.Parts[0].Skipped, p.Parts[1].Skipped, p.Parts[2].Skipped), "false true false")
	w.app.answer(p.Key, nil)
	w.wait()

	// back again, in the version that the rest has now
	if err := w.app.putBack(w.app.s.Removed[0].Key); err != nil {
		t.Fatal(err)
	}
	w.wait()
	w.is("complete", w.folders(), "Suite Suite_Bags Suite_Map")
	w.is("and not older than the rest", w.file("Suite_Bags/main.lua")+w.file("Suite/main.lua"), "twotwo")
	in = w.app.s.Addons["suite"]
	w.is("skips nothing", fmt.Sprint(in.Skip, len(in.Folders)), "[] 3")

	// two parts, then the last one
	if err := w.app.remove("suite", []string{"Suite_Bags", "Suite_Map"}); err != nil {
		t.Fatal(err)
	}
	w.is("log", w.lastLog(), "Removed 2 parts of Suite. You can put it back under My addons. Its settings are still in the game's WTF folder.")
	if err := w.app.remove("suite", []string{"Suite"}); err != nil {
		t.Fatal(err)
	}
	w.is("nothing left", w.folders(), "")
	if w.app.s.Addons["suite"] != nil || len(w.app.s.Removed) != 2 {
		t.Error("still looked after, or no copies")
	}
	if err := w.app.remove("suite", nil); err == nil {
		t.Error("removed it twice")
	}

	// the parts come back alone: nobody looks after them now
	if err := w.app.putBack(w.app.s.Removed[1].Key); err != nil {
		t.Fatal(err)
	}
	w.is("back", w.folders(), "Suite_Bags Suite_Map")
	w.is("on their own", w.others(), "The Suite_Bags[Suite_Bags] The Suite_Map[Suite_Map]")
	w.clean()
}

// Whatever is in a file, reading it ends, and doesn't take the launcher down.
func FuzzReadNames(f *testing.F) {
	for _, code := range []string{"SLASH_A1, SLASH_A2 = '/a', '/b'", "local a, b = _G['x'].y[1], function(...) end", "for i, v in pairs(t) do x.y.z = i end", "function A.b:c(d) end",
		"X:RegisterChatCommand({'/a', '/b'}, {", "if not X then X = X or {} elseif y then repeat z = 1 until z else end", "a.b['c'].d, e[1], f = 1, 2, 3", "CreateFrame('Frame', 'N', UIParent, 'T')", "--[==[ x ]==] [[y]] '\\z  a' 0x1p4 ... :: goto"} {
		f.Add(code)
	}
	f.Fuzz(func(t *testing.T, code string) {
		one := lua("Foo", code)
		vet([]*facts{one, lua("Bar", code), readFacts("Baz", addon("Baz", code, map[string]string{"a.xml": code}))})
	})
}

func TestReadAbsurdFiles(t *testing.T) {
	for name, piece := range map[string]string{"brackets": "(", "names": "a.", "commas": "a,", "functions": "function f() ", "calls": "function f(a, b) (", "ends": "end ", "locals": "local a = b "} {
		start := time.Now()
		lua("Foo", strings.Repeat(piece, readAtMost/len(piece)))
		if took := time.Since(start); took > 5*time.Second {
			t.Errorf("%s: %v", name, took)
		}
	}
}
