#!/bin/sh
# Builds EbonForge.exe and packs its zip on any system with Go 1.27 or newer and go-winres (go install github.com/tc-hib/go-winres@latest).
set -e
cd "$(dirname "$0")"
version=$(sed -n 's/^const appVersion = "\(.*\)"$/\1/p' main.go)
go vet ./...
go test ./...
go-winres make --arch amd64 --in winres/winres.json --product-version "$version.0" --file-version "$version.0"
mkdir -p dist
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -H=windowsgui" -o dist/EbonForge.exe .
head -1 README.txt | grep -qx "EbonForge $version" || { echo "README.txt is about another version"; exit 1; }
grep -q "\"version\": \"$version\"" addons.json || { echo "addons.json names another version of EbonForge"; exit 1; }
pack="dist/EbonForge-$version"
rm -rf "$pack" "$pack.zip"
mkdir -p "$pack/licenses"
cp dist/EbonForge.exe "$pack/"
sed 's/$/\r/' README.txt > "$pack/README.txt"
cp ../LICENSE "$pack/LICENSE.txt"
cp ui/fonts/germania-one-license.txt ui/fonts/alegreya-sans-license.txt "$pack/licenses/"
cp "$(go env GOROOT)/LICENSE" "$pack/licenses/go-license.txt"
(cd dist && zip -q -9 -r -X "EbonForge-$version.zip" "EbonForge-$version")
rm -rf "$pack"
ls -l dist
