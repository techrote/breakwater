# Ion Basin: easing off at the tractor warning

On the ordinary ranked Ion Basin course (14 of 18), full throttle and continuous brace beat easing off at every tractor warning in these two fixed approaches. Both boats still brought both crew home in every run. This is useful route-development evidence, not a universal steering recommendation.

| Hull | Reduced throttle per warning | Active beam ticks, all four carriers | Captures | Finish tick |
| --- | ---: | ---: | ---: | ---: |
| Inlet Runner | 0 | 52 | 4 | 1345 |
| Inlet Runner | 25 ticks | 78 | 4 | 1407 |
| Inlet Runner | 55 ticks | 92 | 4 | 1462 |
| Rescue Runner | 0 | 5 | 1 | 1065 |
| Rescue Runner | 25 ticks | 8 | 2 | 1097 |
| Rescue Runner | 55 ticks | 44 | 4 | 1172 |

Each arm selected the hull at the normal dock, held LB for brace, and used RT=1 except for RT=0.35 during the specified window from each distinct carrier's native WINDUP. No steering, jet, throws, or pose injection. Beam ticks count the carriers' active beam flags, not the warning display. The first warning sampled at t242 for Inlet Runner and t196 for Rescue Runner. Interventions can change subsequent arrivals, so these are whole-route comparisons, not four independent single-carrier trials.

Native Windows Godot 4.7 / Rapier2D 0.35.2, gameplay sources unchanged from draft base `50fae3594f7ecfe7070cb530316dca787db75128`. All six rows match the earlier capture and all 24 checks passed. The script asserts ordinary inputs, native cues, intervention durations, and eligibility semantics; the timings above are observations, not hard-coded acceptance thresholds. No rendered, physical-controller, or human playtest claim.

To reproduce with the Godot console from the project (this writes only to the fresh test profile):

```powershell
$env:APPDATA = (New-Item -ItemType Directory (Join-Path $env:TEMP ("ion-basin-" + [guid]::NewGuid()))).FullName
& $Godot --headless --disable-vsync --fixed-fps 60 --path . --script res://tests/inlet/test_ion_basin_windup.gd -- --mute --isolated-ion-basin-profile
```
