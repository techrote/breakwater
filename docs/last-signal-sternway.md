# Last Signal: optional sternway before the final tractor lock

This is an exploratory replay of the ordinary campaign, not an additional job or a change to boat physics. It starts course 18 from the normal dock (E, E, 6, select hull, Enter). The shared approach uses W+Ctrl with Space braced and small raw A/D trim taps. At the fifth enemy's first native WINDUP, the control keeps holding its usual inputs. The comparison keeps bracing, swaps W for S at full reverse for exactly 73 accepted ticks, then resumes its usual approach. No boost, throws, teleport, scene edits, control takeover, or practice starts.

The script compares the SHA of sampled native approach telemetry through the split, not all of Rapier state or cross-build determinism. Beam exposure is the count of accepted frames where the final actor's native `beam` flag is active (real force), not time the cosmetic warning was shown. Sternway is observed velocity and travel back from the farthest x reached, not merely the fact that S was pressed.

Run with a fresh profile and the pinned Windows Godot 4.7 console from the project:

```powershell
$env:APPDATA = (New-Item -ItemType Directory (Join-Path $env:TEMP ("last-signal-" + [guid]::NewGuid()))).FullName
& $Godot --headless --disable-vsync --fixed-fps 60 --path . --script res://tests/inlet/test_last_signal.gd -- --mute --isolated-last-signal-profile --boat=0
```

Choose `--boat=2` for Rescue Runner, using another fresh profile. This bench is explicitly opt-in, outside the ordinary verifier. `--settled` and `--full` are exploratory launch variants, not qualified controls. The measured figures below are simulated active time, not fps or total wall time.

## Pinned native outcome

Inlet Runner: matching approach digest `bdb6dfc1c371d5b679c51ab5cde415fa216b06f30bb1f32fb7c15ab67baf38b0`; warning at tick 2160, x3777.721, forward velocity 75.684. Both original riders were still attached at that point.

| Input after warning | Final beam | Finish |
| --- | --- | --- |
| Keep precision W + brace | t2240–2283, 44 ticks | HOME 2/2 at t2545 (42.42 s), PB-eligible |
| S + brace for 73 ticks, then resume | t2298–2310, 13 ticks | HOME 2/2 at t2776 (46.27 s), PB-eligible |

Reverse reached vx −37.30 and retreated 59.69 cells. This is optional risk management: 31 fewer ticks under the beam in this replay in exchange for 231 extra route ticks (3.85 s). Neither branch lost a rider and each was captured once, so this does not establish a safety advantage or avoidance guarantee. The shorter exposure did not warrant changing the rules or prescribing reverse to the player.

## Rescue Runner: keep the precision approach

On draft base `c2eb8c02ea012d9adcdc44847cadcb5aa83a9878`, the stock Rescue Runner completed both arms via the ordinary ranked dock start. Native Windows Godot 4.7 / Rapier2D 0.35.2; six checks passed. Both arms shared approach digest `fb2885eaee037f9c068bc3b474f6b84dc33ab3903e0aabbb15f3850dbaf25bd9`, hit the warning at tick 1790, and still had both crew attached. No throws, boost or injected poses.

| Input after warning | Final beam | Finish |
| --- | --- | --- |
| Keep precision W + brace | t1860–1907, 48 ticks | HOME 2/2 at t2141 (35.68 s), PB-eligible |
| S + brace for 73 ticks, then resume | t1887–1940, 54 ticks | HOME 2/2 at t2201 (36.68 s), PB-eligible |

Reverse briefly reached vx −7.77 and measured 5.47 cells of retreat from the local high-water mark in progress. The carrier still completed one additional capture in each arm. In this Rescue Runner replay, the reverse traded one second and six more beam ticks for no change in crew outcome, unlike the earlier Inlet Runner replay. Use the steady precision line as the documented Rescue Runner example. Do not turn the 73-tick reversal into general player advice or change campaign rules from this pair. These are scripted native replays, not a human playtest, visual check, or guarantee under other approaches.
