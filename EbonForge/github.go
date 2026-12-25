package main

import (
	"bufio"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Finding the newest version of an addon on its author's GitHub page, and downloading it.
//
// GitHub's API allows only 60 requests an hour without a login, so it is asked for one thing alone: the files of a
// release that is about to be installed. Everything else uses the normal pages and git's own protocol.

const agent = "EbonForge (+https://github.com/myAgentic/Moophistos-Addons)"

type github struct {
	web, api, code, raw string // where to ask; tests put their own server here
	trusted             func(*url.URL) bool
	client              *http.Client
}

func newGithub() *github {
	g := &github{web: "https://github.com", api: "https://api.github.com", code: "https://codeload.github.com",
		raw: "https://raw.githubusercontent.com"}
	g.trusted = func(u *url.URL) bool {
		host := strings.ToLower(u.Hostname())
		return u.Scheme == "https" && (host == "github.com" || strings.HasSuffix(host, ".github.com") ||
			strings.HasSuffix(host, ".githubusercontent.com"))
	}
	g.start()
	return g
}

func (g *github) start() {
	transport := http.DefaultTransport.(*http.Transport).Clone()
	transport.ResponseHeaderTimeout = 30 * time.Second
	g.client = &http.Client{Transport: transport, CheckRedirect: func(r *http.Request, via []*http.Request) error {
		if len(via) > 6 {
			return errors.New("GitHub sent this download in circles")
		}
		if !g.trusted(r.URL) {
			return fmt.Errorf("GitHub sent this download on to %s, which EbonForge doesn't use", r.URL.Host)
		}
		return nil
	}}
}

// version is something that can be installed. id tells two versions apart, label is for people.
type version struct {
	ID    string // "r:<tag>" for a release, "c:<commit>" for the newest state of the project
	Label string
	Repo  string // the project's present name, if it moved
	tag   string
	sha   string
}

type busyError struct{ wait time.Duration }

func (e busyError) Error() string {
	return fmt.Sprintf("GitHub asks to wait a little. Try again in %d minutes", max(1, int(e.wait.Minutes()+0.9)))
}

var errGone = errors.New("the author's GitHub page is gone or private")

func (g *github) get(ctx context.Context, address string, follow bool) (*http.Response, error) {
	u, err := url.Parse(address)
	if err != nil || !g.trusted(u) {
		return nil, errors.New("that isn't a GitHub address")
	}
	r, err := http.NewRequestWithContext(ctx, "GET", address, nil)
	if err != nil {
		return nil, err
	}
	r.Header.Set("User-Agent", agent)
	client := *g.client
	if !follow {
		client.CheckRedirect = func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }
	}
	resp, err := client.Do(r)
	if err != nil {
		return nil, plainNetError(err)
	}
	switch resp.StatusCode {
	case 403, 429:
		resp.Body.Close()
		wait := 15 * time.Minute
		if seconds, err := strconv.Atoi(resp.Header.Get("Retry-After")); err == nil {
			wait = time.Duration(seconds) * time.Second
		} else if at, err := strconv.ParseInt(resp.Header.Get("X-RateLimit-Reset"), 10, 64); err == nil {
			wait = time.Until(time.Unix(at, 0))
		}
		return nil, busyError{wait}
	case 404, 410, 451:
		resp.Body.Close()
		return nil, errGone
	}
	if resp.StatusCode >= 400 {
		resp.Body.Close()
		return nil, fmt.Errorf("GitHub answered with error %d", resp.StatusCode)
	}
	return resp, nil
}

func plainNetError(err error) error {
	var wrapped *url.Error
	if errors.As(err, &wrapped) {
		err = wrapped.Err
	}
	text := err.Error()
	if errors.Is(err, context.Canceled) {
		return err
	}
	if strings.Contains(text, "lookup ") || strings.Contains(text, "no route") || strings.Contains(text, "unreachable") {
		return errors.New("no connection to GitHub. Are you online?")
	}
	if errors.Is(err, context.DeadlineExceeded) || strings.Contains(text, "timeout") || strings.Contains(text, "Timeout") {
		return errors.New("GitHub didn't answer in time")
	}
	return err
}

