package main

import (
	"bytes"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"syscall"
	"unsafe"
)

// The parts that are different on Windows: opening the window, starting programs, seeing whether the game runs.

var (
	kernel32      = syscall.NewLazyDLL("kernel32.dll")
	shell32       = syscall.NewLazyDLL("shell32.dll")
	user32        = syscall.NewLazyDLL("user32.dll")
	logicalDrives = kernel32.NewProc("GetLogicalDrives")
	driveType     = kernel32.NewProc("GetDriveTypeW")
	shellExecute  = shell32.NewProc("ShellExecuteW")
	messageBox    = user32.NewProc("MessageBoxW")
)

func wide(text string) *uint16 {
	p, err := syscall.UTF16PtrFromString(text)
	if err != nil {
		p, _ = syscall.UTF16PtrFromString("")
	}
	return p
}

func shell(what, dir string) error {
	open, file, in := wide("open"), wide(what), wide(dir)
	result, _, err := shellExecute.Call(0, uintptr(unsafe.Pointer(open)), uintptr(unsafe.Pointer(file)), 0, uintptr(unsafe.Pointer(in)), 1)
	if result > 32 {
		return nil
	}
	if errors.Is(err, syscall.Errno(1223)) {
		return errors.New("the request for permission was declined")
	}
	return errors.New("Windows couldn't open " + filepath.Base(what))
}

const boxed = false

func antivirusThere() bool { return true }

func ownBase() (string, error)                                     { return os.UserCacheDir() }
func waysToStart(programs []string, game, command string) []string { return programs }
func wayName(way string) string                                    { return programName(way) }
func hiddenFolder(name string) bool                                { return strings.HasPrefix(name, ".") }
func inMenu() string                                               { return "" }
func toMenu(bool) error                                            { return nil }
func leaveSystem() bool                                            { return false }

func openPath(what string) error     { return shell(what, "") }
func startProgram(file string) error { return shell(file, filepath.Dir(file)) }

func complain(text string) { note(text, 0x30) }
func tell(text string)     { note(text, 0x40) }

func note(text string, icon uintptr) {
	body, title := wide(text), wide("EbonForge")
	messageBox.Call(0, uintptr(unsafe.Pointer(body)), uintptr(unsafe.Pointer(title)), icon)
}

// startHelper starts a program that goes on when this one ends.
func startHelper(program string, args ...string) error {
	c := exec.Command(program, args...)
	c.Dir = filepath.Dir(program) // not in the folder that is about to be deleted
	if err := c.Start(); err != nil {
		return err
	}
	return c.Process.Release()
}

func openWindow(address, dir string, closed func()) error {
	var places []string
	for _, program := range []string{`Microsoft\Edge\Application\msedge.exe`, `Google\Chrome\Application\chrome.exe`,
		`BraveSoftware\Brave-Browser\Application\brave.exe`, `Vivaldi\Application\vivaldi.exe`} {
		for _, base := range []string{"ProgramFiles(x86)", "ProgramFiles", "LocalAppData"} {
			if root := os.Getenv(base); root != "" {
				places = append(places, filepath.Join(root, program))
			}
		}
	}
	for _, browser := range places {
		if _, err := os.Stat(browser); err != nil {
			continue
		}
		// a window of its own, apart from the normal browser with its tabs and extensions
		c := exec.Command(browser, "--app="+address, "--user-data-dir="+filepath.Join(dir, "window"), "--window-size=1240,820",
			"--no-first-run", "--no-default-browser-check", "--disable-sync", "--disable-extensions", "--disable-background-mode")
		c.Dir = dir // or nobody could delete the folder with EbonForge in it while the window is open
		if err := c.Start(); err == nil {
			go waitFor(c, closed)
			return nil
		}
	}
	return openPath(address)
}

