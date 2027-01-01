# Palm Cut Bell Trial — replayable unranked stunt

A separate job in F7 Stunt Dispatch, page 3, uses the stock Palm Cut water,
Inlet Runner, the current ordinary helm selection and the actual rising-face
bell already used by the ranked course. No new hull forces, water, or launch
trigger. The job starts from the dock, disables Physics Lab
overrides for its own run, and leaves the owner's selected ranked route,
boat, and options alone when returning to Dispatch.

## Objective

Hold forward power (W) and brace (Space). Read the amber bell, and tap Shift
when the cue says RISING. Keep brace through visible flight and a supported
upright return to water, then get both crew home. A successful job requires
one actual jet, the existing live rising-face eligibility and dry-to-wet
landing monitor, HOME, two intact crew, and no prior loss. A quicker but
mistimed jump is not success; an ordinary no-jet rescue still brings the
crew home but is not a completed stunt. Retry retains the exact job, resets
the hull/crew and landing monitor, and Back returns to the previous dock
and Dispatch. There is no ranked unlocking, medals, best-time write, forced
trajectory, or new score.

Dispatch now supports a partial final page. Existing 16 jobs keep their
indices; navigation cannot select a nonexistent slot. The live HUD shows
BELL TRIAL / UNRANKED and the result gives jet and landing feedback.

## Native qualification

Parent 801b5b0af386c8ff2f7c6e8506ddd6cfd359d6ff. The isolated host's
project, scene and 32 GDScript/shader files all matched the exact parent
Git blob identities before modification. Native Godot 4.7 stable and
Rapier2D 0.35.2, headless, ordinary injected raw-key events through the
game's actual handlers, no direct pose, velocity or event overrides.
Final test: test_palm_trial.gd, 21/21 checks, four real complete runs.

| Arm | Jet | Ignition x / tick | Land | HOME tick | Crew | Trial result |
| --- | --- | --- | --- | --- | --- | --- |
| No jet | 0 | — | — | 1031 | 2/2 | JET NOT USED |
| Rising cue | 1 | 1030.35 / 370 | supported t437 | 983 | 2/2 | BELL TRIAL CLEARED |
| Early | 1 | 880.31 / 318 | rewet t420, outside bell eligibility | 964 | 2/2 | BELL LANDING MISSED |
| Ordinary ranked | 0 | — | — | 1031 | 2/2 | ranked PB, 3 medals |

Timed launch peak observed clearance 66.80 world units; early launch
101.98 units. These are measured single deterministic control lines,
not a human performance claim. All three job attempts zero medals,
not eligible, and exact seeded ranked record bytes remained untouched.
Ordinary ranked return matches no-jet motion and writes its 17.18333 s
PB and three medals only after leaving Dispatch. Lab toggles remain
unapplied during the job. Partial-page checks use actual key events.
Actual graphical readability/physical gamepad/interactive play remain
unqualified. Existing teardown emitted ObjectDB instance-leak warning,
no SCRIPT ERROR or failed assertion. No RC3/live/profile mutation.

