package main

import (
	"context"
	_ "embed"
	"encoding/json"
	"errors"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
)

// The list of addons. It lives in this project on GitHub, so a new addon shows up for everyone without a new launcher.
// The copy inside the program is for the first start without a connection.

const listAddress = "/myAgentic/Moophistos-Addons/main/EbonForge/addons.json"

//go:embed addons.json
var builtInList []byte

type entry struct {
	ID     string   `json:"id"`
	Name   string   `json:"name"`
	By     string   `json:"by"`
	About  string   `json:"about"`
	Cat    string   `json:"cat"`
	Repo   string   `json:"repo"`
	Folder string   `json:"folder"` // the addon's main folder
	Post   string   `json:"post,omitempty"`
	Source string   `json:"source,omitempty"` // "branch": the author's releases are outdated
	Asset  string   `json:"asset,omitempty"`
	Needs  []string `json:"needs,omitempty"`
	// Modules makes it a suite: other addons of this list that are in its download, too. Whoever has the suite doesn't get them on their own as well.
	Modules []string `json:"modules,omitempty"`
	Note    string   `json:"note,omitempty"`
	counts
	Poster    string `json:"poster,omitempty"`    // who wrote the post, if that's another name than By
	Downloads int    `json:"downloads,omitempty"` // of all its releases on GitHub
}

type post struct {
	Name string `json:"name"`
	By   string `json:"by,omitempty"`
	Post string `json:"post"`
	Note string `json:"note,omitempty"`
	counts
}

// counts is what there was to see at an addon's post on Discord on the day in catalog.Counted. No program can look that
// up there, so somebody has to count.
type counts struct {
	Comments  int    `json:"comments,omitempty"`
	Reactions int    `json:"reactions,omitempty"`
	Tag       string `json:"tag,omitempty"` // the number of whoever wrote the post, for tagging them there
}

type catalog struct {
	Format     int    `json:"format"`
	Updated    string `json:"updated"`
	Counted    string `json:"counted"`
	Launcher   struct{ Version string }
	Forum      string   `json:"forum"`
	Categories []string `json:"categories"`
	Addons     []entry  `json:"addons"`
	Posts      []post   `json:"posts"`
}

var digits = regexp.MustCompile(`^[0-9]{15,22}$`)

// parseCatalog drops whatever isn't well formed, so a mistake in the list costs one addon and not all.
func parseCatalog(data []byte) (*catalog, error) {
	var c catalog
	if err := json.Unmarshal(data, &c); err != nil {
		return nil, err
	}
	if c.Format != 1 || !digits.MatchString(c.Forum) {
		return nil, errors.New("this list is for another version of EbonForge")
	}
	good, seen := c.Addons[:0], map[string]bool{}
	for _, e := range c.Addons {
		if e.ID == "" || e.Name == "" || strings.ContainsAny(e.ID, ":/\\ ") || seen[e.ID] || !validRepo(e.Repo) || !validPiece(e.Folder) || protected(e.Folder) {
			continue
		}
		if !digits.MatchString(e.Post) {
			e.Post = ""
		}
		if !digits.MatchString(e.Tag) {
			e.Tag = ""
		}
		seen[e.ID] = true
		good = append(good, e)
	}
	c.Addons = good
	for i := range c.Addons {
		c.Addons[i].Modules = slices.DeleteFunc(c.Addons[i].Modules, func(id string) bool {
			one := c.find(id)
			return one == nil || id == c.Addons[i].ID || len(one.Modules) > 0
		})
	}
	posts := c.Posts[:0]
	for _, p := range c.Posts {
		if !digits.MatchString(p.Tag) {
			p.Tag = ""
		}
		if p.Name != "" && digits.MatchString(p.Post) {
			posts = append(posts, p)
		}
	}
	c.Posts = posts
	if len(c.Addons) == 0 {
		return nil, errors.New("this list is empty")
	}
	return &c, nil
}

func (c *catalog) find(id string) *entry {
	for i := range c.Addons {
		if c.Addons[i].ID == id {
			return &c.Addons[i]
		}
	}
	return nil
}

// suiteOf finds the suite that has an addon as one of its modules.
func (c *catalog) suiteOf(id string) *entry {
	for i := range c.Addons {
		if contains(c.Addons[i].Modules, id) {
			return &c.Addons[i]
		}
	}
	return nil
}

// moduleIn finds the module of a suite that lives in this folder.
func (c *catalog) moduleIn(suite, folder string) *entry {
	if e := c.find(suite); e != nil {
		for _, id := range e.Modules {
			if one := c.find(id); one != nil && strings.EqualFold(one.Folder, folder) {
				return one
			}
		}
	}
	return nil
}

// storedCatalog is the last list that was downloaded, or the one inside the program if that is newer.
func storedCatalog(dir string) *catalog {
	own, err := parseCatalog(builtInList)
	if err != nil {
		panic("the built-in list is broken: " + err.Error())
	}
	if data, err := os.ReadFile(filepath.Join(dir, "addons.json")); err == nil {
		if c, err := parseCatalog(data); err == nil && c.Updated >= own.Updated {
			return c
		}
	}
	return own
}

func (g *github) catalog(ctx context.Context, dir string) (*catalog, error) {
	resp, err := g.get(ctx, g.raw+listAddress, true)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	data, err := io.ReadAll(io.LimitReader(resp.Body, 4<<20))
	if err != nil {
		return nil, plainNetError(err)
	}
	c, err := parseCatalog(data)
	if err != nil {
		return nil, err
	}
	writeFile(filepath.Join(dir, "addons.json"), data)
	return c, nil
}
