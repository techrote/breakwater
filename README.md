# Breakwater

A physics-driven boat stunt game. Launch off a crest, swing the bow into a diving gull, and see what you can still land. Rescue is the current campaign, not the limit of the game: stunt, salvage and submerged jobs are in development.

![Palm Cut in the original playable build](docs/crossing.png)

## Play on Windows x64

Double-click **Play Breakwater.cmd** with Godot 4.7 stable installed, or open **project.godot** in Godot and press F5. The project includes its tested Rapier2D library. No CyberSand checkout, asset downloads or native build required.

The dock has 18 courses in three sectors, three hulls and four helm modes. Watch the F or G demo to learn a route. Demo takeovers never count toward solo records or clears.

| At the dock | Key |
| --- | --- |
| Change sector / select a route in that sector | Q / E, then 1–6 |
| Move one route at a time | Left / right |
| Cycle hull / helm | Tab / H |
| Launch / watch fast / watch braced | Enter / F / G |
| Pick a practice leg / start practice (no records) | [ / ], then B |
| Field guide | I / F1 |
| Physics Lab: toggle torque / recharge / burn / dive | K / J / L / U |

| Under way | Key |
| --- | --- |
| Throttle / reverse | W / S |
| Bow up / down | A / D |
| Brace passengers / cruise / careful cruise | Shift / Space / Z |
| Fire an assisted pulse / aim and fire | X / left mouse |
| Stern jet / downward jet (Lab dive enabled) | F / hold G and tap F |
| Close camera / water effects / mute | C / V / M |
| Pause / retry / return to dock | P / R / Esc |

**Fowl Play** has ramming sharks and diving gulls; **Dock 51** has physical tractor carriers. A route marker wakes the opponent. Its body, actual contact and line of sight decide what happens, not a timed strip. Read the windup, give the body room, or use a pulse on the actor itself. A genuine rising bow contact can swat a diving gull. Try Rescue Runner for the new near-vertical pitch limit; shallow and ordinary angles still steer normally. The stern jet is a finite burn that follows hull pitch and can light in the air. It recharges automatically; let go of F and press again once READY shows. Retry starts charged, but still requires a fresh press. At the dock, press Enter for manual play; F there starts a demo. Read the [Rapier-first roadmap and hourly handoff](docs/rapier-roadmap-and-hourly-handoff.md).

Clear all 18 channels, then chase three medals per course: reach home, keep both crew strapped in, and beat par. Active simulation time drives scoring. Best times require a solo run with both crew held. Older unverified bests stay on disk but are no longer ranked. New solo bests add checkpoint split comparisons. Camera, sound and water settings are remembered separately from route records. At results, Enter retries, Tab returns to the dock, and N selects the next uncleared course after a finish.

### Physics Lab

All four dock toggles start off. K lets you command more pitch torque near vertical, J allows a fresh jet activation after the previous burn without water recharge, L extends the held burn (up to 1.8 seconds), and U enables the alternate G+F downward burn. F alone uses the normal jet direction. With any override enabled, the entire attempt is **UNRANKED**: no best times, splits or medals are saved. Turn off the switches at the dock before starting a new ranked attempt. The Lab is not a finished submarine mode.

See [the design and test boundaries](docs/physics-lab-and-mission-direction.md).

## Continue development

Read the [development handoff](docs/development.md) for the physics model, known issues, original results and possible courses. To run the standalone Windows checks in a fresh temporary profile, use the same Godot console executable.

~~~powershell
.\Breakwater.ps1 -Godot $godot -Verify
~~~

This is an independent arcade game extracted from the December 2026 PixelBoats experiment. Its ocean uses analytic waves with optional shader lighting; the original arcade physics are preserved. CyberSand's pixel simulation, editor and native extension are outside this project.

See [credits and dependency provenance](NOTICES.md). No open-source license has been selected for original game code or art.
