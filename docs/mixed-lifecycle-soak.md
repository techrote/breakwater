# Mixed-load return-to-dock check

Windows DevRig, Godot 4.7 and Rapier2D 0.35.2. From a fresh disposable APPDATA, run Godot console with --headless --path <checkout> --max-fps 90 --script res://tests/inlet/test_mixed_soak.gd -- --mute. Require the explicit zero-failure receipt in addition to exit 0.

Three rounds cycle through raw Enter (Still Reach), T (Heavy Crew), Y (Outer Bar), O (Underkeel). Hold W + Space for 80 native physics frames per start, confirm travel, then return to dock using Escape. Require distinct hull RIDs, expected aboard counts, stable per-mode body/joint counts, no valid old crossing node IDs after settling, and a flat settled dock node count.

Observed 77/77: 12 valid unique hull RIDs, 21 bodies / 20 joints in two-rider starts versus 41 / 40 in Heavy Crew. All 71 or 131 retired crossing nodes invalidated on every return. Dock count stayed at 85. This covers short mixed-mode lifecycle, not full course finishes, rendered frame pacing, or long-duration memory.