func drives() []string {
	var found []string
	mask, _, _ := logicalDrives.Call()
	for i := range 26 {
		if mask&(1<<i) == 0 {
			continue
		}
		root := string(rune('A'+i)) + `:\`
		name := wide(root)
		if kind, _, _ := driveType.Call(uintptr(unsafe.Pointer(name))); kind == 2 && i > 1 || kind == 3 { // removable, but no floppy, or fixed
			found = append(found, root)
		}
	}
	return found
}

// The antivirus on this computer, asked through the interface that Windows has for that (AMSI). Defender answers there,
// and so do most others.
var (
	ole32            = syscall.NewLazyDLL("ole32.dll")
	coInitialize     = ole32.NewProc("CoInitializeEx")
	coUninitialize   = ole32.NewProc("CoUninitialize")
	amsi             = syscall.NewLazyDLL(filepath.Join(systemDir(), "amsi.dll")) // never from the folder EbonForge is in
	amsiInitialize   = amsi.NewProc("AmsiInitialize")
	amsiUninitialize = amsi.NewProc("AmsiUninitialize")
	amsiScanBuffer   = amsi.NewProc("AmsiScanBuffer")
)

func systemDir() string {
	path := make([]uint16, 300)
	n, _, _ := kernel32.NewProc("GetSystemDirectoryW").Call(uintptr(unsafe.Pointer(&path[0])), uintptr(len(path)))
	if n == 0 || int(n) >= len(path) {
		return `C:\Windows\System32`
	}
	return syscall.UTF16ToString(path)
}

type amsiScanner struct {
	context uintptr
	com     bool
}

func newVirusScanner() virusScanner {
	for _, p := range []*syscall.LazyProc{amsiInitialize, amsiUninitialize, amsiScanBuffer} {
		if p.Find() != nil {
			return nil
		}
	}
	runtime.LockOSThread() // until close
	s := &amsiScanner{}
	result, _, _ := coInitialize.Call(0, 0)
	s.com = int32(result) >= 0
	name := wide("EbonForge")
	result, _, _ = amsiInitialize.Call(uintptr(unsafe.Pointer(name)), uintptr(unsafe.Pointer(&s.context)))
	if int32(result) < 0 || s.context == 0 {
		s.close()
		return nil
	}
	return s
}

func (s *amsiScanner) infected(name string, data []byte) (bool, error) {
	var answer uint32
	label := wide(name)
	result, _, _ := amsiScanBuffer.Call(s.context, uintptr(unsafe.Pointer(&data[0])), uintptr(len(data)), uintptr(unsafe.Pointer(label)), 0, uintptr(unsafe.Pointer(&answer)))
	if int32(result) < 0 {
		return false, fmt.Errorf("the antivirus gave no answer (%x)", uint32(result))
	}
	return answer >= 0x8000 || answer >= 0x4000 && answer <= 0x4fff, nil // malware, or forbidden by whoever runs this computer
}

func (s *amsiScanner) close() {
	if s.context != 0 {
		amsiUninitialize.Call(s.context)
	}
	if s.com {
		coUninitialize.Call()
	}
	runtime.UnlockOSThread()
}

const uninstall = `Microsoft\Windows\CurrentVersion\Uninstall`

// launcherPlaces are the folders where Ebonhold's own launcher may be: what the list of installed programs says, and
// where its setup puts it.
func launcherPlaces() []string {
	places := installedIn(syscall.HKEY_CURRENT_USER, `Software\`+uninstall)
	places = append(places, installedIn(syscall.HKEY_LOCAL_MACHINE, `Software\`+uninstall)...)
	places = append(places, installedIn(syscall.HKEY_LOCAL_MACHINE, `Software\WOW6432Node\`+uninstall)...)
	for _, base := range []string{os.Getenv("LocalAppData"), filepath.Join(os.Getenv("LocalAppData"), "Programs"), os.Getenv("ProgramFiles"),
		os.Getenv("ProgramFiles(x86)"), os.Getenv("SystemDrive") + `\`} {
		if filepath.IsAbs(base) {
			places = append(places, filepath.Join(base, "Ebonhold"), filepath.Join(base, "Project Ebonhold"))
		}
	}
	return places
}

// installedIn reads where programs with Ebonhold in their name are installed.
func installedIn(root syscall.Handle, path string) []string {
	var list syscall.Handle
	if syscall.RegOpenKeyEx(root, wide(path), 0, syscall.KEY_READ, &list) != nil {
		return nil
	}
	defer syscall.RegCloseKey(list)
	var found []string
	for i := uint32(0); i < 5000; i++ {
		name := make([]uint16, 256)
		size := uint32(len(name))
		if syscall.RegEnumKeyEx(list, i, &name[0], &size, nil, nil, nil, nil) != nil {
			break
		}
		var one syscall.Handle
		if syscall.RegOpenKeyEx(list, &name[0], 0, syscall.KEY_READ, &one) != nil {
			continue
		}
		if strings.Contains(strings.ToLower(registryText(one, "DisplayName")), "ebonhold") {
			if dir := strings.Trim(registryText(one, "InstallLocation"), `" `); filepath.IsAbs(dir) {
				found = append(found, filepath.Clean(dir))
			}
		}
		syscall.RegCloseKey(one)
	}
	return found
}

