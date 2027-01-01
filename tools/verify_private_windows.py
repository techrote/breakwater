"""Check a Breakwater portable ZIP before extracting or running it."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import zipfile

from package_private_windows import BIN, file_sha, safe, sha


def check(archive: Path, pin: str, expected_sha: str | None = None) -> dict:
    if not re.fullmatch(r"[0-9a-f]{40}", pin):
        raise ValueError("Expected a full lowercase source commit")
    digest = file_sha(archive)
    if expected_sha is not None and digest != expected_sha.lower():
        raise ValueError("ZIP checksum does not match the supplied receipt")
    with zipfile.ZipFile(archive) as z:
        root = None
        members = {}
        folded = set()
        for info in z.infolist():
            top, _, member = info.filename.partition("/")
            if (not safe(info.filename) or info.is_dir() or not member
                    or (info.external_attr >> 16) & 0o170000 == 0o120000
                    or (root is not None and top != root) or member.casefold() in folded):
                raise ValueError(f"Unsafe or duplicate ZIP member: {info.filename}")
            root = top
            members[member] = info
            folded.add(member.casefold())
        required = {"BUILD.json", "CONTENTS.sha256", "START HERE.txt",
                    "Start Breakwater.cmd", "Play Breakwater.cmd", "project.godot",
                    "NOTICES.md", "Godot-LICENSE.txt", "Godot-COPYRIGHT.txt", *BIN}
        if not required <= members.keys():
            raise ValueError("ZIP is missing release metadata or runtime files")
        build = json.loads(z.read(members["BUILD.json"]))
        version = build.get("version")
        if not isinstance(version, str) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+-rc[0-9]+", version):
            raise ValueError("Invalid release candidate version")
        if root != f"Breakwater-{version}-Windows-x64" or build.get("source") != pin:
            raise ValueError("Unexpected archive root or source commit")
        if build.get("platform") != "Windows x86-64" or build.get("engine") != BIN:
            raise ValueError("Unexpected platform or engine pins")
        manifest = {}
        for line in z.read(members["CONTENTS.sha256"]).decode("utf-8").splitlines():
            checksum, _, member = line.partition("  ")
            if not re.fullmatch(r"[0-9a-f]{64}", checksum) or not safe(member) or member in manifest:
                raise ValueError("Malformed or duplicate manifest entry")
            manifest[member] = checksum
        if manifest.keys() != members.keys() - {"CONTENTS.sha256"}:
            raise ValueError("Manifest inventory differs from ZIP members")
        for member, checksum in manifest.items():
            if checksum != sha(z.read(members[member])) or (member in BIN and checksum != BIN[member]):
                raise ValueError(f"Payload checksum mismatch: {member}")
    return {"source": pin, "version": version, "files_verified": len(manifest),
            "sha256": digest, "receipt_matched": expected_sha is not None}


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    p.add_argument("--commit", required=True, help="Expected full source SHA from the build receipt")
    p.add_argument("--sha256", help="Archive checksum from the trusted build receipt")
    a = p.parse_args()
    try:
        print(json.dumps(check(a.archive, a.commit, a.sha256), indent=2))
    except (ValueError, OSError, zipfile.BadZipFile) as e:
        p.exit(1, f"Rejected: {e}\n")


if __name__ == "__main__":
    main()
