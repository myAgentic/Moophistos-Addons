package main

import (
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