func registryText(key syscall.Handle, name string) string {
	var kind, size uint32
	if syscall.RegQueryValueEx(key, wide(name), nil, &kind, nil, &size) != nil || kind != syscall.REG_SZ || size < 2 || size > 4096 {
		return ""
	}
	text := make([]uint16, size/2+1)
	if syscall.RegQueryValueEx(key, wide(name), nil, &kind, (*byte)(unsafe.Pointer(&text[0])), &size) != nil {
		return ""
	}
	return syscall.UTF16ToString(text)
}

func usualPlaces() []string {
	var places []string
	if own, err := os.Executable(); err == nil {
		places = append(places, filepath.Dir(own), filepath.Dir(filepath.Dir(own)))
	}
	for _, dir := range launcherPlaces() { // the game may be next to Ebonhold's launcher or inside its folder
		places = append(places, dir, filepath.Dir(dir))
	}
	for _, root := range drives() {
		places = append(places, root, root+"Games", root+"Program Files", root+"Program Files (x86)")
	}
	if home, err := os.UserHomeDir(); err == nil {
		for _, name := range []string{"Desktop", "Downloads", "Documents", "Games"} {
			places = append(places, filepath.Join(home, name))
		}
	}
	return places
}

func startPlaces() []string {
	places := drives()
	if home, err := os.UserHomeDir(); err == nil {
		for _, name := range []string{"Desktop", "Downloads", "Documents"} {
			if info, err := os.Stat(filepath.Join(home, name)); err == nil && info.IsDir() {
				places = append(places, filepath.Join(home, name))
			}
		}
	}
	return places
}

func gameRunning(programs []string) bool {
	names := map[string]bool{"wow.exe": true}
	for _, file := range programs { // launchers may stay open, only the game itself counts
		if name := strings.ToLower(filepath.Base(file)); !strings.Contains(name, "launcher") && !official.MatchString(name) {
			names[name] = true
		}
	}
	list, err := syscall.CreateToolhelp32Snapshot(syscall.TH32CS_SNAPPROCESS, 0)
	if err != nil {
		return false
	}
	defer syscall.CloseHandle(list)
	var p syscall.ProcessEntry32
	p.Size = uint32(unsafe.Sizeof(p))
	for err = syscall.Process32First(list, &p); err == nil; err = syscall.Process32Next(list, &p) {
		if names[strings.ToLower(syscall.UTF16ToString(p.ExeFile[:]))] {
			return true
		}
	}
	return false
}

// Everything below is for older copies of EbonForge, see older.go.

type guid struct {
	a    uint32
	b, c uint16
	d    [8]byte
}

var (
	knownFolderPath = shell32.NewProc("SHGetKnownFolderPath")
	taskMemFree     = ole32.NewProc("CoTaskMemFree")
	coCreate        = ole32.NewProc("CoCreateInstance")
	imageName       = kernel32.NewProc("QueryFullProcessImageNameW")

	folderDesktop   = guid{0xB4BFCC3A, 0xDB2C, 0x424C, [8]byte{0xB0, 0x29, 0x7F, 0xE9, 0x9A, 0x87, 0xC6, 0x41}}
	folderDocuments = guid{0xFDD39AD0, 0x238F, 0x46AF, [8]byte{0xAD, 0xB4, 0x6C, 0x85, 0x48, 0x03, 0x69, 0xC7}}
	folderDownloads = guid{0x374DE290, 0x123F, 0x4565, [8]byte{0x91, 0x64, 0x39, 0xC4, 0x92, 0x5E, 0x46, 0x7B}}
	folderPrograms  = guid{0xA77F5D77, 0x2E2B, 0x44C3, [8]byte{0xA6, 0xA2, 0xAB, 0xA6, 0x01, 0x05, 0x4A, 0x51}}

	classShellLink  = guid{0x00021401, 0, 0, [8]byte{0xC0, 0, 0, 0, 0, 0, 0, 0x46}}
	faceShellLink   = guid{0x000214F9, 0, 0, [8]byte{0xC0, 0, 0, 0, 0, 0, 0, 0x46}}
	facePersistFile = guid{0x0000010B, 0, 0, [8]byte{0xC0, 0, 0, 0, 0, 0, 0, 0x46}}
)