var (
	repoName  = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9._-]{1,100}$`)
	commitID  = regexp.MustCompile(`^[0-9a-f]{40}$`)
	assetLink = regexp.MustCompile(`href="([^"]*/releases/download/[^"]+)"`)
)

func validRepo(repo string) bool {
	return repoName.MatchString(repo) && !strings.HasSuffix(repo, "/.") && !strings.HasSuffix(repo, "/..")
}

// inside is a path on the GitHub site without its leading slash: owner/project/...
func (g *github) inside(path string) string {
	base, _ := url.Parse(g.web)
	return strings.TrimPrefix(strings.TrimPrefix(path, base.Path), "/")
}

// newest asks for the latest release, or for the newest commit where there is none or branch is set.
func (g *github) newest(ctx context.Context, repo string, branch bool) (version, error) {
	if !validRepo(repo) {
		return version{}, errors.New("that isn't a GitHub project")
	}
	for range 4 {
		if branch {
			break
		}
		resp, err := g.get(ctx, g.web+"/"+repo+"/releases/latest", false)
		if err != nil {
			return version{}, err
		}
		resp.Body.Close()
		if resp.StatusCode < 300 {
			break
		}
		to, err := resp.Location()
		if err != nil || !g.trusted(to) {
			return version{}, errors.New("GitHub gave an answer that makes no sense")
		}
		pieces := strings.SplitN(g.inside(to.EscapedPath()), "/", 5)
		if len(pieces) < 3 || !validRepo(pieces[0]+"/"+pieces[1]) {
			return version{}, errors.New("GitHub gave an answer that makes no sense")
		}
		repo = pieces[0] + "/" + pieces[1] // authors rename their projects
		if len(pieces) == 5 && pieces[3] == "tag" {
			tag, err := url.PathUnescape(pieces[4])
			if err != nil || tag == "" {
				return version{}, errors.New("GitHub gave an answer that makes no sense")
			}
			return version{ID: "r:" + tag, Label: strings.TrimPrefix(tag, "v"), Repo: repo, tag: tag}, nil
		}
		if len(pieces) == 3 { // /releases: there are none
			break
		}
	}
	return g.head(ctx, repo)
}

// head reads the newest commit the way git does it.
func (g *github) head(ctx context.Context, repo string) (version, error) {
	resp, err := g.get(ctx, g.web+"/"+repo+".git/info/refs?service=git-upload-pack", true)
	if err != nil {
		return version{}, err
	}
	defer resp.Body.Close()
	if now, _, ok := strings.Cut(g.inside(resp.Request.URL.Path), ".git/"); ok && validRepo(now) {
		repo = now
	}
	lines := bufio.NewReader(io.LimitReader(resp.Body, 1<<20))
	for range 4 {
		size := make([]byte, 4)
		if _, err := io.ReadFull(lines, size); err != nil {
			break
		}
		n, err := strconv.ParseUint(string(size), 16, 16)
		if err != nil {
			break
		}
		if n <= 4 {
			continue
		}
		line := make([]byte, n-4)
		if _, err := io.ReadFull(lines, line); err != nil {
			break
		}
		text, _, _ := strings.Cut(string(line), "\x00")
		sha, name, _ := strings.Cut(strings.TrimSpace(text), " ")
		if name == "HEAD" && commitID.MatchString(sha) {
			return version{ID: "c:" + sha, Label: sha[:7], Repo: repo, sha: sha}, nil
		}
	}
	return version{}, errors.New("this GitHub project is empty")
}

type asset struct {
	Name   string `json:"name"`
	URL    string `json:"browser_download_url"`
	Digest string `json:"digest"`
}

// assets lists the files of a release. When the API has had enough, the release page has the same list.
func (g *github) assets(ctx context.Context, repo, tag string) ([]asset, error) {
	resp, err := g.get(ctx, g.api+"/repos/"+repo+"/releases/tags/"+url.PathEscape(tag), true)
	if err == nil {
		defer resp.Body.Close()
		var release struct{ Assets []asset }
		if err := json.NewDecoder(io.LimitReader(resp.Body, 4<<20)).Decode(&release); err == nil {
			return release.Assets, nil
		}
	}
	resp, err = g.get(ctx, g.web+"/"+repo+"/releases/expanded_assets/"+url.PathEscape(tag), true)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	page, err := io.ReadAll(io.LimitReader(resp.Body, 4<<20))
	if err != nil {
		return nil, plainNetError(err)
	}
	var found []asset
	base, _ := url.Parse(g.web)
	for _, m := range assetLink.FindAllStringSubmatch(string(page), -1) {
		if to, err := base.Parse(strings.ReplaceAll(m[1], "&amp;", "&")); err == nil {
			name, _ := url.PathUnescape(path.Base(to.EscapedPath()))
			found = append(found, asset{Name: name, URL: to.String()})
		}
	}
	return found, nil
}

var notTheAddon = regexp.MustCompile(`(?i)source|\bsrc\b|win-?(x64|x86|32|64)|linux|macos|darwin`)

// pick chooses the file to install. want is a name from the list, folder the addon's folder.
func pick(files []asset, want, folder string) *asset {
	var zips []asset
	for _, f := range files {
		if !strings.EqualFold(path.Ext(f.Name), ".zip") {
			continue
		}
		if want != "" && strings.EqualFold(f.Name, want) {
			return &f
		}
		if !notTheAddon.MatchString(f.Name) {
			zips = append(zips, f)
		}
	}
	if len(zips) == 0 || want != "" {
		return nil
	}
	named := func(f asset) bool {
		return folder != "" && strings.HasPrefix(strings.ToLower(f.Name), strings.ToLower(folder))
	}
	sort.SliceStable(zips, func(i, j int) bool {
		if named(zips[i]) != named(zips[j]) {
			return named(zips[i])
		}
		return len(zips[i].Name) < len(zips[j].Name)
	})
	return &zips[0]
}

type download struct {
	path   string // temporary file, the caller removes it
	from   string
	source bool // a copy of the whole project, not a file the author packed
}

// fetch downloads a version into a temporary file.
func (g *github) fetch(ctx context.Context, v version, want, folder, dir string, progress func(done, total int64)) (*download, error) {
	from, digest, source := "", "", true
	if v.tag != "" {
		files, err := g.assets(ctx, v.Repo, v.tag)
		if err != nil {
			return nil, err
		}
		if file := pick(files, want, folder); file != nil {
			from, digest, source = file.URL, file.Digest, false
		} else {
			from = g.code + "/" + v.Repo + "/zip/refs/tags/" + url.PathEscape(v.tag)
		}
	} else {
		from = g.code + "/" + v.Repo + "/zip/" + v.sha
	}
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	resp, err := g.get(ctx, from, true)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.ContentLength > maxDownload {
		return nil, fmt.Errorf("this download has %d MB, that can't be an addon", resp.ContentLength>>20)
	}
	file, err := os.CreateTemp(dir, "download-*.zip")
	if err != nil {
		return nil, err
	}
	sum := sha256.New()
	stalled := time.AfterFunc(45*time.Second, cancel)
	defer stalled.Stop()
	buffer, done := make([]byte, 64<<10), int64(0)
	for {
		n, readErr := resp.Body.Read(buffer)
		if n > 0 {
			stalled.Reset(45 * time.Second)
			done += int64(n)
			sum.Write(buffer[:n])
			_, err = file.Write(buffer[:n])
			progress(done, resp.ContentLength)
		}
		if err == nil && done > maxDownload {
			err = fmt.Errorf("this download is larger than %d MB, that can't be an addon", maxDownload>>20)
		}
		if err == nil && readErr != nil && readErr != io.EOF {
			err = errors.New("the download broke off. Try again")
		}
		if err != nil || readErr == io.EOF {
			break
		}
	}
	if closed := file.Close(); err == nil {
		err = closed
	}
	if hexSum, ok := strings.CutPrefix(digest, "sha256:"); err == nil && ok && hexSum != hex.EncodeToString(sum.Sum(nil)) {
		err = errors.New("the download doesn't match the checksum on GitHub, so it was thrown away")
	}
	if err != nil {
		os.Remove(file.Name())
		return nil, err
	}
	return &download{path: file.Name(), from: from, source: source}, nil
}

// repoFrom reads the project's name out of a pasted link.
func repoFrom(link string) (string, bool) {
	link = strings.TrimSpace(link)
	if !strings.Contains(link, "://") {
		link = "https://" + link
	}
	u, err := url.Parse(link)
	if err != nil || (u.Scheme != "https" && u.Scheme != "http") {
		return "", false
	}
	host := strings.TrimPrefix(strings.ToLower(u.Hostname()), "www.")
	if host != "github.com" && host != "codeload.github.com" && host != "raw.githubusercontent.com" {
		return "", false
	}
	pieces := strings.Split(strings.Trim(u.Path, "/"), "/")
	if len(pieces) < 2 {
		return "", false
	}
	repo := pieces[0] + "/" + strings.TrimSuffix(pieces[1], ".git")
	return repo, validRepo(repo)
}
