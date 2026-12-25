package main

import (
	"archive/zip"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// TestRealNeighbors compares a folder of downloaded addons with each other, as if all of them were installed:
// EBONFORGE_ZIPS=folder go test -run TestRealNeighbors -v .
func TestRealNeighbors(t *testing.T) {
	dir := os.Getenv("EBONFORGE_ZIPS")
	if dir == "" {
		t.Skip("only by hand")
	}
	files, _ := filepath.Glob(filepath.Join(dir, "*.zip"))
	seen := map[string]bool{}
	var all []*facts
	start := time.Now()
	for _, file := range files {
		z, err := zip.OpenReader(file)
		if err != nil {
			continue
		}
		p, err := readPack(&z.Reader, true)
		if err != nil {
			continue
		}
		for _, one := range p.Parts {
			key := strings.ToLower(one.Name)
			if seen[key] {
				one.Name += "@" + strings.SplitN(filepath.Base(file), "~", 2)[0]
				continue
			}
			seen[key] = true
			at := time.Now()
			f := readFacts(one.Name, one.source())
			if f == nil {
				t.Error("no facts", one.Name)
				continue
			}
			if took := time.Since(at); took > 300*time.Millisecond {
				fmt.Println("slow:", one.Name, took)
			}
			fmt.Printf("%-34s %3d names %2d commands %d settings  %v\n", one.Name, len(f.Writes), len(f.Slash), len(f.Saved), f.Joins.File)
			all = append(all, f)
		}
	}
	fmt.Println(len(all), "addons read in", time.Since(start))
	start = time.Now()
	for _, c := range vet(all) {
		fmt.Println(c.Kind, c.Bad, c.Folders, c.Text)
		for _, w := range c.Why {
			fmt.Println("       ", w)
		}
	}
	fmt.Println("compared in", time.Since(start))
}
