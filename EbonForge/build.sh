#!/bin/sh
# Builds EbonForge for Windows and Linux and packs it, on Linux with Go 1.27 or newer and go-winres (go install github.com/tc-hib/go-winres@latest).
# dist/EbonForge-<version>-Windows.zip      EbonForge.exe
# dist/EbonForge-<version>-Linux.tar.gz     the program for Linux
# dist/EbonForge-<version>-Linux.flatpak    the same as a Flatpak, when flatpak-builder is there and org.gnome.Platform is installed
set -e
cd "$(dirname "$0")"
version=$(sed -n 's/^const appVersion = "\(.*\)"$/\1/p' main.go)
go vet ./...
go test ./...
go-winres make --arch amd64 --in winres/winres.json --product-version "$version.0.0" --file-version "$version.0.0"
mkdir -p dist
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -H=windowsgui" -o dist/EbonForge.exe .
head -1 README.txt | grep -qx "EbonForge $version" || { echo "README.txt is about another version"; exit 1; }
grep -q "\"version\": \"$version\"" addons.json || { echo "addons.json names another version of EbonForge"; exit 1; }
licenses() {
	mkdir -p "$1/licenses"
	cp ../LICENSE "$1/LICENSE.txt"
	cp ui/fonts/germania-one-license.txt ui/fonts/alegreya-sans-license.txt "$1/licenses/"
	cp "$(go env GOROOT)/LICENSE" "$1/licenses/go-license.txt"
}
pack="EbonForge-$version"
rm -rf "dist/$pack" "dist/$pack"-*
licenses "dist/$pack"
cp dist/EbonForge.exe "dist/$pack/"
sed 's/$/\r/' README.txt > "dist/$pack/README.txt"
(cd dist && zip -q -9 -r -X "$pack-Windows.zip" "$pack")
rm -rf "dist/$pack"

GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o dist/EbonForge .
licenses "dist/$pack"
cp dist/EbonForge README.txt "dist/$pack/"
tar -C dist --owner=0 --group=0 --numeric-owner --sort=name -czf "dist/$pack-Linux.tar.gz" "$pack"
rm -rf "dist/$pack"

if command -v flatpak-builder > /dev/null; then
	grep -q "version=\"$version\"" linux/io.github.myagentic.EbonForge.metainfo.xml || { echo "the Flatpak's description is about another version"; exit 1; }
	cp "$(go env GOROOT)/LICENSE" dist/go-license.txt
	work=$(mktemp -d)
	flatpak-builder --user --disable-rofiles-fuse --state-dir="$work/state" --repo="$work/repo" --force-clean "$work/build" linux/io.github.myagentic.EbonForge.yml
	flatpak build-bundle --runtime-repo=https://flathub.org/repo/flathub.flatpakrepo "$work/repo" "dist/$pack-Linux.flatpak" io.github.myagentic.EbonForge
	rm -rf "$work"
fi
ls -l dist
