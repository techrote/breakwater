# Development handoff · 20 December 2026

> This records the original tour. Its timed-strip description is historical; consult [Rapier-first handoff](rapier-roadmap-and-hourly-handoff.md) for the successor implementation.

## What to keep

The joke works when players can see the bad decision coming and still choose to floor it. Give them enough pitch control to time the landing in side view. Leave real capsizes, loose passengers bouncing on deck and the occasional lucky recovery possible. The original visual reference was rough inlet boating, especially a high bow followed by a sheet of white water across the passengers. No reference footage is required or bundled. The current artwork depicts an original industrial flood zone: oxidized utility craft and floodworks, cold signal lighting and restrained hazard colors.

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

## Water lighting and chase view

water_light.gdshader shades only the analytic sea profile: depth attenuation, animated caustic veins and grazing reflection. The mesh is under the hull; foreground crest and spray remain independent. No screen reads or texture taps. V or --flat-water selects the non-shader course palette. The physics trace does not depend on this setting. C switches between wide default and the close chase view. At small window sizes the HUD swaps single-pixel body text for antialiased text within the same control bounds.

Graphical shader comparison (not headless):

~~~powershell
& $godot --path . --audio-driver Dummy --resolution 640x360 --script res://tests/inlet/water_light.gd -- --mute
~~~

The check captures all five frozen scenes with FX off/on, changes only shader time, and verifies that sky pixels are unchanged and disabling FX restores the original frame.

## The 18-course tour

All names, lengths, palette families, per-route wave profiles, pars and limits are in swell.gd. SCHEDULE in hazards.gd stores each ordered set of first-crossing markers. The original three and Fowl Play and Dock 51 keep their original sea profiles. The 13 extensions mix varied primary and counter-travelling wave trains, one or more storm bands with recovery gaps, and course-specific waterfront landmarks.

| Sector | Courses |
|---|---|
| Flood Control | Palm Cut, Sunset Rip, Squall Line, Fowl Play, Dock 51, Still Reach |
| Industrial Reaches | Rust Narrows, Cinder Ferry, Glass Sound, Gull Works, Echo Lock, Lost Mooring |
| Outer Perimeter | Salt Circuit, Ion Basin, Black Cape, Fume Bank, Null Channel, Last Signal |

Crossing a marker first starts a 66-tick warning in the forward strip. It is harmless until the 42-tick active window; thereafter the strip is clear. Slowing makes it possible to wait out the band, and bracing reduces exposure. The laser can also be cleared over its crest-level band. Hazard forces act through Rapier; nothing teleports the craft or adds hidden impassable walls. Each emitter has its own brief audio cue and a glowing weak point. Ordnance uses a fixed-tick arcade arc and swept hit testing; destroying an emitter ends its force for the attempt, with a bounded spark and wreck pass. No scenery collision or terrain destruction is implied. The G demo follows a lower-throttle line through the warnings and holds the brace. The F demo runs flat out. Stars reward a finish, both seat restraints and par time separately.

Results use simulation ticks for the displayed/scored active race time. The capture's elapsed_us is active wall time, wall_elapsed_us is wall time since attempt setup; FINISH provides corresponding separate fields. Pause advances neither the simulation nor the active stopwatch. Legacy rides remain stored separately because old captures cannot prove demo takeovers were excluded.

The verification launcher keeps the historical 24 original Blend trace comparisons and adds a separate controller matrix across 15 new courses, marker/avoidance and projectile checks, and UI/progression tests. For a graphical check at 480 × 270, open an isolated profile and invoke:

~~~powershell
& $godot --audio-driver Dummy --path . --fixed-fps 60 --disable-vsync --resolution 480x270 --script res://tests/inlet/visual_routes.gd
~~~

The probe selects Fowl Play and Dock 51 through the game scene, captures warnings/active hazards and a real full-throttle wipeout. PNGs are 640 × 360 logical viewport images, even at smaller window sizes. This is not a rendering benchmark.

The evidence folder is excluded from Godot import. Its cast snapshots are historical and may require their contemporary scripts. Hash records refer to the original runs, with machine-specific paths shortened. Keep the active tests separate.

## Second polish pass

* Practice uses one of four chart positions and skips markers already behind the launch point. It has no medal, clear, time or split eligibility. The slower Z cruise and standard Space cruise are mutually exclusive; manual forward or reverse cancels both. The chase camera looks farther ahead as boat speed gains.
* Score debrief records the first actual loss of a restraint, before later releases or capsizes can obscure it. Personal-best split times use the same fixed step clock and only compare saved solo, both-held results. Display and mute options have their own configuration file.
* New hazards vary by kind and sector in warning/active duration. Visual and audio alert and activation cues are distinct. Pulse heat limits sustained firing, with a cooldown and hit flash; a short burst can still disable an emitter.
* Expansion coast stations and wave envelopes are individually authored. The original three courses retain numeric driving fixtures, and the first five retain their sea profiles. Expansion pars invite a faster line than the first release without requiring shooting.
* The water shader uses a persistent indexed quad strip and a narrow analytic crest data row, rather than remeshing on every draw. Close water has directional sky reflection and wind-driven foam, with exact flat-mode fallback coverage.

Graphical checks: tests/inlet/visual_polish.gd visits actual course selection and practice starts on Cinder Ferry, Ion Basin and Last Signal; add -- --compact to check a 360 × 260 window. The ordinary verification suite checks course, crew, solo score, practice exclusion, heat/cooldown and the 24 baseline traces. For paced validation, tests/inlet/courses.gd accepts --start=5 --cap=0.60 --care-only after Godot's separating --.
