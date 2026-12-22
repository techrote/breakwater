# Final outstanding campaign course after a demo

If an exhibition finished the only outstanding course, the result offered Next but skipped that course and sent the player to a previously cleared route. Now the result says This Route and returns to its dock selection. It still prioritizes another outstanding course if there is one. Once all 18 clearances are recorded, Review keeps its existing wraparound behavior. Demo eligibility and clearance requirements are unmodified.

DevRig native Godot 4.7 / Rapier 0.35.2, isolated scratch profiles: headless tests/inlet/test_ui.gd failed on the original next_course implementation and passed after the fix (exit 0 with empty stderr). The regression seeds 17 clearances and controlled terminal results; it verifies result dispatch and clearance semantics, not an actual game win. No rendered HUD, controller, or full campaign playthrough claimed. Next check is the result button at handheld sizes and a real final-course completion/reopen.