// knownFolder asks where one of the user's folders is. The desktop can be in OneDrive, and downloads on another drive.
func knownFolder(id guid) string {
	var path *uint16
	result, _, _ := knownFolderPath.Call(uintptr(unsafe.Pointer(&id)), 0, 0, uintptr(unsafe.Pointer(&path)))
	if path == nil {
		return ""
	}
	defer taskMemFree.Call(uintptr(unsafe.Pointer(path)))
	if int32(result) < 0 {
		return ""
	}
	return syscall.UTF16ToString(unsafe.Slice(path, wideLength(path)))
}

func wideLength(text *uint16) int {
	n := 0
	for n < 32_000 && *(*uint16)(unsafe.Add(unsafe.Pointer(text), n*2)) != 0 {
		n++
	}
	return n
}

func forgePlaces() []forgePlace {
	places := []forgePlace{}
	for _, id := range []guid{folderDesktop, folderDownloads, folderDocuments} {
		if dir := knownFolder(id); dir != "" {
			places = append(places, forgePlace{dir, true})
		}
	}
	if home, err := os.UserHomeDir(); err == nil {
		for _, name := range []string{"Desktop", "Downloads", "Documents", "Games"} {
			places = append(places, forgePlace{filepath.Join(home, name), true})
		}
		places = append(places, forgePlace{home, false})
	}
	if local := os.Getenv("LocalAppData"); local != "" {
		places = append(places, forgePlace{filepath.Join(local, "Programs"), false})
	}
	for _, name := range []string{"ProgramFiles", "ProgramFiles(x86)"} {
		if dir := os.Getenv(name); dir != "" {
			places = append(places, forgePlace{dir, false})
		}
	}
	for _, root := range drives() {
		places = append(places, forgePlace{root + "Games", true}, forgePlace{root, true})
	}
	return places
}

// openForges is every EbonForge that is running right now, with the file that it was started from.
func openForges() []openForge {
	list, err := syscall.CreateToolhelp32Snapshot(syscall.TH32CS_SNAPPROCESS, 0)
	if err != nil {
		return nil
	}
	defer syscall.CloseHandle(list)
	var found []openForge
	var p syscall.ProcessEntry32
	p.Size = uint32(unsafe.Sizeof(p))
	for err = syscall.Process32First(list, &p); err == nil; err = syscall.Process32Next(list, &p) {
		if !strings.Contains(strings.ToLower(syscall.UTF16ToString(p.ExeFile[:])), "ebonforge") {
			continue
		}
		one, err := syscall.OpenProcess(0x1000, false, p.ProcessID) // it may only ask for the name
		if err != nil {
			continue
		}
		path := make([]uint16, 1024)
		size := uint32(len(path))
		if ok, _, _ := imageName.Call(uintptr(one), 0, uintptr(unsafe.Pointer(&path[0])), uintptr(unsafe.Pointer(&size))); ok != 0 && int(size) < len(path) {
			found = append(found, openForge{int(p.ProcessID), syscall.UTF16ToString(path[:size])})
		}
		syscall.CloseHandle(one)
	}
	return found
}

// forgeShortcuts finds the shortcuts to EbonForge on the desktop, in the start menu and in the taskbar.
func forgeShortcuts() []forgeLink {
	var files []string
	take := func(dir string, deep int) {}
	take = func(dir string, deep int) {
		entries, _ := os.ReadDir(dir)
		for _, e := range entries {
			if e.IsDir() && deep > 0 {
				take(filepath.Join(dir, e.Name()), deep-1)
			} else if strings.EqualFold(filepath.Ext(e.Name()), ".lnk") && len(files) < 2000 {
				files = append(files, filepath.Join(dir, e.Name()))
			}
		}
	}
	take(knownFolder(folderDesktop), 0)
	take(knownFolder(folderPrograms), 2)
	if roaming := os.Getenv("AppData"); roaming != "" {
		take(filepath.Join(roaming, `Microsoft\Internet Explorer\Quick Launch`), 3)
	}
	var found []forgeLink
	for _, file := range files {
		if !namesForge(file) {
			continue
		}
		if to, err := shortcut(file, ""); err == nil && strings.Contains(strings.ToLower(filepath.Base(to)), "ebonforge") {
			found = append(found, forgeLink{file, to})
		}
	}
	return found
}

