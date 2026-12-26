# Underkeel Survey

From the dock press **O**, or select **O Survey**. This starts an independent, unranked Still Reach run in the Rescue Runner and leaves your normal route, hull and Physics Lab settings alone.

1. Hold **Ctrl+W+D** until the boat reaches the amber buoy. The setup uses a short precision-throttle approach, not full power.
2. Release the approach keys. Hold **Space** and press **G+Shift** for roughly 0.4 seconds. Let go of G and Shift but keep bracing to surface.
3. Cross both survey markers while the entire hull stays under. Then surface, stay upright and keep moving forward to complete the survey. If it doesn't come together, **R** retries; **Esc** returns to your previous dock selection.

After a successful survey, select **N Deep Survey** to try two consecutive dives with a fresh boat and crew. **Tab Dock** still returns to the berth selected before Underkeel. The follow-up stays unranked. The underwater marks are at world x232 and x256. The hull must cross forward on distinct ticks without emerging between them. The live wave is sampled across the real hull outline, not a wetness flag. On exit, the same supported, upright, forward run must last 15 physics ticks and cover 20 game pixels. The survey does not score rescues or share campaign records. It enables downward and long burns only in this mode, with normal cooldown and torque limits. No bridge, water solver, physics tune, or campaign route changed.

## Native receipts

The scheduled pass used Godot 4.7 and Rapier 0.35.2. Scripted controls from the ordinary spawn hit both marks at ticks 64/68 (minimum hull-air clearance 2.42/1.92 px under the surface), and the objective ended at tick 87. Both passengers were aboard in that witness, although this is a hull survey, not a two-passenger score. The matched stock arm scored neither mark. The Game-level test protects existing best, split and clearance bytes through survey completion, Retry and even an injected faster HOME result; a subsequent ordinary run remains eligible.

A headless input witness is not a hands-on visual evaluation. The amber and survey cues still need a small-screen read on an available DevRig.

The production Game input path also passed from an ordinary spawn with raw key events: Ctrl+W+D for 42 ticks (x156.31), then Space+G+Shift for 24 ticks, and Space alone on exit. The brief dive completed at tick 85 with both riders and no eligible record. The HUD progress reports two marks and one recovery, not the course finish distance.

### Gamepad
At the dock, press the right face button (B on Xbox) to start Underkeel. Hold L3, RT and stick right to approach. Release drive and trim at the buoy, brace, and hold the top face button (Y on Xbox) with the assigned jet shoulder. D-pad Right after a successful Underkeel starts Deep Survey with a fresh crew. Both surveys stay unranked. The same keyboard and Tap Helm controls remain available.
