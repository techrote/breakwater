# Development handoff · 20 December 2026

## What to keep

The joke works when players can see the bad decision coming and still choose to floor it. Give them enough pitch control to time the landing in side view. Leave real capsizes, loose passengers bouncing on deck and the occasional lucky recovery possible. The original visual reference was rough inlet boating, especially a high bow followed by a sheet of white water across the passengers. No reference footage is required or bundled.

## Where to work

All paths below are under scripts/inlet unless indicated.

* **game.gd** owns the dock, input, camera, records, session reset and the 640 × 360 viewport. The project boots this Node2D through breakwater.tscn. **start.gd** preserves the original SceneTree script entry. Keep the simulation at 60 physics steps per second. Several rules count ticks directly.
* **crossing.gd** owns one attempt, impacts, splits, retention and scoring. **swell.gd** samples travelling waves in a moving window with down-positive Y. **surf.gd** draws the same surface with bands, foam and spray. There is no cellular fluid, water shader or two-way displacement.
* **hull.gd** samples 13 stations and applies forces to a Rapier rigid body. The copies of pixelboat_profile.gd and pixelboat_controller.gd one folder up supply vessel settings, throttle slew, reverse and propeller behaviour. Hull tuning and the arcade ocean live here independently of their source project.
* **helm.gd** scales the player's torque. Open gives full authority, Level measures pitch against the horizon, Wet Line fits the wet contacts, and Blend filters a confidence-weighted 65% of that slope. When airborne it decays toward level. Gain fades between 15 and 82 degrees, retaining 60% to recover and 9% to push further. There is no automatic righting torque.
* **crew.gd** manages two articulated adults, each with ten bodies, buoyant vest, brace reactions and a releasable seat pin. Track restraint loss separately from first immersion. Preserve the inertia floor and check joint speeds before changing limb dimensions. See the [early failures and retests](../evidence/cast/README.md).
* **coast.gd**, **launch_art.gd**, **letters.gd**, **hud.gd** and **sound.gd** create the skyline, split hull layers, lettering, UI and synthesized audio. Run tests/inlet/check.gd to create theme strips under user data. smoke.gd is a separate draw exercise.

## Reproduction and evidence

Windows x64, Godot 4.7 stable 5b4e0cb0f, Compatibility renderer, Rapier2D 0.35.2. Run the README verification first. The Godot console executable used here had SHA-256 d8055fb8c7e7f5010d7439ec69be051554055dae55a265f8647bd7301c34161c. The executable is external.

~~~powershell
.\Breakwater.ps1 -Godot $godot -Flags @('--course=2','--launch=0','--helm=3','--demo=care','--mute')
& $godot --headless --path . --fixed-fps 60 --disable-vsync --script res://tests/inlet/drive.gd -- --helm=2
python evidence/compare_helm.py
~~~

Course, launch and helm are zero-based in dock order. Use --quick for immediate manual driving or --demo=full for the reckless pilot. --capture writes drive.csv and viewport PNGs under user data. Copy them before resetting as names repeat. Run each drive matrix with separate APPDATA or copy its CSVs before the next mode. The Python analysis reads archived traces only.

The four evidence/helm folders hold 96 original runs. The first digit is course, the second is hull. Full runs wide open. Care uses 70% gas, feedback trim and bracing. Lean and save exercise the first hull on each course. A blank outcome at 3,500 steps means the probe stopped early. Gameplay allows 5,400 steps. Blend reduced the maximum adjacent datum jump from 39.72° on Wet Line to 3.84° across those runs. Largest same-direction gain change fell from 0.60 to 0.05. These are controller values, not measured torques.

Standalone headless verification repeated Blend with **24 byte-identical CSVs**, 16 home and eight capsizes. [Driving summary](../evidence/standalone.txt), [56 crew checks](../evidence/standalone-crew.txt), [dummy audio](../evidence/standalone-sound.txt). Compare exact traces on this platform first. Other builds may diverge. Fixed-step runs measure behaviour and do not establish rendering performance. The [original visible run](../evidence/original-play.txt) on a TITAN RTX reached home in 1,039 ticks with one held. The headless full pilot reached home in 1,046. SceneTree input timing and presentation differ. The README image is from the original session. No standalone visual or listening verdict is implied.

## First follow-ups

1. Check dock and results overlays at small sizes, especially takeover text near mute and how much of a wipeout the scorecard hides. Separate active timing from pauses. Keep demonstration takeovers out of personal bests.
2. Play the sound mix on speakers. Dummy-driver checks only cover synthesis and routing. Check spray readability during hard bow landings.
3. If adding courses, extend course selection, limits, route lengths, sea, palette, backdrop, tests and scoring together. The two unbuilt ideas were **Fowl Play** with laser sharks and acid-dropping gulls, and **Dock 51** with an alien tractor beam. Trigger readable hazards on first crossing distance markers. Preserve a safe line and make bracing or slowing down matter. No hazard routes were implemented in this snapshot.

The evidence folder is excluded from Godot import. Its cast snapshots are historical and may require their contemporary scripts. Hash records refer to the original runs, with machine-specific paths shortened. Keep the active tests separate.
