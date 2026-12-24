"""Export Fort for macOS and build the ZIP Buildcade installs. Works on Windows, macOS and Linux.

    python tests/package_mac.py [--godot PATH] [--out build/Fort-NN-Buildcade-macOS-universal.zip]

Fort.app is signed ad hoc by Godot, so the manifest goes beside it. Writing into the app afterwards
would break that signature and Apple silicon would refuse to start it.
"""
import argparse, json, pathlib, plistlib, re, stat, subprocess, sys, zipfile

ENTRY = "Fort.app/Contents/MacOS/Fort"
EXTRAS = ["buildcade.json", "START-HERE.txt", "GODOT-LICENSE.txt", "GODOT-COPYRIGHT.txt"]
root = pathlib.Path(__file__).resolve().parent.parent
version = re.search(r'const VERSION := "(\d+)"', (root / "scripts/game_data.gd").read_text(encoding="utf-8")).group(1)

args = argparse.ArgumentParser()
args.add_argument("--godot", default=str(root / ".tools/godot45/Godot_v4.5.2-stable_win64_console.exe"))
args.add_argument("--out", default=str(root / f"build/Fort-{version}-Buildcade-macOS-universal.zip"))
args = args.parse_args()
out = pathlib.Path(args.out).resolve()
out.unlink(missing_ok=True)

log = subprocess.run([args.godot, "--headless", "--path", str(root), "--export-release", "macOS", str(out)], capture_output=True, text=True, encoding="utf-8", errors="replace")
if log.returncode or not out.exists():
    sys.exit(log.stdout[-4000:] + log.stderr[-4000:] + "\nExport failed.")

with zipfile.ZipFile(out, "a", zipfile.ZIP_DEFLATED) as package:
    for extra in EXTRAS:
        package.write(root / "platform" / extra, extra)

with zipfile.ZipFile(out) as package:
    assert package.testzip() is None, "damaged ZIP"
    names = package.namelist()
    assert len(names) == len(set(names)), "duplicate paths"
    for info in package.infolist():
        mode = info.external_attr >> 16
        assert not stat.S_ISLNK(mode), f"Buildcade refuses links: {info.filename}"
        assert "\\" not in info.filename and not info.filename.startswith(("/", "..")), info.filename
    assert package.getinfo(ENTRY).external_attr >> 16 & 0o111, "the program is not executable"
    assert "Fort.app/Contents/_CodeSignature/CodeResources" in names, "Fort.app is not signed"
    assert json.loads(package.read("buildcade.json"))["port"] == 24567
    info = plistlib.loads(package.read("Fort.app/Contents/Info.plist"))
    assert info["CFBundleShortVersionString"] == f"0.{version}.0", "export_presets.cfg still has another version"
    assert f"Fort {version}" in package.read("START-HERE.txt").decode("utf-8"), "START-HERE.txt describes another version"
    print("\n".join(f"{i.file_size:>12,}  {i.filename}" for i in package.infolist() if not i.is_dir()))
print(f"\nFort {version} for macOS: {out} ({out.stat().st_size:,} bytes), entry {ENTRY}")
