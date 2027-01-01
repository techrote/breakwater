# Black Sluice: abort a late dive without restarting

Start Black Sluice at the dock with **F9**. If you take the late rocket plunge and aren't happy with the depth, back out rather than committing to the shut door. Keep **Space** held to brace, ease off forward throttle, and press **E** in range to call the surface lock. Brake with **S**, use a little reverse if you drift past the red stand-off marker, and wait for green before advancing. If you hold back until the lock closes again, wait for the recall cue and use the same lock button ([surface-window instructions](black-sluice.md#missed-surface-window-and-recovery)). On a standard pad the existing Lock Call face button and LT reverse do the same jobs; the recorded play-through used keyboard only.

The door stays physical and lifts on the usual timer; calling it neither stops nor teleports the hull. A late plunge followed by a slow, clear stand-off and a contact-free surface crossing is called out as **Late Dive / Surface Recovery** on the result card. This is separate from the clean jet-dive line and from an ordinary surface start. A shallow underpass can still arrive home without calling the lock; this change does not remove that existing outcome. The same two passengers need to reach home. Black Sluice stays unranked.

`tests/inlet/test_black_sluice_abort.gd` starts at the dock each time. It compares continuing the late dive against choosing the surface recovery and tries a second, later plunge. It observes the same native hull through the run and drives through the regular input path. It does not force door state or steer the boat outside that input path.


## Native runs

Matched late launch and plunge (x474 and x766): continuing with trim still came
home, but only as a shallow underpass (minimum clearance 11.996 with 12 required for
the clean underwater line). Backing out instead held 79 safe slow ticks before
the real door lifted and brought the same hull and both crew home in 28.23 s.
Its foremost point stayed at least 98.54 units clear while waiting.

A later dive at x834 also got home through the raised lock with both crew and no
contact, but passed just 25.54 units from the closed door before it lifted and
did not earn the controlled stand-off result. All three play receipts matched
on headless and rendered DevRig runs. The paused hold and open-lock crossing
were visually inspected at 640×360. No check of a physical gamepad or ranked
campaign run is claimed.
