package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"math/rand"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"sync"
	"testing"
	"time"
)

func testGithub(server *httptest.Server) *github {
	g := newGithub()
	g.web, g.api, g.code, g.raw = server.URL, server.URL+"/api", server.URL+"/code", server.URL+"/raw"
	g.trusted = func(u *url.URL) bool { return strings.HasPrefix(u.Hostname(), "127.0.0.1") }
	g.stall = 400 * time.Millisecond
	return g
}

// A server that breaks each of its first downloads off after so many bytes. ranges: it can begin in the middle.
type breaking struct {
	sync.Mutex
	data   []byte
	after  []int
	ranges bool
	silent bool // it doesn't hang up, it only stops talking
	asked  []string
	digest string
}

func (b *breaking) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if strings.HasPrefix(r.URL.Path, "/api/") {
		fmt.Fprintf(w, `{"assets": [{"name": "Foo.zip", "browser_download_url": "http://%s/Foo.zip", "digest": "sha256:%s"}]}`, r.Host, b.digest)
		return
	}
	b.Lock()
	b.asked = append(b.asked, r.Header.Get("Range"))
	after := len(b.data)
	if len(b.after) > 0 {
		after, b.after = b.after[0], b.after[1:]
	}
	b.Unlock()
	from := 0
	if _, err := fmt.Sscanf(r.Header.Get("Range"), "bytes=%d-", &from); err == nil && b.ranges {
		w.Header().Set("Content-Range", fmt.Sprintf("bytes %d-%d/%d", from, len(b.data)-1, len(b.data)))
		w.Header().Set("Content-Length", fmt.Sprint(len(b.data)-from))
		w.WriteHeader(http.StatusPartialContent)
	} else {
		from = 0
		w.Header().Set("Content-Length", fmt.Sprint(len(b.data)))
	}
	end := min(len(b.data), from+after)
	w.Write(b.data[from:end])
	if end < len(b.data) {
		w.(http.Flusher).Flush()
		if b.silent {
			<-r.Context().Done()
		}
		panic(http.ErrAbortHandler)
	}
}

func TestDownloadGoesOn(t *testing.T) {
	data := make([]byte, 6<<20+123)
	rand.New(rand.NewSource(1)).Read(data)
	sum := sha256.Sum256(data)
	mega := 1 << 20
	for name, c := range map[string]struct {
		server *breaking
		asks   []string
		fails  bool
	}{
		"in one go":                      {&breaking{ranges: true}, []string{""}, false},
		"breaks off twice":               {&breaking{ranges: true, after: []int{2 * mega, 3 * mega}}, []string{"", "bytes=2097152-", "bytes=5242880-"}, false},
		"goes silent":                    {&breaking{ranges: true, silent: true, after: []int{2 * mega}}, []string{"", "bytes=2097152-"}, false},
		"can't begin in the middle":      {&breaking{after: []int{2 * mega}}, []string{"", "bytes=2097152-"}, false},
		"again and again, with progress": {&breaking{ranges: true, after: []int{mega + 9, mega + 9, mega + 9, mega + 9, mega + 9}}, nil, false},
		"never any further":              {&breaking{ranges: true, after: []int{5, 0, 0, 0, 0, 0}}, []string{"", "bytes=5-", "bytes=5-", "bytes=5-"}, true},
	} {
		b := c.server
		b.data, b.digest = data, hex.EncodeToString(sum[:])
		server := httptest.NewServer(b)
		g := testGithub(server)
		var last, total int64
		got, err := g.fetch(context.Background(), version{ID: "r:v1", Label: "1", Repo: "ann/foo", tag: "v1"}, "", "Foo", t.TempDir(), func(done, all int64) { last, total = done, all })
		if c.fails {
			if err == nil || !strings.Contains(err.Error(), "broke off") {
				t.Errorf("%s: %v", name, err)
			}
		} else if err != nil {
			t.Errorf("%s: %v", name, err)
		} else {
			file, _ := os.ReadFile(got.path)
			if !bytes.Equal(file, data) || last != int64(len(data)) || total != int64(len(data)) {
				t.Errorf("%s: %d bytes, said %d of %d", name, len(file), last, total)
			}
		}
		if c.asks != nil && strings.Join(b.asked, ",") != strings.Join(c.asks, ",") {
			t.Errorf("%s: asked for %q", name, b.asked)
		}
		server.Close()
	}
}

