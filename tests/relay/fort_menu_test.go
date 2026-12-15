package main

// Linked into the launcher's existing integration test suite by a Go overlay.
// Start two normal Play sessions with no preset room, backed by the real local relay.
import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestFortMenu(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 120*time.Second)
	defer cancel()
	fixture := exec.CommandContext(ctx, "node", "tests/relay-fixture.js")
	fixture.Dir = ".."
	fixture.Env = append(os.Environ(), "GAMEDROP_FIXTURE_DIR="+t.TempDir())
	input, err := fixture.StdinPipe()
	checkErr(t, err)
	output, err := fixture.StdoutPipe()
	checkErr(t, err)
	fixture.Stderr = os.Stderr
	checkErr(t, fixture.Start())
	defer func() { input.Close(); fixture.Wait() }()
	var pair struct{ Origin, Host, Guest string }
	checkErr(t, json.NewDecoder(output).Decode(&pair))
	game := Installation{Game: Game{ID: 1, Title: "Fort"}, Build: Build{ID: 1, Platform: platform(), Version: "1.1", Entry: "Fort.exe"}}
	exe := os.Getenv("BUILDCADE_FORT_TEST_EXE")
	script := os.Getenv("FORT_MENU_DRIVER")
	manifest, err := os.ReadFile(filepath.Join(filepath.Dir(exe), "buildcade.json"))
	checkErr(t, err)
	shared := t.TempDir()
	type process struct {
		cmd       *exec.Cmd
		log, name string
	}
	var procs []process
	for _, entry := range []struct{ name, key string }{{"host", pair.Host}, {"guest", pair.Guest}, {"offline", ""}} {
		l := newLibrary(t.TempDir(), pair.Origin)
		if entry.key != "" {
			checkErr(t, l.pair(entry.key, false))
		}
		files := filepath.Join(l.dir(1), "files")
		checkErr(t, os.MkdirAll(files, 0700))
		checkErr(t, os.WriteFile(filepath.Join(files, "buildcade.json"), manifest, 0600))
		meta, _ := json.Marshal(game)
		checkErr(t, os.WriteFile(filepath.Join(l.dir(1), "installed.json"), meta, 0600))
		var server *httptest.Server
		server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			l.handler(server.Listener.Addr().String(), "unrelated").ServeHTTP(w, r)
		}))
		defer server.Close()
		l.local = server.URL
		s, _, env, e := l.start(game, "", nil)
		checkErr(t, e)
		if entry.key != "" {
			if _, err := l.call(game, "me", nil); err != nil {
				t.Fatal(err)
			}
		}
		l.games[1] = s
		l.running[1] = true
		defer func() {
			if s.bridge != nil {
				s.bridge.close()
			}
		}()
		log := filepath.Join(l.root, "fort.log")
		cmd := exec.CommandContext(ctx, exe, "--headless", "--max-fps", "60", "--log-file", log, "--script", script)
		cmd.Env = append(env, "BUILDCADE_TEST_SAVES="+t.TempDir(), "FORT_ROOM_TEST_DIR="+shared, "FORT_ROOM_TEST_PLAYER="+entry.name)
		checkErr(t, cmd.Start())
		procs = append(procs, process{cmd, log, entry.name})
	}
	for _, p := range procs {
		err := p.cmd.Wait()
		b, _ := os.ReadFile(p.log)
		log := string(b)
		t.Log(log)
		if err != nil || !strings.Contains(log, "FORT MENU PASS "+p.name) || strings.Contains(log, "SCRIPT ERROR") {
			t.Errorf("%s failed: %v", p.name, err)
		}
	}
}
