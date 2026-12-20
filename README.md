# Breakwater

Get a little powerboat through a bad inlet with both passengers still holding on. Pick a line over the crests, back off before a hard landing, or leave the throttle wide open and see who makes it home.

![Palm Cut in the original playable build](docs/crossing.png)

## Play on Windows x64

Open [project.godot](project.godot) in **Godot 4.7 stable** and press F5. The project includes the tested Rapier2D library. All artwork, type, spray and sound are generated in code. No CyberSand checkout, asset downloads or native build required.

Alternatively, from PowerShell in this folder, point the launcher at the **console** executable.

~~~powershell
$godot = 'C:\Tools\Godot_v4.7-stable_win64_console.exe'
.\Breakwater.ps1 -Godot $godot
~~~

At the dock, press **F** for full throttle, then **G** on a fresh attempt for a more cautious crossing. Take over mid-demo with the driving controls. Try Palm Cut in the Inlet Runner first.

| At the dock | Key |
|---|---|
| Palm Cut / Sunset Rip / Squall Line | 1 / 2 / 3 or left and right |
| Inlet Runner / Light Skiff / Rescue Runner | Tab |
| Cycle Open, Level, Wet Line and Blend steering | H |
| Launch | Enter |

| Under way | Key |
|---|---|
| Throttle / reverse | W / S |
| Bow up / down | A / D |
| Brace passengers | Hold Shift |
| Toggle cruise | Space |
| Camera / mute / pause | C / M / P |
| Retry / return to dock | R / Esc |

Cross the finish upright enough to land in the water. You have 90 simulated seconds. **Held** counts seat restraints. Someone tumbling around the deck may still be dry. The game saves best eligible times in its own Godot user folder under Breakwater.

## Continue development

Read the [development handoff](docs/development.md) for the physics model, known issues, original results and possible courses. To run the standalone Windows checks in a fresh temporary profile, use the same Godot console executable.

~~~powershell
.\Breakwater.ps1 -Godot $godot -Verify
~~~

This is an independent arcade game extracted from the December 2026 PixelBoats experiment. The in-game window still carries the original working title. Its ocean is analytic. CyberSand's pixel simulation, editor and native extension are outside this project.

See [credits and dependency provenance](NOTICES.md). No open-source license has been selected for original game code or art.
