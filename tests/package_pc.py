"""Export Fort for Windows or Linux and build the ZIP Buildcade installs. For the Mac, see package_mac.py.

    python tests/package_pc.py windows|linux [--godot PATH] [--out ZIP]

The program and buildcade.json sit side by side at the root of the ZIP. An unpacked copy, for the
packaged tests, is left in build/Buildcade<version>-<system>.
"""
import argparse, json, pathlib, re, stat, subprocess, sys, zipfile

SYSTEMS = {"windows": ("Windows Desktop", "Fort.exe", "Windows-x64", b"MZ"), "linux": ("Linux", "Fort.x86_64", "Linux-x64", b"\x7fELF")}
EXTRAS = ["buildcade.json", "START-HERE.txt", "GODOT-LICENSE.txt", "GODOT-COPYRIGHT.txt"]
root = pathlib.Path(__file__).resolve().parent.parent
version = re.search(r'const VERSION := "(\d+)"', (root / "scripts/game_data.gd").read_text(encoding="utf-8")).group(1)

args = argparse.ArgumentParser()
args.add_argument("system", choices=SYSTEMS)
args.add_argument("--godot", default=str(root / ".tools/godot45/Godot_v4.5.2-stable_win64_console.exe"))
args.add_argument("--out")
args = args.parse_args()
preset, entry, label, magic = SYSTEMS[args.system]
out = pathlib.Path(args.out or root / f"build/Fort-{version}-Buildcade-{label}.zip").resolve()
folder = root / f"build/Buildcade{version}-{args.system}"
folder.mkdir(parents=True, exist_ok=True)
program = folder / entry
program.unlink(missing_ok=True)
out.unlink(missing_ok=True)

assert f"Fort {version}" in (root / "platform/START-HERE.txt").read_text(encoding="utf-8"), "START-HERE.txt describes another version"
assert f'config/version="{version}"' in (root / "project.godot").read_text(encoding="utf-8"), "project.godot still has another version"
log = subprocess.run([args.godot, "--headless", "--path", str(root), "--export-release", preset, str(program)], capture_output=True, text=True, encoding="utf-8", errors="replace")
if log.returncode or not program.exists():
    sys.exit(log.stdout[-4000:] + log.stderr[-4000:] + "\nExport failed.")
for extra in EXTRAS:
    (folder / extra).write_bytes((root / "platform" / extra).read_bytes())

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as package:
    for name in [entry, *EXTRAS]:
        info = zipfile.ZipInfo.from_file(folder / name, name)
        info.compress_type = zipfile.ZIP_DEFLATED
        info.create_system = 3  # Unix, so that unpacking on Linux keeps the program executable
        info.external_attr = (stat.S_IFREG | (0o755 if name == entry else 0o644)) << 16
        with (folder / name).open("rb") as source, package.open(info, "w") as target:
            while block := source.read(1 << 20):
                target.write(block)

with zipfile.ZipFile(out) as package:
    assert package.testzip() is None, "damaged ZIP"
    assert sorted(package.namelist()) == sorted([entry, *EXTRAS])
    with package.open(entry) as program_file:
        assert program_file.read(len(magic)) == magic, "not a program for this system"
    assert json.loads(package.read("buildcade.json"))["port"] == 24567
    print("\n".join(f"{i.file_size:>12,}  {i.filename}" for i in package.infolist()))
print(f"\nFort {version} for {preset}: {out} ({out.stat().st_size:,} bytes), entry {entry}")
