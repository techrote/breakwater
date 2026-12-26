# Deep Survey: cue follows the dive

At both 480×270 and 360×260 window sizes, the stock lower HUD still asked for another dive at the diamond after two marks, while its upper HUD asked the pilot to surface. The lower HUD now asks the player to stay braced and surface upright after both marks. It also says to wait while the second jet recharges. Before a ready dive, it keeps the raw keyboard or Tap Helm instruction. No changes to inputs, the boat, objectives, campaign records or advancement.

## DevRig witness

Godot 4.7 Compatibility / Rapier2D 0.35.2 / GeForce GTX 1650 SUPER, isolated muted runs. The native window sizes are real; the game captures its internal 640×360 framebuffer. Rendered frames were inspected, not a human playtest or frame-rate measurement.

| Native scripted line | Stock and cue-only draft |
| --- | --- |
| Deep Survey good line | Four underwater marks at t67/73/141/144; second burn t109; upright completion t160, two crew aboard |
| Second dive deliberately late | Second burn t124; misses both second marks and reports that cause at t190 |
| Original one-dive Underkeel | Completes t131, two aboard |

All three emitted route summaries matched exactly against stock at each window size; this is summary parity, not a full deterministic trace. The rendered witness also checks two recovery cues and the second-dive recharge cue: 32 checks at each size. Separate native Tap Helm (10 checks) and survey feedback (23 checks) pass; both of those headless runners reported ObjectDB cleanup warnings at exit. They do not establish visual Tap Helm or physical controller behavior.

## Repeat

From a clean imported project, use a fresh application profile and create an empty writable directory for `BREAKWATER_SURVEY_FRAMES`. Run the Godot 4.7 player with:

```text
--audio-driver Dummy --rendering-method gl_compatibility --disable-vsync --fixed-fps 60 --script res://tests/inlet/visual_deep_survey.gd -- --isolated-deep-survey-profile
```

Repeat with a fresh profile, separate output directory and `--tiny` after the separator. `SURVEY FRAME` rows identify captured states. Do not use a live save/profile. Raw screenshots are intentionally not checked in.
