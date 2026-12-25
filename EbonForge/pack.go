package main

import (
	"archive/zip"
	"errors"
	"fmt"
	"hash/crc32"
	"io"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

// Reading a downloaded zip: which addon folders are in it, and which files may go into the game folder.
// Everything that isn't a known addon file stays out, above all programs and scripts.

const (
	maxDownload = 300 << 20 // bytes
	maxUnpacked = 1500 << 20
	maxFiles    = 40000
)

// What the 3.3.5 client loads from an addon folder, plus plain text for people.
var addonFiles = set(".toc .lua .xml .blp .tga .ttf .mp3 .ogg .wav .m2 .mdx .skin .anim .wmo .bls .sbt .txt .md")

// What an addon never needs and what could do harm outside the game. These get reported.
var programFiles = set(".exe .dll .bat .cmd .com .scr .pif .cpl .msi .msp .ps1 .psm1 .vbs .vbe .js .jse .wsf .hta .lnk .url " +
	".jar .reg .inf .sys .py .pyw .sh .rb .pl .command .app .dmg .pkg .apk .appimage .iso .chm .mpq")

var plainNames = regexp.MustCompile(`(?i)^(licen[cs]e|readme|changelog|copying|notice|authors|credits|version)$`)

var errOutside = errors.New("this download tries to write outside of its own folder, so nothing was installed")

func set(words string) map[string]bool {
	found := map[string]bool{}
	for _, word := range strings.Fields(words) {
		found[word] = true
	}
	return found
}

type packFile struct {
	entry *zip.File
	rel   string // path inside the addon folder, with forward slashes
}

// part is one addon folder of a download.
type part struct {
	Name    string    `json:"name"`
	Title   string    `json:"title"`
	Version string    `json:"version"`
	Notes   string    `json:"notes"`
	Bytes   int64     `json:"bytes"`
	Bad     []finding `json:"bad"` // what the safety check found
	Can     []string  `json:"can"` // what its code is able to do
	files   []packFile
}

type pack struct {
	Parts   []*part
	LeftOut []string // programs and scripts that were in the download
	Scanned bool     // an antivirus has seen it
}

// cleanName turns a name from a zip into a safe relative path. bad means the zip is trying something: the whole
// download is refused then. An empty name without bad is a file that can't exist on Windows and is skipped.
func cleanName(name string) (clean string, bad bool) {
	name = strings.TrimSuffix(strings.ReplaceAll(name, `\`, "/"), "/")
	if strings.HasPrefix(name, "/") || (len(name) > 1 && name[1] == ':') {
		return "", true
	}
	for _, piece := range strings.Split(name, "/") {
		if piece == ".." {
			return "", true
		}
		if !validPiece(piece) {
			clean = "-"
		}
	}
	if clean == "-" || name == "" {
		return "", false
	}
	return name, false
}

var deviceName = regexp.MustCompile(`(?i)^(con|prn|aux|nul|com[0-9]|lpt[0-9])(\..*)?$`)

func validPiece(piece string) bool {
	if piece == "" || piece == "." || strings.HasSuffix(piece, ".") || strings.HasSuffix(piece, " ") || deviceName.MatchString(piece) {
		return false
	}
	for _, r := range piece {
		if r < 32 || strings.ContainsRune(`<>:"|?*`, r) || r == 0xFFFD {
			return false
		}
	}
	return true
}

// The game's own addons are never replaced, whatever a download brings along.
func protected(folder string) bool {
	lower := strings.ToLower(folder)
	return lower == "projectebonhold" || strings.HasPrefix(lower, "blizzard_")
}

// readPack looks through a zip. source says that it is a copy of a whole project with its tools and tests, where only
// programs inside the addon folders are worth a warning.
func readPack(z *zip.Reader, source bool) (*pack, error) {
	type item struct {
		entry *zip.File
		name  string
	}
	var items []item
	var total uint64
	if len(z.File) > maxFiles {
		return nil, fmt.Errorf("this download has %d files, that can't be an addon", len(z.File))
	}
	tocs := map[string][]string{} // folder -> names of its .toc files
	for _, entry := range z.File {
		name, bad := cleanName(entry.Name)
		if bad {
			return nil, errOutside
		}
		if name == "" || entry.FileInfo().IsDir() || strings.HasSuffix(entry.Name, "/") || !entry.Mode().IsRegular() {
			continue
		}
		total += entry.UncompressedSize64
		items = append(items, item{entry, name})
		if strings.EqualFold(path.Ext(name), ".toc") {
			tocs[path.Dir(name)] = append(tocs[path.Dir(name)], path.Base(name))
		}
	}
	if total > maxUnpacked {
		return nil, fmt.Errorf("this download would unpack to %d MB, that can't be an addon", total>>20)
	}
	if len(tocs) == 0 {
		return nil, errors.New("there is no addon in this download (no .toc file)")
	}

	// Addon folders are the ones closest to the top. What lies deeper are libraries inside of them, or copies of other
	// addons for tests.
	depth := func(dir string) int {
		if dir == "." {
			return 0
		}
		return strings.Count(dir, "/") + 1
	}
	top := 1 << 30
	for dir := range tocs {
		top = min(top, depth(dir))
	}
	content := map[string]*zip.File{}
	for _, it := range items {
		content[it.name] = it.entry
	}
	found := &pack{}
	byDir := map[string]*part{}
	for dir, names := range tocs {
		if depth(dir) != top {
			continue
		}
		toc := mainToc(path.Base(dir), names, func(name string) map[string]string { return readToc(content[path.Join(dir, name)]) })
		name := strings.TrimSuffix(toc, path.Ext(toc))
		if protected(name) || !validPiece(name) || byDir[strings.ToLower(name)] != nil {
			continue
		}
		info := readToc(content[path.Join(dir, toc)])
		p := &part{Name: name, Title: info["title"], Version: info["version"], Notes: info["notes"]}
		if p.Title == "" {
			p.Title = name
		}
		found.Parts = append(found.Parts, p)
		byDir[dir] = p
	}
	if len(found.Parts) == 0 {
		return nil, errors.New("this download only has a copy of the game's own addon, which EbonForge never replaces")
	}
	seen := map[string]bool{}
	for _, it := range items {
		p, rel := owner(byDir, it.name)
		ext := strings.ToLower(path.Ext(it.name))
		if programFiles[ext] && (p != nil || !source) {
			found.LeftOut = append(found.LeftOut, path.Base(it.name))
		}
		if p == nil || strings.HasPrefix(rel, ".") || strings.Contains(rel, "/.") ||
			!(addonFiles[ext] || ext == "" && plainNames.MatchString(path.Base(it.name))) {
			continue
		}
		key := p.Name + "/" + strings.ToLower(rel) // Windows sees no difference between A.lua and a.lua
		if seen[key] {
			continue
		}
		seen[key] = true
		p.files = append(p.files, packFile{it.entry, rel})
		p.Bytes += int64(it.entry.UncompressedSize64)
	}
	sort.Slice(found.Parts, func(i, j int) bool {
		return strings.ToLower(found.Parts[i].Name) < strings.ToLower(found.Parts[j].Name)
	})
	sort.Strings(found.LeftOut)
	return found, nil
}

// owner finds the addon folder a file belongs to.
func owner(dirs map[string]*part, name string) (*part, string) {
	for dir := path.Dir(name); ; dir = path.Dir(dir) {
		if p := dirs[dir]; p != nil {
			if dir == "." {
				return p, name
			}
			return p, name[len(dir)+1:]
		}
		if dir == "." || dir == "/" {
			return nil, ""
		}
	}
}

// mainToc picks the .toc the game will load. The folder has to be called like it. Some addons bring one per game
// version (Questie-335.toc, Questie-Classic.toc), then it is the one for 3.3.5.
func mainToc(folder string, names []string, read func(name string) map[string]string) string {
	sort.Slice(names, func(i, j int) bool {
		if len(names[i]) != len(names[j]) {
			return len(names[i]) < len(names[j])
		}
		return names[i] < names[j]
	})
	for _, name := range names {
		if strings.EqualFold(strings.TrimSuffix(name, path.Ext(name)), folder) {
			return name
		}
	}
	for _, name := range names {
		if read(name)["interface"] == "30300" {
			return name
		}
	}
	return names[0]
}

var (
	tocLine  = regexp.MustCompile(`^\s*##\s*([\w-]+)\s*:\s*(.*?)\s*$`)
	leadingV = regexp.MustCompile(`^[vV]\.?\s*(\d)`) // v1.2 and 1.2 are the same, and look better the same way
	tocColor = regexp.MustCompile(`\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t`)
)

func readToc(entry *zip.File) map[string]string {
	r, err := entry.Open()
	if err != nil {
		return map[string]string{}
	}
	defer r.Close()
	text, _ := io.ReadAll(io.LimitReader(r, 64<<10))
	return parseToc(string(text))
}

func parseToc(text string) map[string]string {
	info := map[string]string{}
	for _, line := range strings.Split(strings.TrimPrefix(text, "\uFEFF"), "\n") {
		if m := tocLine.FindStringSubmatch(strings.TrimRight(line, "\r")); m != nil {
			key := strings.ToLower(m[1])
			if _, known := info[key]; !known {
				info[key] = strings.TrimSpace(tocColor.ReplaceAllString(strings.ToValidUTF8(m[2], ""), ""))
			}
		}
	}
	if strings.Contains(info["version"], "@") { // a placeholder that the author's build should have filled in
		delete(info, "version")
	} else if v := info["version"]; v != "" {
		info["version"] = leadingV.ReplaceAllString(v, "$1")
	}
	return info
}

// unpack writes the files of one part into dir and returns their checksums.
func (p *part) unpack(dir string) (map[string]uint32, error) {
	sums := map[string]uint32{}
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, err
	}
	for _, f := range p.files {
		target := filepath.Join(dir, filepath.FromSlash(f.rel))
		if inside, err := filepath.Rel(dir, target); err != nil || !filepath.IsLocal(inside) {
			return nil, errOutside
		}
		sum, err := unpackFile(f.entry, target)
		if err != nil {
			return nil, err
		}
		sums[f.rel] = sum
	}
	return sums, nil
}

func unpackFile(entry *zip.File, target string) (uint32, error) {
	if err := os.MkdirAll(filepath.Dir(target), 0o755); err != nil {
		return 0, err
	}
	in, err := entry.Open()
	if err != nil {
		return 0, fmt.Errorf("the download is damaged (%s)", path.Base(entry.Name))
	}
	defer in.Close()
	out, err := os.OpenFile(target, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o644)
	if err != nil {
		return 0, err
	}
	sum := crc32.NewIEEE()
	// never more than the zip announced, whatever it really holds
	n, err := io.Copy(io.MultiWriter(out, sum), io.LimitReader(in, int64(entry.UncompressedSize64)+1))
	if closed := out.Close(); err == nil {
		err = closed
	}
	if err == nil && uint64(n) != entry.UncompressedSize64 {
		err = zip.ErrFormat
	}
	if errors.Is(err, zip.ErrFormat) || errors.Is(err, zip.ErrChecksum) || errors.Is(err, io.ErrUnexpectedEOF) {
		err = fmt.Errorf("the download is damaged (%s)", path.Base(entry.Name))
	}
	return sum.Sum32(), err
}
