# Black Cape: brace through the outer rounding

On Black Cape (ordinary campaign, course 15), the same late landing was benign in the Rescue Runner but threw one rider out of the Inlet Runner if the pilot released the brace. The Inlet Runner still got home, but the partial finish did not qualify for a personal best. No campaign rules, controls, physics or content changed.

## Reproduce

Run the bundled Godot 4.7 Windows console with the repo as its working directory. Use a fresh test profile, never a live record profile:

```powershell
$env:APPDATA = (New-Item -ItemType Directory (Join-Path $env:TEMP ("black-cape-" + [guid]::NewGuid()))).FullName
& $Godot --headless --disable-vsync --fixed-fps 60 --path . --script res://tests/inlet/test_black_cape.gd -- --mute --isolated-black-cape-profile --brace-trial
```

`Breakwater.ps1 -Verify` runs the brace matrix with its own fresh profile. The script uses the normal dock (E twice, 3, choose the hull, Enter), not Practice or a preset. In each matched pair hold W and Space; at the first frame at/after x3540 either keep holding or release **only Space**, with W held to HOME. The matched pairs were repeated with zero and 30 neutral physics frames after launch. Test locations are world coordinates, not new on-screen markers. The measured prefix digest covers native hull position, velocity, angular state, wetness, impact, held crew, fired marks and contact totals on each sampled pre-decision tick through and including the decision. It is not a hash of the entire engine or a cross-build determinism claim.

| Hull | Brace retained | Brace released |
| --- | --- | --- |
| Inlet Runner | HOME tick 1533, 2 held, both starts | HOME tick 1534/1533, 1 held, not PB-eligible. First loss **HARD LANDING** at tick 1279 in both starts (x3578.60/x3578.17), 15 ticks after release. |
| Rescue Runner | HOME tick 1186, 2 held, both starts | HOME tick 1182, 2 held, both starts; no claim that releasing brace is generally safe. |

All three shark contacts had already occurred before the split in each matched replay; no new shark contact occurred afterward. There were no throws, boost, pose edits, practice launches or takeover. This is scripted native gameplay on DevRig, not manual route qualification or a performance claim.

To reproduce the exploratory coast comparison, omit `--brace-trial` with a fresh profile. Both hulls retained both riders either way. The 20-tick coast kept bracing but slowed the full-input Inlet runner by 3–4 ticks and the Rescue Runner by 30 ticks, with slightly more post-cue airborne samples in these arms. This does not justify a prescribed coast, and timing deltas are observations, not pass/fail gates.
