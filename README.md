# Breakwater

A physics-driven boat stunt game. Launch off a crest, swing the bow into a diving gull, and see what you can still land. Rescue is the current campaign, not the limit of the game: stunt, salvage and submerged jobs are in development.

![Palm Cut in the original playable build](docs/crossing.png)

## Play on Windows x64

Double-click **Play Breakwater.cmd** with Godot 4.7 stable installed, or open **project.godot** in Godot and press F5. If you use the portable Godot download, put both the Windows executable and its companion console executable beside the launcher. The project includes its tested Rapier2D library. No CyberSand checkout, asset downloads or native build required.

The dock has 18 courses in three sectors, three hulls and four helm modes. Watch the F or G demo to learn a route. Demo takeovers never count toward solo records or clears.

| At the dock | Key |
| --- | --- |
| Change sector / select a route in that sector | Q / E, then 1–6 |
| Move one route at a time | Left / right |
| Cycle hull / helm | Tab / H |
| Launch / watch fast / watch braced | Enter / F / G |
| Pick a practice leg / start practice (no records) | [ / ], then B |
| Field guide | I / F1 |
| Heroic Endangerment exhibition | F5 (in game, at the dock) |
| Physics Lab: toggle torque / recharge / burn / dive | K / J / L / U |

| Under way | Key |
| --- | --- |
| Throttle / reverse | W / S |
| Bow up / down | A / D |
| Hold brace / hold precision throttle | Space / Ctrl |
| Cruise / careful cruise | F / Z |
| Throw loose salvage forward / aim and throw | X / left click |
| Stern boost / downward boost (Lab dive enabled) | Shift / hold G, then press Shift |
| Toggle close camera / hold look astern | C / V |
| Water effects / mute | F2 / M |
| Pause / retry / return to dock | P / R / Esc |

**Fowl Play** has ramming sharks and diving gulls; **Dock 51** has physical tractor carriers. A route marker wakes the opponent. Its body, actual contact and line of sight decide what happens, not a timed strip. Read the windup, give the body room, or aim a piece of loose salvage at the actor. X throws forward without aim assist. A genuine rising bow contact can swat a diving gull. Try Rescue Runner for the new near-vertical pitch limit; shallow and ordinary angles still steer normally. The stern jet is a finite burn that follows hull pitch and can light in the air. It recharges automatically; let go of Shift and press again once the jet is ready. Retry starts charged, but still requires a fresh press. At the dock, press Enter for manual play; F and G start demos, not cruise or boost. Only an intentional dock button click can launch a run from the dock. Read the [Rapier-first roadmap and hourly handoff](docs/rapier-roadmap-and-hourly-handoff.md).

Clear all 18 channels, then chase three medals per course: reach home, keep both crew strapped in, and beat par. Active simulation time drives scoring. Best times require a solo run with both crew held. Older unverified bests stay on disk but are no longer ranked. New solo bests add checkpoint split comparisons. Camera, sound and water settings are remembered separately from route records. At results, Enter retries, Tab returns to the dock, and N selects the next uncleared course after a finish.

### Physics Lab

All four dock toggles start off. K lets you command more pitch torque near vertical, J allows a fresh jet activation after the previous burn without water recharge, L extends the held burn (up to 1.8 seconds), and U enables the alternate G+Shift downward burn. Shift alone uses the normal jet direction. With any override enabled, the entire attempt is **UNRANKED**: no best times, splits or medals are saved. Turn off the switches at the dock before starting a new ranked attempt. The Lab is not a finished submarine mode.

See [the design and test boundaries](docs/physics-lab-and-mission-direction.md).

## Continue development

Read the [development handoff](docs/development.md) for the physics model, known issues, original results and possible courses. To run the standalone Windows checks in a fresh temporary profile, use the same Godot console executable.

~~~powershell
.\Breakwater.ps1 -Godot $godot -Verify
~~~

This is an independent arcade game extracted from the December 2026 PixelBoats experiment. Its ocean uses analytic waves with optional shader lighting; the original arcade physics are preserved. CyberSand's pixel simulation, editor and native extension are outside this project.

See [credits and dependency provenance](NOTICES.md). No open-source license has been selected for original game code or art.


