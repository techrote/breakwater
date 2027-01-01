# Desktop save recovery

Settings and Rescue records keep their old filenames and mode/ruleset keys. Existing unversioned ConfigFile saves load as version 0; the next successful write adds a schema marker. A newer schema is never overwritten by this build. Heroic is still session-only.

A write stages a same-directory file, reopens it, safely rotates the previously readable file to .previous, then replaces the active file. Startup prefers active, falls back to .previous when active is missing or unreadable, and never promotes .pending files. Bad active data cannot replace a valid backup. This addresses a single writer interrupted during ordinary file replacement; concurrent writers sharing one profile and sudden power loss are not certified. Existing ranked eligibility logic is unchanged.

The isolated Windows verifier checks missing/legacy data, uncommitted intent, failed backup staging, rotation, fallback, forward-schema refusal, and the actual Game options entry point. No player profiles are used.
## Actual process termination and reopen

Run `Verify Breakwater Save Recovery.ps1 -Godot <Godot 4.7 console executable>` on Windows. It uses a random disposable profile and terminates only the Godot child it starts, after a known closed-file checkpoint with distinct committed, previous and pending values. This verifies real process restart and recovery from injected filesystem states. It does not claim a crash during the OS rename or sudden power loss.

Windows Rapier 0.35.2 result: the lost/corrupt active record recovered the previous generation, while committed options won over the unfinished write. A raw-keyboard Lab K attempt that tries K in flight and then uses Retry reached HOME with both aboard at tick 854, without changing any of the three record files. A clean stock attempt from the dock reached the same tick and [243,446,651] splits under W+Space, but wrote the eligible record; a second fresh process read the recorded race time, all three splits and course clearance. No user profile, option or gameplay default was changed.
