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

// TestRealAddons runs the safety check over a folder of downloaded addons, to see that it leaves ordinary ones alone:
// EBONFORGE_ZIPS=folder go test -run TestRealAddons -v .
func TestRealAddons(t *testing.T) {
	dir := os.Getenv("EBONFORGE_ZIPS")
	if dir == "" {
		t.Skip("only by hand")
	}
	files, _ := filepath.Glob(filepath.Join(dir, "*.zip"))
	checked, flagged := 0, 0
	for _, file := range files {
		z, err := zip.OpenReader(file)
		if err != nil {
			continue
		}
		p, err := readPack(&z.Reader, true)
		if err != nil {
			fmt.Println(filepath.Base(file), "-", err)
			z.Close()
			continue
		}
		start := time.Now()
		if err := p.check(nil, func(int64, int64) {}); err != nil {
			t.Error(file, err)
		}
		checked++
		var can []string
		bad := 0
		for _, one := range p.Parts {
			can = append(can, one.Can...)
			for _, f := range one.Bad {
				fmt.Println("   !!", filepath.Base(file), one.Name, f)
				bad++
			}
		}
		if bad > 0 {
			flagged++
		}
		fmt.Printf("%-55s %5.1f s  %s\n", filepath.Base(file), time.Since(start).Seconds(), strings.Join(can, ", "))
		z.Close()
	}
	fmt.Println(checked, "checked,", flagged, "with findings")
}
