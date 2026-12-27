package main

import (
	_ "embed"
	"fmt"
	"io/fs"
	"maps"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"slices"
	"sort"
	"strconv"
	"strings"
)

// Do the addons get along? Everything an addon puts where others can see it has a name: its settings, its commands, its
// functions and windows, and the functions of the game that it replaces. When two addons use the same name, one of them
// loses. So this reads every addon the way the game would load it, writes down the names, and compares them.
//
// It reads and never runs anything. It can't see names that an addon only puts together while it runs, and not every
// shared name does harm.

// spot is a place in an addon's files.
type spot struct {
	File string
	Line int
}

// write is something that an addon puts under a name everybody sees.
type write struct {
	spot
	Func   bool // it's a function
	Late   bool // not while the addon loads, but some time after
	Keeps  bool // the addon holds on to what was there before, and can pass things on
	Shares bool // it only takes the name if nobody has it yet: X = X or {}
}

// facts is what an addon's files say about it.
type facts struct {
	Folder  string
	Title   string
	Version string
	Broken  string   // why the game can't load it, if that is so
	Real    []string // the addons in a broken folder
	Deep    bool     // and they are in folders of their own in there
	Game    int      // the game version it was made for, 30300 is 3.3.0 to 3.3.5
	Needs   []string
	Knows   []string // addons that it can work with
	PartOf  string
	Follows []string // older addons that it takes the place of; it stays off while they are there
	Saved   []string // names of its settings
	Slash   map[string]spot
	Writes  map[string]write
	Joins   spot // where it opens a chat channel
	Own     bool // the game's own
}

//go:embed gamenames.txt
var gameNameList string

var gameNames = set(gameNameList)

// Some titles say the version once more: EbonClearance [v2.78.0]
var versionInTitle = regexp.MustCompile(`\s*[\[(]?\bv?\d+(\.\d+)+\w*[\])]?\s*$`)

// Libraries come along with many addons, and are made for being there more than once.
var libraryFile = regexp.MustCompile(`(?i)(^|/)(libs?|library|libraries|embeds?|externals?|ace[23]?|ace(addon|bucket|comm|config|console|db|event|gui|hook|locale|serializer|tab|timer|library|oo)[^/]*|lib[A-Z0-9-][^/]*|callbackhandler[^/]*|chatthrottlelib[^/]*|!?libstub[^/]*|libs?[_-][^/]*)(/|$)`)

const (
	wrathVersion = 30300
	readAtMost   = 1 << 20 // larger code files are tables with data
)

// fileSource gives the text of a file, whatever the case of its name.
type fileSource struct {
	names []string // all files, relative, with forward slashes
	read  func(name string) []byte
	index map[string]string
}

func newSource(names []string, read func(string) []byte) *fileSource {
	s := &fileSource{names: names, read: read, index: map[string]string{}}
	for _, name := range names {
		s.index[strings.ToLower(name)] = name
	}
	return s
}

