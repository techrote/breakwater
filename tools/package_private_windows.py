"""Build a private portable candidate from an exact Git commit and pinned Godot bundle."""
from __future__ import annotations
import argparse
import hashlib
import io
import json
import pathlib
import re
import subprocess
import zipfile
import zlib

ENGINE = {
    "Godot_v4.7-stable_win64.exe.zip": "02a5312236f4e0209c78bcb2f52135b1963e6b8888c873c9cee81459e60bcd71",
    "Godot-LICENSE.txt": "b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80",
    "Godot-COPYRIGHT.txt": "cb1980c88089573bcacd7221d777c689bb8bbd778799f24c27fca0fe5f774d6d",
    "upstream-engine.json": "9dcf56642080eb87099ef11cc6b909ef7f302ab5d9ab4626b270ff912caa7d5a",
}
BIN = {
    "Godot_v4.7-stable_win64.exe": "b2ca888d5115a6cedee564764a2ee494a625f2ec2edbabd010fe33c9a88a6bf8",
    "Godot_v4.7-stable_win64_console.exe": "d8055fb8c7e7f5010d7439ec69be051554055dae55a265f8647bd7301c34161c",
}
DENY = {".git", ".godot", ".env", "appdata", "previewprofile", "inlet-times.cfg", "breakwater-options.cfg"}
WRAPPER = r"""@echo off
setlocal
if not exist "%~dp0Godot_v4.7-stable_win64.exe" exit /b 1
if not exist "%~dp0Godot_v4.7-stable_win64_console.exe" exit /b 1
set "APPDATA=%~dp0PreviewProfile\Roaming"
set "LOCALAPPDATA=%~dp0PreviewProfile\Local"
set "BREAKWATER_GODOT=%~dp0Godot_v4.7-stable_win64_console.exe"
call "%~dp0Play Breakwater.cmd" %*
exit /b %ERRORLEVEL%
"""

def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def file_sha(path: pathlib.Path) -> str:
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def json_bytes(value: object) -> bytes:
    return (json.dumps(value, sort_keys=True, indent=2) + "\n").encode("utf-8")

def git(repo: pathlib.Path, *argv: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(repo), *argv])

def safe(name: str) -> bool:
    parts = name.split("/")
    return all(p and p not in {".", ".."} and p.casefold() not in DENY and p[-1] not in ". "
               and not re.search(r'[\\:*?"<>|\x00-\x1F]', p)
               and not re.fullmatch(r"(?i)con|prn|aux|nul|com[1-9]|lpt[1-9]", p.split(".")[0]) for p in parts)