// namesForge looks for the name in the file itself first, so that Windows only has to open the few that are about EbonForge.
func namesForge(file string) bool {
	info, err := os.Stat(file)
	if err != nil || info.Size() > 256<<10 {
		return false
	}
	data, err := os.ReadFile(file)
	if err != nil {
		return false
	}
	low := bytes.ToLower(data)
	return bytes.Contains(low, []byte("ebonforge")) || bytes.Contains(low, []byte("e\x00b\x00o\x00n\x00f\x00o\x00r\x00g\x00e"))
}

func leadHere(link forgeLink, own string) error {
	_, err := shortcut(link.file, own)
	return err
}

// comObject is a thing that Windows hands out. It begins with the address of the table of its functions.
type comObject struct{ functions *[32]uintptr }

// call calls one of them by its place in the table. What the addresses in with point at has to stay where it is until Windows
// is done with it, and that's what the line right below says to the compiler.
//
//go:uintptrescapes
func (o *comObject) call(which int, with ...uintptr) error {
	result, _, _ := syscall.SyscallN(o.functions[which], append([]uintptr{uintptr(unsafe.Pointer(o))}, with...)...)
	if int32(result) < 0 {
		return fmt.Errorf("Windows couldn't do that with the shortcut (%x)", uint32(result))
	}
	return nil
}

// shortcut says where a shortcut leads. When to isn't empty, it leads there from now on, with the picture of that program if it
// had the one of the old one.
func shortcut(file, to string) (string, error) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	if result, _, _ := coInitialize.Call(0, 2); int32(result) >= 0 {
		defer coUninitialize.Call()
	}
	var link, stored *comObject
	if result, _, _ := coCreate.Call(uintptr(unsafe.Pointer(&classShellLink)), 0, 1, uintptr(unsafe.Pointer(&faceShellLink)), uintptr(unsafe.Pointer(&link))); int32(result) < 0 || link == nil {
		return "", errors.New("Windows has no shortcuts here")
	}
	defer link.call(2)
	if err := link.call(0, uintptr(unsafe.Pointer(&facePersistFile)), uintptr(unsafe.Pointer(&stored))); err != nil || stored == nil {
		return "", errors.New("Windows can't read shortcuts here")
	}
	defer stored.call(2)
	name := wide(file)
	if err := stored.call(5, uintptr(unsafe.Pointer(name)), 2); err != nil { // Load, for reading and writing
		if err := stored.call(5, uintptr(unsafe.Pointer(name)), 0); err != nil || to != "" {
			return "", errors.New("this shortcut can't be changed")
		}
	}
	text := make([]uint16, 1024)
	if err := link.call(3, uintptr(unsafe.Pointer(&text[0])), uintptr(len(text)), 0, 0); err != nil { // GetPath
		return "", err
	}
	was := syscall.UTF16ToString(text)
	if to == "" {
		return was, nil
	}
	path, dir := wide(to), wide(filepath.Dir(to))
	if err := link.call(20, uintptr(unsafe.Pointer(path))); err != nil { // SetPath
		return was, err
	}
	link.call(9, uintptr(unsafe.Pointer(dir))) // SetWorkingDirectory
	picture, number := make([]uint16, 1024), int32(0)
	if link.call(16, uintptr(unsafe.Pointer(&picture[0])), uintptr(len(picture)), uintptr(unsafe.Pointer(&number))) == nil && strings.EqualFold(syscall.UTF16ToString(picture), was) {
		link.call(17, uintptr(unsafe.Pointer(path)), uintptr(number)) // SetIconLocation
	}
	return was, stored.call(6, uintptr(unsafe.Pointer(name)), 1) // Save
}
