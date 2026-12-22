# Graceful desktop exit: audio voice retirement
Windows Godot 4.7/Rapier 0.35.2. No foreground window, hardware-audio or long-session claim.

- Matched real-time native controller route twice per base and node-exit cleanup candidate. Both groups were HOME 2/2, 3 stars, splits 226/470/715 and tick 968. Every direct process quit with audio playing retained 3 WAV / 3 PlaybackWAV objects. Stopping/freeing voices in Node exit was insufficient and is not retained.
- From live engine + water loops, immediate quit retained 3/3. Mute alone also retained 3/3. Waiting 350 ms while playing retained 2/2. Mute then drain 350 ms retained 0/0.
- The candidate stops audible voices without changing the saved mute preference, freezes further driving/input, and lets the mixer drain before orderly application quit. Matched raw Escape to dock then Escape exit, and synthetic root window-close while underway (two close requests), both exited without audio warnings. Matched full Still Reach controller route with ordinary dock/exit also retained zero audio objects with all 17 checks and unchanged course result. Forced process termination and direct test-harness quit are not app Quit; not fixed by this candidate.

Reproduction on the pinned engine: run `godot --headless --verbose --path . --script res://tests/inlet/test_graceful_audio_quit.gd -- dock` and repeat with `window`, each in a separate profile. Inspect stdout **and** stderr after exits. Do not substitute accelerated fixed FPS for this wall-clock diagnostic.
