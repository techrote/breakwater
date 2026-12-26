# Black Cape: release the rocket button to fire again

In the ordinary Black Cape rescue (course 15), hold throttle and brace, then release and re-press jet for the next burn. Holding RB through the entire route fired once, not whenever the rocket was ready. For keyboard, the ordinary jet key is Shift. The default pad shoulders are LB for brace and RB for jet; the dock can swap them.

When the cooldown has expired but the trigger is still held, the underway HUD says **RELEASE RB**, **RELEASE LB** (swapped), or **RELEASE SHIFT**. It shows **JET READY** again on release. Holding both inputs requires releasing both. This is a cue change only; it does not alter the ignition edge or timers.

## Verified line

The test used full RT with LB held from the normal ranked dock, no steering injection or throws. The pulse arm held RB for 15 ticks every 90 ticks (about a quarter second every second and a half). Use the jet readiness cue when playing rather than treating that replay cadence as a universal rule.

| Hull | No jet | RB held throughout | Fresh pulses |
| --- | ---: | ---: | ---: |
| Inlet Runner | 25.37 s / 0 burns | 23.60 s / 1 burn | 13.98 s / 10 burns |
| Rescue Runner | 19.65 s / 0 burns | 19.20 s / 1 burn | 13.25 s / 9 burns |

All six runs returned both crew, remained eligible for records, and used zero throws. The pulsed lines spent longer in the air; that is not evidence that pulsing is safe on other entries or without brace. See [outer rounding](black-cape-outer-rounding.md) for a separate test where the Inlet Runner lost a rider after releasing brace late.

## Reproduce

In a disposable, empty game profile, run the Windows Godot 4.7 console from the imported project:

```text
--headless --audio-driver Dummy --fixed-fps 60 --script res://tests/inlet/test_black_cape_rocket.gd -- --isolated-black-cape-rocket
```

On DevRig with Rapier2D 0.35.2, the current-draft replay passed 26/26 checks and all six emitted route rows exactly matched the saved comparison. The checks require clean rescue, ranking eligibility, the expected refire behavior, and the same ordering of finish times on these two lines; they do not gate on the exact times in the table. Native headless results from injected Godot controller events, not hands-on driving, graphics or performance qualification. No default settings, physics or route changes.
