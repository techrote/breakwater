# Fume Bank: a bow swat can stop a payload, but does not make the landing safe

Use standard ranked Fume Bank with stock hull 0 or 2. This scripted route holds full forward trigger, then compares constant brace with no brace. No jet, salvage throw or aim assist was used.

| Hull | Brace | Gull payloads | Crew home | Record eligible |
|---|---|---:|---:|---|
| 0 | Held | 4 | 2/2 | Yes |
| 0 | Unbraced | 3 | 2/2 | Yes |
| 2 | Held | 4 | 2/2 | Yes |
| 2 | Unbraced | 3 | 1/2 | No |

Each unbraced line actually hit a gull with the bow before that gull dropped its payload. Neither line took an acid hit. Hull 2 lost a rider to a hard landing at tick 623, before the bow swat at tick 855. Hull 0 swatted at tick 806. These are fixed lines, not advice to leave brace off or a guarantee about other approaches.

Native headless DevRig replay on `62cbf20d36cc968cf437c892b8920c7e123c1f13`: 20 checks across four complete runs, via injected Godot controller events. To repeat, use a **fresh isolated profile** with Godot 4.7 and run:

```powershell
& $godot --headless --path . --script res://tests/inlet/test_fume_bank_swat.gd -- --isolated-fume-profile
```

No hardware controller or rendered playthrough is claimed.