def build(repo: pathlib.Path, pin: str, version: str, engine: pathlib.Path, output: pathlib.Path, *, production_defaults: bool = False) -> dict:
    if not re.fullmatch(r"[0-9a-f]{40}", pin) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+-rc[0-9]+", version):
        raise ValueError("Use a full commit and a version such as 0.1.0-rc1")
    if git(repo, "rev-parse", f"{pin}^{{commit}}").decode().strip() != pin:
        raise ValueError("Not the exact requested source commit")
    tree = git(repo, "rev-parse", f"{pin}^{{tree}}").decode().strip()
    source_zip = git(repo, "archive", "--format=zip", pin)
    payload: dict[str, bytes] = {}
    with zipfile.ZipFile(io.BytesIO(source_zip)) as source:
        for info in source.infolist():
            if info.is_dir():
                continue
            name = info.filename
            if not safe(name) or name.casefold() in {p.casefold() for p in payload} or (info.external_attr >> 16) & 0o170000 == 0o120000:
                raise ValueError(f"Unsafe or duplicate source entry: {name}")
            payload[name] = source.read(info)
    required = {"project.godot", "breakwater.tscn", "Play Breakwater.cmd", "NOTICES.md", "addons/godot-rapier2d/LICENSE",
                "addons/godot-rapier2d/THIRDPARTY.txt", "addons/godot-rapier2d/runtime-provenance.windows.json"}
    if not required <= set(payload):
        raise ValueError(f"Incomplete project or notices: {required - set(payload)}")
    for name, expected in ENGINE.items():
        if file_sha(engine / name) != expected:
            raise ValueError(f"Pinned engine bundle file does not match: {name}")
        if not name.endswith(".zip"):
            payload[name] = (engine / name).read_bytes()
    with zipfile.ZipFile(engine / "Godot_v4.7-stable_win64.exe.zip") as z:
        if sorted(z.namelist()) != sorted(BIN):
            raise ValueError("Unexpected Godot archive members")
        for name, expected in BIN.items():
            payload[name] = z.read(name)
            if sha(payload[name]) != expected:
                raise ValueError(f"Pinned engine binary does not match: {name}")
    if production_defaults:
        payload["breakwater-release-defaults.flag"] = b"Production defaults; players can opt in.\n"
    payload["Start Breakwater.cmd"] = WRAPPER.replace("\n", "\r\n").encode("ascii")
    payload["START HERE.txt"] = (
        f"Breakwater private Windows x64 candidate {version} ({pin[:12]})\n\n"
        "Extract the entire ZIP to a new writable folder. Double-click Start Breakwater.cmd. No separate Godot is needed.\n"
        "First run initializes a local cache; keep the console open while the dock loads. Choose Palm Cut, default Inlet Runner, Enter.\n"
        "W/S power, A/D trim, Space brace, P pause, R retry, Esc back to dock and Esc again to exit. I or F1 opens the field guide.\n"
        "Gibs toggles on the dock or pause screen; semicolon is the shortcut.\n"
        "Campaign runs carry the same riders home; a clean run can set a personal best. F5 Heroic Endangerment is a separate unranked active-hazard challenge.\n\n"
        "This folder keeps its own PreviewProfile. Existing installed game data is never copied or migrated automatically.\n"
        "To move an earlier portable preview's progress, close both games, keep the old folder as a backup, then copy its PreviewProfile "
        "into the new extracted folder before its first launch. Don't overwrite an existing new profile. If unsure, start fresh.\n"
        "Do not copy .godot or binaries between versions. Extract each version separately; deleting a preview also removes its local profile.\n\n"
        "Windows x64 only. This preview is not a storefront/public release and has no new license grant for original game code/art. "
        "Godot and Rapier notices are included; see NOTICES.md, Godot-LICENSE.txt and Godot-COPYRIGHT.txt.\n"
        "The packaged files' SHA256 hashes are in CONTENTS.sha256; the ZIP's checksum is supplied separately.\n"
    ).encode("utf-8")
    payload["BUILD.json"] = json_bytes({"version":version,"source":pin,"tree":tree,"source_archive_sha256":sha(source_zip),
                                       "zlib":zlib.ZLIB_RUNTIME_VERSION,"production_defaults":production_defaults,"engine":BIN,"platform":"Windows x86-64","disposition":"private candidate; no public grant"})
    payload["CONTENTS.sha256"] = ("".join(f"{sha(payload[n])}  {n}\n" for n in sorted(payload))).encode("utf-8")
    root = f"Breakwater-{version}-Windows-x64"
    with zipfile.ZipFile(output, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=4) as z:
        for name, data in sorted(payload.items()):
            info = zipfile.ZipInfo(root+"/"+name, date_time=(1980,1,1,0,0,0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            z.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=4)
    with zipfile.ZipFile(output) as z:
        if z.testzip() is not None:
            raise ValueError("Output archive CRC failure")
    return {"source":pin,"tree":tree,"version":version,"sha256":file_sha(output),"bytes":output.stat().st_size,
            "members":len(payload),"archive":str(output),"root":root}

def main() -> None:
    p=argparse.ArgumentParser(description=__doc__)
    for k in ("repo","engine","output"):
        p.add_argument("--"+k, type=pathlib.Path, required=True)
    for k in ("commit","version"):
        p.add_argument("--"+k, required=True)
    p.add_argument("--production-defaults", action="store_true", help="Start with gibs off in new player profiles.")
    a=p.parse_args()
    print(json.dumps(build(a.repo,a.commit,a.version,a.engine,a.output,production_defaults=a.production_defaults), indent=2, sort_keys=True))

if __name__ == "__main__":
    main()
