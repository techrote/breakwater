# Private Windows release candidate

This is a reproducible Windows x64 bundle for owner evaluation, not a public release. The source and tree are recorded in `BUILD.json`; binaries must be the pinned Windows Godot 4.7 stable pair and Rapier 0.35.2 runtime. Read `START HERE.txt` inside the ZIP for launch, Palm Cut controls, exit and separate-profile migration. First launch builds an import cache in the extracted folder.

## Build

Use Python 3.11 or newer with the same zlib runtime listed in the released `BUILD.json`. Provide an authenticated engine folder containing the pinned official Godot archive, Godot MIT license, Godot third-party copyright list, and engine provenance receipt. Their SHA-256 pins are in the script; do not substitute a system executable. The source commit is read by `git archive`, so the candidate cannot accidentally include working-tree edits, personal saves, or an import cache.

```powershell
python .\tools\package_private_windows.py --repo . `
  --commit e78d64e2ae13239771353dfc129c9311837aab10 --version 0.1.0-rc1 `
  --engine C:\path\to\verified-engine --output C:\path\to\Breakwater-0.1.0-rc1-Windows-x64.zip
```

Build twice to different output paths and compare `Get-FileHash`. Sorted entries, normalized ZIP headers and timestamps, exact source, and pinned engine inputs make same-toolchain rebuilds byte-identical. The script refuses an existing output. Pass the ZIP's SHA-256 separately; `CONTENTS.sha256` inside the archive covers every other individual member. Extract to a fresh writable path and check the internal manifest before running the launcher. Don't overwrite a working copy.

## Credits, limits, and owner decisions

- Rapier's MIT license, dependency notices, upstream Windows build provenance, and the cooperative-BVH Apache-2.0 backport are preserved as authored. Godot's MIT license, complete copyright notice, and engine provenance are included alongside the pinned GUI/console pair.
- Original Breakwater source and art carry no public license grant. This private packaging adds none. The owner retains public distribution, licensing, signing, storefront and announcement decisions.
- The launcher defaults to its own `PreviewProfile`; it never searches installed records. Back up old data and copy an earlier portable `PreviewProfile` only on purpose with both versions closed, into a new empty profile location. This release lane did not modify or retest migration/recovery internals.
- Qualification covers a fresh DevRig extraction with path spaces, bundled-engine selection despite a fake caller override, exact file hashes, the native Palm Cut dock/drive/retry/exit loop and physically untouched caller data. It is not an independent clean-machine OS install, visual/GPU performance, gamepad, full playthrough, or public readiness qualification.
