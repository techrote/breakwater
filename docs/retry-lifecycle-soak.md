# Retry lifecycle soak (Windows prototype)

Base: 81f454b6ca658892fc652acb8b90ddc68850455a. Windows DevRig; Godot 4.7 (5b4e0cb0f), Rapier2D 0.35.2; ordinary Still Reach / starter hull, disposable APPDATA, headless real-time engine, no public or player profile writes. This is test-only.

Run the test script in isolation with the Windows Godot console executable:

```powershell
$env:APPDATA = <disposable directory>
godot --headless --path . --max-fps 90 --script res://tests/inlet/test_retry_soak.gd -- --mute
```

Require native Rapier2D, no script/engine errors, and a RETRY SOAK receipt with failures=0 (do not rely on the exit code alone; ordinary Game shutdown returns zero). A raw Enter starts ordinary play. Each iteration sends raw W and Space, waits for actual physics, throws one salvage object via X and uses raw R; every fourth iteration first pauses via P. The oracle checks real crossing movement and throw, all old subtree instance IDs dead after two process frames and one physics frame, replacement native hull RID, and clean new crossing/crew state. Compare live bodies, joints, and total live nodes at equivalent settled frame phases after two warm-up cycles.

Observed 150 checks / 0 failures, 24 unique hull RIDs, six paused retries. Every sampled clean crossing has 71 nodes (21 rigid bodies, 20 joints); the global settled node count is exactly 85 across all 22 post-warmup snapshots, delta max 0. All old crossing subtree IDs were invalidated at every retry (sampled old subtree size: 73 including the thrown object). At sampled cycles 0/2/11/23 the engine reported 21 active 2D physics objects and object counts 1788/1788/1790/1790; Godot static bytes 35,212,469 / 35,212,597 / 35,214,341 / 35,219,697. These coarse snapshots are secondary, not a memory-leak verdict: no allocator/RSS slope or raw frame pacing was qualified. Scope is one ordinary route/hull, one throw per retry and the pause arm, not full hazard/rival/long-session coverage. No gameplay files changed.