**Underkeel Survey (O at the dock):** A separate, unranked two-mark dive and recovery on Still Reach. [Controls and objective](docs/underkeel-survey.md).

**Outer Bar Trial (Y at the dock):** Optional unranked Heavy Barge in a bigger Squall Line. [Controls and test scope](docs/outer-bar-trial.md).

**Heavy Crew (T at the dock):** The same Outer Bar sea and hull, with four independently restrained Rapier riders. Use A/D to trim and hold Space before impact. The trial is unranked; Y still takes the original two-rider route. [Controls and tested trade-off](docs/heavy-crew.md).

**F4 Fowl** starts [Fowl Interception](docs/interception.md). Launch into the first gull with the stern jet, then get the hull back on the water upright with both riders held. Unranked; throws are disabled in this side job.

**F3 Cargo** starts [Cargo Recovery](docs/cargo-recovery.md) on Still Reach. Bring the floating crate to the twin posts, slow it down, and press **E** to secure or unload. Unranked; campaign records are untouched.

**F5 Heroic** starts [Heroic Endangerment](docs/heroic-endangerment.md). Execute an airborne jet-assisted bow swat, land braced and take both crew all the way home for double stunt points. Unlike F4, this runs the full Fowl Play course. Session score only; no campaign records.

In unranked **F6 Deep Survey**, press **F7** for optional Tap Helm. Tap W/A/S/D, arrows, Ctrl or Space to hold that input, and tap the same key again to release it. F8 starts one bounded dive only when the jet is ready; an early tap is never queued. Pause, focus loss, Retry, or switching the mode off clears held controls. Ordinary courses keep the standard inputs.

### Controller preview

Standard mapped gamepad: D-pad left/right selects a course at the dock, X selects the boat, and A departs. Right/left triggers drive forward/reverse, left stick trims, holding its click (L3) gives the same precision drive as Ctrl, LB braces, RB ignites the jet, X throws, and Start pauses/resumes. At results, A retries and B returns to the same dock. D-pad right selects the next dock from settled rescue results; press A at the dock to start the next run. Keyboard remains available. The latest input type selects button hints for this session. Losing the active controller clears held pad input and pauses an ordinary live run. Release and press RB again after Retry or Resume. L3 also needs a fresh press after leaving the dock, pausing, losing the pad, or retrying.

The button letters above are the Xbox names. The HUD uses them for identifiable Xbox/XInput devices and uses BOTTOM, RIGHT, LEFT and TOP for other or unnamed controllers. These mean face-button positions, not D-pad directions. A controller identified only as generic can still be mapped by Godot; this changes hints, not the mapping.

See the [Fume Bank swat check](docs/fume-bank-swat.md) for a useful route comparison. Scripted verification uses Godot joypad events and the controller connection signal; a physical-controller and small-window playthrough remain separate release checks.

At the dock, click the right stick or press F10 to swap the controller brace and boost shoulders. The setting is saved; keyboard controls are unchanged.

**Toggle brace:** In the dock select the Brace control, press F11, or click the left stick (L3). Hold is the default. In Toggle mode, a fresh Space or mapped brace-shoulder press toggles brace; key repeat does not retrigger it. Pausing, losing focus or the pad, retrying, and docking start the next control interval unbraced. The setting persists, not the latched action. Survey Tap Helm retains its own Space behaviour.

### Optional outboard effects

Use **Strike FX** on the dock or pause screen, or press **semicolon**. This only
controls neon coolant and sparks. On a verified prop strike, the contacted
part of an already-ejected robot wraps around the rotor briefly (10–17 ticks)
before being flung up and left. Its original Rapier bodies pull on
stretching joint cables that can tear in sequence; a longer internal cable
runs through the chassis and keeps the head and lower assembly threaded
as the shell opens. Debris only collides with scenery; the toggle doesn't
change physics or score.
Debug/development builds default on; release exports default off. Portable
production packages use the packer’s `--production-defaults` option. An explicit
player choice is saved; merely changing other settings does not save the build default.

Airtime cannot eject the crew by itself. It slightly lowers resistance to the
next measured hard landing, less so while braced. On larger crewing layouts
the actual frontmost rider is more exposed. Hull inversion and hazards still
use their independent retention rules.