func (s *fileSource) get(name string) ([]byte, string) {
	real, ok := s.index[strings.ToLower(path.Clean(strings.ReplaceAll(name, `\`, "/")))]
	if !ok {
		return nil, ""
	}
	return s.read(real), real
}

// everyFile goes through a folder, also if it's only a link to another one. Hidden folders are somebody's tools.
func everyFile(dir string, use func(file string, d fs.DirEntry)) {
	entries, _ := os.ReadDir(dir)
	for _, e := range entries {
		filepath.WalkDir(filepath.Join(dir, e.Name()), func(file string, d fs.DirEntry, err error) error {
			if err == nil && d.IsDir() && strings.HasPrefix(d.Name(), ".") {
				return fs.SkipDir
			}
			if err == nil && d.Type().IsRegular() {
				use(file, d)
			}
			return nil
		})
	}
}

// diskSource is an addon folder on this computer.
func diskSource(dir string) *fileSource {
	var names []string
	everyFile(dir, func(file string, _ fs.DirEntry) {
		if rel, err := filepath.Rel(dir, file); err == nil {
			names = append(names, filepath.ToSlash(rel))
		}
	})
	return newSource(names, func(name string) []byte {
		data, _ := os.ReadFile(filepath.Join(dir, filepath.FromSlash(name)))
		return data
	})
}

// source is a part of a download.
func (p *part) source() *fileSource {
	files := map[string]packFile{}
	var names []string
	for _, f := range p.files {
		files[f.rel] = f
		names = append(names, f.rel)
	}
	return newSource(names, func(name string) []byte {
		data, _ := readEntry(files[name].entry)
		return data
	})
}

func words(list string) []string {
	return strings.FieldsFunc(list, func(r rune) bool { return r == ',' || r == ' ' || r == '\t' })
}

// readFacts reads an addon in the order in which the game loads its files. Nil when this folder isn't an addon at all.
func readFacts(folder string, s *fileSource) *facts {
	f := &facts{Folder: folder, Title: folder, Slash: map[string]spot{}, Writes: map[string]write{}}
	toc, _ := s.get(folder + ".toc")
	if toc == nil {
		// the usual mistake of unpacking a project from GitHub: the folder has another name than the addon
		var here, deeper []string
		for _, name := range s.names {
			if strings.EqualFold(path.Ext(name), ".toc") {
				inner := strings.TrimSuffix(path.Base(name), path.Ext(name))
				if dir := path.Dir(name); dir == "." {
					here = append(here, name)
				} else if strings.EqualFold(dir, inner) {
					deeper = append(deeper, dir)
				}
			}
		}
		if len(here) > 0 {
			name := mainToc(folder, here, func(name string) map[string]string { data, _ := s.get(name); return parseToc(string(data)) })
			real := strings.TrimSuffix(name, path.Ext(name))
			f.Real, f.Broken = []string{real}, fmt.Sprintf("The game can't load it, because its folder has the wrong name. It has to be called %s, like the file %s in it.", real, name)
		} else if len(deeper) > 0 {
			sort.Strings(deeper)
			f.Real, f.Deep = deeper, true
			f.Broken = fmt.Sprintf("The game can't load it, because there is another folder around %s.", quote(append([]string{}, deeper...), 3))
		} else {
			return nil
		}
		return f
	}
	info := parseToc(string(toc))
	if title := versionInTitle.ReplaceAllString(info["title"], ""); title != "" {
		f.Title = title
	}
	f.Version = info["version"]
	f.Game, _ = strconv.Atoi(info["interface"])
	f.PartOf = info["x-part-of"]
	f.Follows = words(info["x-ebonapi-legacy"]) // whoever takes the place of others names them there, and leaves the own version off then
	f.Knows = words(info["optionaldeps"])
	for _, key := range slices.Sorted(maps.Keys(info)) {
		if strings.HasPrefix(key, "dep") || key == "requireddeps" {
			f.Needs = append(f.Needs, words(info[key])...)
		}
	}
	f.Saved = append(words(info["savedvariables"]), words(info["savedvariablespercharacter"])...)

	r := &reader{facts: f, source: s, seen: map[string]bool{}, kept: map[string]bool{}}
	for _, line := range strings.Split(string(toc), "\n") {
		if line = strings.TrimSpace(strings.TrimPrefix(line, "\uFEFF")); line != "" && line[0] != '#' {
			r.load(line)
		}
	}
	for name, w := range f.Writes {
		w.Keeps = r.kept[name]
		f.Writes[name] = w
	}
	return f
}

type reader struct {
	*facts
	source *fileSource
	seen   map[string]bool
	kept   map[string]bool // global things that the addon refers to without calling them
}

var (
	xmlFile  = regexp.MustCompile(`(?i)<(?:Script|Include)\s+file\s*=\s*"([^"]+)"`)
	xmlFrame = regexp.MustCompile(`<(Frame|Button|CheckButton|StatusBar|EditBox|Slider|ScrollFrame|GameTooltip|Cooldown|MessageFrame|ScrollingMessageFrame|SimpleHTML|PlayerModel|Model|ColorSelect|Minimap)\s[^>]*?\bname\s*=\s*"([A-Za-z_]\w*)"`)
	lateBlob = regexp.MustCompile(`(?m)^\s*SLASH_\w+\s*=\s*"(/[^"\s]+)"`)
)

func (r *reader) load(name string) {
	data, real := r.source.get(name)
	if data == nil || r.seen[real] || libraryFile.MatchString(real) {
		return
	}
	r.seen[real] = true
	switch strings.ToLower(path.Ext(real)) {
	case ".lua":
		if len(data) > readAtMost {
			for _, m := range lateBlob.FindAllSubmatch(data, -1) {
				r.slash(string(m[1]), spot{real, 0})
			}
			return
		}
		r.code(real, readLua(string(data)))
	case ".xml":
		text := string(data)
		for _, m := range xmlFrame.FindAllStringSubmatchIndex(text, -1) {
			r.put(text[m[4]:m[5]], write{spot: spot{real, 1 + strings.Count(text[:m[0]], "\n")}})
		}
		for _, m := range xmlFile.FindAllStringSubmatch(text, -1) {
			r.load(path.Join(path.Dir(real), strings.ReplaceAll(m[1], `\`, "/")))
		}
	}
}

func (r *reader) slash(command string, at spot) {
	command = strings.ToLower(command)
	if _, known := r.Slash[command]; !known && len(command) > 1 {
		r.Slash[command] = at
	}
}

func (r *reader) put(name string, w write) {
	if old, known := r.Writes[name]; known {
		w.spot, w.Func, w.Late, w.Shares = old.spot, w.Func || old.Func, w.Late || old.Late, w.Shares && old.Shares
	}
	r.Writes[name] = w
}

// block is a piece of code with its own local names, or an open bracket.
type block struct {
	kind  byte              // f function, b any other block, or the bracket
	names map[string]string // local name -> the global thing that it stands for, if it does
}

var (
	keywords     = set("and break do else elseif end false for function if in local nil not or repeat return then true until while")
	slashName    = regexp.MustCompile(`^SLASH_\w+?\d+$`)
	joinsChannel = set("JoinChannelByName JoinTemporaryChannel JoinPermanentChannel")
)

// Functions of newer game versions that many addons bring along. Whoever comes first, they all do the same.
var borrowed = regexp.MustCompile(`^(C_[A-Z]\w*|Mixin|CreateFromMixins|CreateAndInitFromMixin|tIndexOf|tInvert|tFilter|nop)(\.|$)`)

// A name counts when it is taken while the addon loads. Inside of functions only what clearly belongs to somebody else
// counts, because small addons drop names like "i" there all the time.
func foreign(name string) bool {
	root, rest, _ := strings.Cut(name, ".")
	return gameNames[name] || rest != "" && (root == "ProjectEbonhold" || root == "StaticPopupDialogs" || root == "SlashCmdList")
}

func (r *reader) code(file string, t []token) {
	at := func(i int) token {
		if i < 0 || i >= len(t) {
			return token{}
		}
		return t[i]
	}
	word := func(i int, text string) bool { return at(i).kind == 'n' && at(i).text == text }
	stack := []block{{'b', nil}}
	functions := 0 // how many of them are functions
	push := func(kind byte, names map[string]string) {
		if kind == 'f' {
			functions++
		}
		stack = append(stack, block{kind, names})
	}
	// pop closes the innermost block of that sort, and whatever is still open inside of it
	pop := func(kinds string) {
		for i := len(stack) - 1; i > 0; i-- {
			if strings.IndexByte(kinds, stack[i].kind) >= 0 {
				for _, b := range stack[i:] {
					if b.kind == 'f' {
						functions--
					}
				}
				stack = stack[:i]
				return
			}
		}
	}
	local := func(name string) (string, bool) {
		for i := len(stack) - 1; i >= 0; i-- {
			if stands, known := stack[i].names[name]; known {
				return stands, true
			}
		}
		return "", false
	}
	declare := func(name, stands string) {
		top := &stack[len(stack)-1]
		if top.names == nil {
			top.names = map[string]string{}
		}
		top.names[name] = stands
	}
	deep := func() bool { return functions > 0 }
	// thing reads a name like Foo.Bar.Baz at i: what it stands for globally ("" for something local), and where it ends
	thing := func(i int) (string, int) {
		root := at(i)
		name, end := root.text, i+1
		if !root.global {
			if stands, known := local(root.text); known {
				name = stands
			}
		}
		for pieces := 1; ; pieces++ {
			next := ""
			if at(end).kind == '.' && at(end+1).kind == 'n' {
				next, end = at(end+1).text, end+2
			} else if at(end).kind == '[' && at(end+1).kind == 's' && at(end+2).kind == ']' {
				next, end = at(end+1).text, end+3
			} else {
				break
			}
			if name == "_G" {
				name = next
			} else if pieces > 12 {
				name = ""
			} else if name != "" {
				name += "." + next
			}
		}
		if at(end).kind == '[' { // a name that is only known while it runs
			name = ""
		}
		return name, end
	}
	params := func(i int, method bool) (map[string]string, int) {
		names := map[string]string{}
		if method {
			names["self"] = ""
		}
		for ; i < len(t) && t[i].kind != ')'; i++ {
			if t[i].kind == 'n' {
				names[t[i].text] = ""
			}
		}
		return names, i
	}
	take := func(name string, i, value int) { // name = value
		if name == "" || name == "_G" || borrowed.MatchString(name) {
			return
		}
		if slashName.MatchString(name) {
			if at(value).kind == 's' && strings.HasPrefix(at(value).text, "/") {
				r.slash(at(value).text, spot{file, at(i).line})
			}
			return
		}
		if deep() && !foreign(name) {
			return
		}
		same, end := "", 0
		if at(value).kind == 'n' && !keywords[at(value).text] {
			same, end = thing(value)
		}
		first := word(i-1, "then") && at(i-2).text == at(i).text && word(i-3, "not") // if not X then X = ...
		r.put(name, write{spot: spot{file, at(i).line}, Func: word(value, "function"), Late: deep(), Shares: first || same == name && word(end, "or")})
	}

	var loop map[string]string                        // names of a for, until its do
	for i := 0; i < len(t) && len(stack) < 250; i++ { // the game itself doesn't take code that is nested deeper
		one := t[i]
		switch one.kind {
		case '(', '{', '[':
			push(one.kind, nil)
			continue
		case ')':
			pop("(")
			continue
		case '}':
			pop("{")
			continue
		case ']':
			pop("[")
			continue
		case 'n':
		default:
			continue
		}
		if before := at(i - 1).kind; before == '.' || before == ':' {
			if before == ':' && one.text == "RegisterChatCommand" && at(i+1).kind == '(' {
				j := i + 2
				if at(j).kind == '{' { // older versions of that library take a list: {"/foo", "/f"}
					j++
				}
				for ; at(j).kind == 's'; j += 2 {
					r.slash("/"+strings.TrimPrefix(at(j).text, "/"), spot{file, one.line})
					if at(i+2).kind != '{' || at(j+1).kind != ',' {
						break
					}
				}
			}
			continue
		}
		if !one.global && keywords[one.text] {
			switch one.text {
			case "function":
				method, j := false, i+1
				if at(j).kind == 'n' {
					var name string
					name, j = thing(j)
					if at(j).kind == ':' && at(j+1).kind == 'n' {
						method = true
						if name != "" {
							name += "." + at(j+1).text
						}
						j += 2
					}
					if name != "" && !(deep() && !foreign(name)) && !borrowed.MatchString(name) {
						r.put(name, write{spot: spot{file, one.line}, Func: true, Late: deep()})
					}
				}
				names, end := params(j, method)
				push('f', names)
				i = end
			case "local":
				if word(i+1, "function") {
					declare(at(i+2).text, "")
					names, end := params(i+3, false)
					push('f', names)
					i = end
					continue
				}
				var names []string
				j := i + 1
				for ; at(j).kind == 'n'; j += 2 {
					names = append(names, at(j).text)
					if at(j+1).kind != ',' {
						j++
						break
					}
				}
				stands := ""
				if at(j).kind == '=' && len(names) == 1 && at(j+1).kind == 'n' && !keywords[at(j+1).text] {
					name, end := thing(j + 1)
					if next := at(end); next.kind != '(' && next.kind != ':' && next.kind != '{' && next.kind != 's' {
						stands = name
						r.kept[name] = true
					}
				}
				for _, name := range names {
					declare(name, stands)
				}
				i = j - 1
			case "for":
				loop = map[string]string{}
				for i++; at(i).kind == 'n' && !word(i, "in"); i++ {
					loop[at(i).text] = ""
					if at(i+1).kind != ',' {
						break
					}
					i++
				}
			case "do":
				push('b', loop)
				loop = nil
			case "then", "repeat":
				push('b', nil)
			case "else":
				pop("b")
				push('b', nil)
			case "elseif", "until":
				pop("b")
			case "end":
				pop("fb")
			}
			continue
		}
		name, end := thing(i)
		inside := stack[len(stack)-1].kind
		if inside == 'f' || inside == 'b' { // a statement starts here, or an expression goes on
			if at(end).kind == '=' && at(end+1).kind != '=' {
				take(name, i, end+1)
				i = end
				continue
			}
			if at(end).kind == ',' { // A, B = 1, 2
				type target struct {
					name string
					at   int
				}
				list := []target{{name, i}}
				j := end
				for at(j).kind == ',' && at(j+1).kind == 'n' && !keywords[at(j+1).text] && len(list) < 12 {
					next, after := thing(j + 1)
					list = append(list, target{next, j + 1})
					j = after
				}
				if at(j).kind == '=' && at(j+1).kind != '=' {
					value := j + 1
					for _, one := range list {
						take(one.name, one.at, value)
						if at(value+1).kind == ',' {
							value += 2
						} else { // not that simple, or the last one
							value = len(t)
						}
					}
					i = j
					continue
				}
			}
		}
		switch open := at(end).kind; {
		case open == '(' && name == "CreateFrame" && at(end+1).kind == 's' && at(end+2).kind == ',' && at(end+3).kind == 's' && (at(end+4).kind == ',' || at(end+4).kind == ')'):
			if title := at(end + 3).text; title != "" && !strings.Contains(title, "$") && !deep() {
				r.put(title, write{spot: spot{file, one.line}})
			}
		case open == '(' && joinsChannel[name]:
			if r.Joins.File == "" {
				r.Joins = spot{file, one.line}
			}
		case open != '(' && open != ':' && open != 's' && open != '{' && name != "":
			r.kept[name] = true
		}
		i = end - 1
	}
}

// clash is one problem, in words for people.
type clash struct {
	Kind    string   `json:"kind"`
	Bad     bool     `json:"bad"`     // something is broken for sure, not just maybe
	Names   []string `json:"names"`   // which addons it is about
	Folders []string `json:"folders"` // and their folders, in the same order
	Text    string   `json:"text"`
	Why     []string `json:"why"`  // where that is in the files
	Need    string   `json:"need"` // the folder that is missing
	Fix     bool     `json:"fix"`  // app.fix can repair it
}

// byLoading is the order in which the game loads addons: by the name of their folders, but what others need comes first.
func byLoading(all []*facts) []*facts {
	byName := map[string]*facts{}
	list := append([]*facts{}, all...)
	sort.Slice(list, func(i, j int) bool { return strings.ToLower(list[i].Folder) < strings.ToLower(list[j].Folder) })
	for _, f := range list {
		byName[strings.ToLower(f.Folder)] = f
	}
	var out []*facts
	done := map[*facts]bool{}
	var visit func(f *facts)
	visit = func(f *facts) {
		if done[f] {
			return
		}
		done[f] = true
		for _, list := range [][]string{f.Needs, f.Knows} {
			for _, need := range list {
				if other := byName[strings.ToLower(need)]; other != nil {
					visit(other)
				}
			}
		}
		out = append(out, f)
	}
	for _, f := range list {
		visit(f)
	}
	return out
}

// family is what the modules of one big addon have in common: DBM-Core for DBM-Icecrown.
func family(f *facts, byName map[string]*facts) string {
	if f.PartOf != "" {
		return strings.ToLower(f.PartOf)
	}
	for range 5 {
		up := f
		for _, need := range f.Needs {
			if other := byName[strings.ToLower(need)]; other != nil && sameStart(other.Folder, f.Folder) {
				up = other
				break
			}
		}
		if up == f {
			break
		}
		f = up
	}
	return strings.ToLower(f.Folder)
}

// sameStart: DBM-Core and DBM-Icecrown, Bagnon and Bagnon_Config
func sameStart(one, other string) bool {
	cut := func(name string) string {
		if i := strings.IndexAny(name[min(len(name), 2):], "-_ "); i >= 0 {
			name = name[:i+2]
		}
		return strings.ToLower(name)
	}
	a, b := cut(one), cut(other)
	return a == b || strings.HasPrefix(a, b) || strings.HasPrefix(b, a)
}

func quote(names []string, most int) string {
	sort.Strings(names)
	if len(names) > most {
		return strings.Join(names[:most], ", ") + fmt.Sprintf(" and %d more", len(names)-most)
	}
	if len(names) > 1 {
		return strings.Join(names[:len(names)-1], ", ") + " and " + names[len(names)-1]
	}
	return strings.Join(names, "")
}

// vet compares all addons with each other.
func vet(all []*facts) []clash {
	order := byLoading(all)
	byName, titles := map[string]*facts{}, map[string]int{}
	for _, f := range order {
		byName[strings.ToLower(f.Folder)] = f
		titles[f.Title]++
	}
	call := func(f *facts) string {
		if titles[f.Title] > 1 { // two of them have the same title
			return f.Folder
		}
		return f.Title
	}
	found := []clash{}
	for _, f := range order {
		if f.Own {
			continue
		}
		one := clash{Bad: true, Names: []string{call(f)}, Folders: []string{f.Folder}}
		if f.Broken != "" {
			one.Kind, one.Text, one.Fix = "broken", f.Broken, true
			for _, real := range f.Real {
				if other := byName[strings.ToLower(real)]; other != nil && other != f {
					one.Text, one.Fix = fmt.Sprintf("This is a second copy of %s, and the game ignores it because of its folder's name. You can remove it.", other.Title), false
				} else if protected(real) {
					one.Fix = false
				}
			}
			found = append(found, one)
			continue
		}
		for _, need := range f.Needs {
			if other := byName[strings.ToLower(need)]; !protected(need) && (other == nil || other.Broken != "") {
				one.Kind, one.Need, one.Text = "needs", need, fmt.Sprintf("It needs %s, and that isn't in your AddOns folder. The game won't load it without that.", need)
				found = append(found, one)
			}
		}
		if f.Game > wrathVersion+99 || f.Game > 0 && f.Game < 30000 {
			one.Kind, one.Need, one.Bad = "version", "", f.Game > wrathVersion+99
			one.Text = fmt.Sprintf("It's made for version %s of the game, and Ebonhold runs 3.3.5. It may not work.", gameVersion(f.Game))
			if one.Bad {
				one.Text = strings.Replace(one.Text, "may", "will most likely", 1)
			}
			found = append(found, one)
		}
	}
	found = append(found, pairs(order, byName, call)...)
	var channels []string
	for _, f := range order {
		if f.Joins.File != "" && !f.Own {
			channels = append(channels, call(f))
		}
	}
	if len(channels) >= 7 {
		found = append(found, clash{Kind: "channels", Names: []string{"Chat channels"}, Folders: []string{}, Text: fmt.Sprintf("%d of your addons open a chat channel of their own: %s. The game only allows 10 channels, and General, Trade and the others count too. Once all are taken, some of these addons can't talk to other players.",
			len(channels), quote(channels, 12))})
	}
	weight := func(c clash) int {
		if c.Bad {
			return 0
		}
		return 1 + strings.Index("twice job game ebonhold names popup version channels slash", c.Kind)
	}
	sort.SliceStable(found, func(i, j int) bool { return weight(found[i]) < weight(found[j]) })
	return found
}

func gameVersion(number int) string {
	return fmt.Sprintf("%d.%d.%d", number/10000, number/100%100, number%100)
}

// shared is what two addons both use.
type shared struct {
	saved, slash, names, popups []string
	game, forge                 []string // where one takes away what the other has done
	takes, loses                *facts   // which one that is, at the last of these names
	job                         []string // functions of the game that both take over, in whatever way
	why                         []string
}

func pairs(order []*facts, byName map[string]*facts, call func(*facts) string) []clash {
	type pair struct{ a, b int } // a loads first
	both := map[pair]*shared{}
	of := func(a, b int) *shared {
		if both[pair{a, b}] == nil {
			both[pair{a, b}] = &shared{}
		}
		return both[pair{a, b}]
	}
	related := func(a, b *facts) bool {
		return a.Own && b.Own || contains(a.Needs, b.Folder) || contains(b.Needs, a.Folder) || contains(a.Knows, b.Folder) || contains(b.Knows, a.Folder) ||
			family(a, byName) == family(b, byName)
	}
	where := func(f *facts, s spot) string {
		if s.Line > 0 {
			return fmt.Sprintf("%s/%s, line %d", f.Folder, s.File, s.Line)
		}
		return f.Folder + "/" + s.File
	}
	// each calls for every two addons that use the same name
	each := func(users map[string][]int, use func(name string, a, b int)) {
		names := make([]string, 0, len(users))
		for name, list := range users {
			if len(list) > 1 {
				names = append(names, name)
			}
		}
		sort.Strings(names)
		for _, name := range names {
			list := users[name]
			for x := range list {
				for _, b := range list[x+1:] {
					if !related(order[list[x]], order[b]) {
						use(name, list[x], b)
					}
				}
			}
		}
	}
	saved, slash, writes := map[string][]int{}, map[string][]int{}, map[string][]int{}
	for i, f := range order {
		if f.Broken != "" {
			continue
		}
		seen := map[string]bool{}
		for _, name := range f.Saved {
			if !seen[name] {
				saved[name] = append(saved[name], i)
			}
			seen[name] = true
		}
		for name := range f.Slash {
			slash[name] = append(slash[name], i)
		}
		for name := range f.Writes {
			writes[name] = append(writes[name], i)
		}
	}
	each(saved, func(name string, a, b int) { s := of(a, b); s.saved = append(s.saved, name) })
	each(slash, func(name string, a, b int) {
		s := of(a, b)
		s.slash = append(s.slash, name)
		s.why = append(s.why, fmt.Sprintf("%s: %s and %s", name, where(order[a], order[a].Slash[name]), where(order[b], order[b].Slash[name])))
	})
	each(writes, func(name string, a, b int) {
		root, rest, _ := strings.Cut(name, ".")
		ofGame, own := gameNames[name], order[a].Own || order[b].Own
		if root == "SlashCmdList" || root == "ProjectEbonhold" && (own || rest == "") || rest != "" && own {
			return // the commands say it better, and everybody hangs something onto what belongs to the game
		}
		first, last := order[a], order[b]
		if first.Writes[name].Late && !last.Writes[name].Late { // it loads first, but does this only later on
			first, last = last, first
		}
		before, after := first.Writes[name], last.Writes[name]
		if ofGame && !own {
			of(a, b).job = append(of(a, b).job, name)
		}
		if root != "StaticPopupDialogs" && (after.Keeps || after.Shares) { // it passes on what was there before
			return
		}
		s := of(a, b)
		s.takes, s.loses = last, first
		switch {
		case root == "StaticPopupDialogs" && rest != "":
			s.popups = append(s.popups, rest)
		case ofGame:
			s.game = append(s.game, name)
		case root == "ProjectEbonhold":
			s.forge = append(s.forge, rest)
		default:
			s.names = append(s.names, name)
		}
		s.why = append(s.why, fmt.Sprintf("%s: %s and %s", name, where(first, before.spot), where(last, after.spot)))
	})

	keys := make([]pair, 0, len(both))
	for p := range both {
		keys = append(keys, p)
	}
	sort.Slice(keys, func(i, j int) bool { return keys[i].a < keys[j].a || keys[i].a == keys[j].a && keys[i].b < keys[j].b })
	found := []clash{}
	for _, p := range keys {
		if a, b := order[p.a], order[p.b]; !contains(a.Follows, b.Folder) && !contains(b.Follows, a.Folder) {
			found = append(found, both[p].words(a, b, call)...)
		}
	}
	for _, f := range order {
		for _, name := range f.Follows {
			if old := byName[strings.ToLower(name)]; old != nil && old.Broken == "" {
				found = append(found, clash{Kind: "twice", Names: []string{call(f), call(old)}, Folders: []string{f.Folder, old.Folder},
					Text: fmt.Sprintf("%s is made to take the place of %s, and stays off as long as both are there. Keep only one.", call(f), call(old))})
			}
		}
	}
	return found
}

// words says what two addons do to each other.
func (s *shared) words(a, b *facts, call func(*facts) string) []clash {
	why := s.why
	if len(why) > 12 {
		why = append(append([]string{}, why[:12]...), fmt.Sprintf("and %d more", len(why)-12))
	}
	var found []clash
	add := func(kind string, bad bool, text string, args ...any) {
		found = append(found, clash{Kind: kind, Bad: bad, Names: []string{call(a), call(b)}, Folders: []string{a.Folder, b.Folder}, Why: why, Text: fmt.Sprintf(text, args...)})
	}
	common := len(s.names) + len(s.popups)
	if len(s.saved) > 0 && len(s.slash)+common > 0 || common > 4 && 3*common > min(len(a.Writes), len(b.Writes)) {
		add("twice", true, "They look like two versions of the same addon. They use the same names for their parts, so they break each other. Keep only one.")
		return found
	}
	if len(s.saved) > 0 {
		add("saved", true, "Both keep their settings under the same name (%s). Each one overwrites the settings of the other.", quote(s.saved, 3))
	}
	if len(s.job) > 3 {
		add("job", false, "Both take over the same parts of the game (%s). They seem to be made for the same job, so you'll want only one of them.", quote(s.job, 3))
	} else if len(s.game) > 0 {
		add("game", false, "Both replace %s of the game (%s). %s comes last and doesn't pass it on, so %s may lose that part.", many(len(s.game), "a function", "functions"), quote(s.game, 3), call(s.takes), call(s.loses))
	}
	if len(s.forge) > 0 {
		add("ebonhold", false, "Both replace %s of Ebonhold's own interface (%s). %s comes last and doesn't pass it on, so %s may lose that part.", many(len(s.forge), "a function", "functions"), quote(s.forge, 3), call(s.takes), call(s.loses))
	}
	if len(s.popups) > 0 {
		add("popup", false, "Both have a question window called %s. One of them may show the other one's question.", quote(s.popups, 3))
	}
	if len(s.names) > 0 {
		add("names", false, "Both use the name %s for a part of theirs. %s loads later and takes it away from %s.", quote(s.names, 3), call(s.takes), call(s.loses))
	}
	if len(s.slash) > 0 {
		text := fmt.Sprintf("Both use the command %s, and only one of them gets it.", quote(s.slash, 4))
		if len(s.slash) > 1 {
			text = fmt.Sprintf("Both use the commands %s, and only one of them gets each.", quote(s.slash, 4))
		}
		for _, f := range []*facts{a, b} {
			var more []string
			for name := range f.Slash {
				if !contains(s.slash, name) {
					more = append(more, name)
				}
			}
			if len(more) > 0 {
				text += fmt.Sprintf(" %s also has %s.", call(f), quote(more, 2))
			}
		}
		add("slash", false, "%s", text)
	}
	return found
}

func many(n int, one, more string) string {
	if n == 1 {
		return one
	}
	return fmt.Sprintf("%d %s", n, more)
}