func TestStoppedDownload(t *testing.T) {
	data := make([]byte, 3<<20)
	sum := sha256.Sum256(data)
	b := &breaking{data: data, ranges: true, silent: true, after: []int{1 << 20}, digest: hex.EncodeToString(sum[:])}
	server := httptest.NewServer(b)
	defer server.Close()
	g := testGithub(server)
	g.stall = time.Minute
	ctx, cancel := context.WithCancel(context.Background())
	time.AfterFunc(300*time.Millisecond, cancel)
	begin := time.Now()
	if _, err := g.fetch(ctx, version{ID: "r:v1", Label: "1", Repo: "ann/foo", tag: "v1"}, "", "Foo", t.TempDir(), func(done, all int64) {}); err != context.Canceled || time.Since(begin) > 5*time.Second {
		t.Errorf("a stop during a download: %v after %v", err, time.Since(begin))
	}
}

// router passes connections on, until it forgets those that it has: nobody hears of it, the bytes just don't arrive.
type router struct {
	sync.Mutex
	net.Listener
	to     string
	forgot []*bool
	opened int
}

func (r *router) run() {
	for {
		in, err := r.Accept()
		if err != nil {
			return
		}
		out, err := net.Dial("tcp", r.to)
		if err != nil {
			in.Close()
			continue
		}
		dead := new(bool)
		r.Lock()
		r.forgot, r.opened = append(r.forgot, dead), r.opened+1
		r.Unlock()
		pass := func(a, b net.Conn) {
			buffer := make([]byte, 32<<10)
			for {
				n, err := a.Read(buffer)
				if err != nil {
					return
				}
				r.Lock()
				gone := *dead
				r.Unlock()
				if !gone {
					b.Write(buffer[:n])
				}
			}
		}
		go pass(in, out)
		go pass(out, in)
	}
}

func (r *router) forget() {
	r.Lock()
	defer r.Unlock()
	for _, dead := range r.forgot {
		*dead = true
	}
}

// A connection that has died without a word doesn't take the next requests down with it.
func TestDeadConnection(t *testing.T) {
	server := httptest.NewUnstartedServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { io.WriteString(w, r.Proto) }))
	server.EnableHTTP2 = true
	server.StartTLS()
	defer server.Close()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	r := &router{Listener: listener, to: server.Listener.Addr().String()}
	go r.run()
	defer r.Close()

	g := testGithub(server)
	transport := g.client.Transport.(*http.Transport)
	transport.TLSClientConfig = server.Client().Transport.(*http.Transport).TLSClientConfig.Clone()
	transport.ForceAttemptHTTP2 = true
	if transport.HTTP2 == nil || transport.HTTP2.SendPingTimeout == 0 {
		t.Fatal("nothing looks after the connections")
	}
	transport.HTTP2.SendPingTimeout, transport.HTTP2.PingTimeout = 300*time.Millisecond, 300*time.Millisecond
	ask := func() (string, error) {
		resp, err := g.get(context.Background(), "https://"+listener.Addr().String()+"/", true)
		if err != nil {
			return "", err
		}
		defer resp.Body.Close()
		text, err := io.ReadAll(resp.Body)
		return string(text), err
	}
	for range 3 {
		if proto, err := ask(); err != nil || proto != "HTTP/2.0" {
			t.Fatal(proto, err)
		}
	}
	if r.opened != 1 {
		t.Fatal("not over one connection:", r.opened)
	}
	r.forget()
	begin := time.Now()
	for n := range 3 {
		if proto, err := ask(); err != nil || proto != "HTTP/2.0" {
			t.Errorf("request %d after that: %s %v", n+1, proto, err)
		}
	}
	if spent := time.Since(begin); spent > 5*time.Second || r.opened != 2 {
		t.Errorf("it took %v and %d connections", spent, r.opened)
	}
}
