# Stunt Dispatch: deliberate re-arm on retry — 2027-01-01 13:50 UTC

Base: draft #21 `d22c6a19708a7f4c93dbda50d21e04e003d716b7`. The project/scene and 32 GDScript/shader blobs matched exact base bytes before edits.

A dispatched stunt that is retried with still-held helm controls previously departed immediately under the old throttle. The fresh hull now waits for ordinary keyboard/selected pad throttle, steer, brace and jet controls to return to neutral before it will accept a new commitment. During the wait the normal zero-input native boat step continues; no movement, throw, cargo command or jet is passed through, and stale control latches/cruise are cleared. HUD presents "RETRY / RELEASE HELM CONTROLS" then "NEUTRAL FIRST / THEN DRIVE". Pause, Back, and another retry are still available. A neutral retry has no added hold; ranked/course behavior and initial board launch remain unchanged. No hydrodynamics, hull parameters, job, rank, score or saved settings changes.

## Actual focused qualification

Native DevRig Godot 4.7 stable official 5b4e0cb0f; Rapier2D v0.35.2 reports active RapierPhysicsServer2D; headless fixed-60. Actual raw keyboard events and synthetic controller trigger events enter normal handlers, not direct pose/velocity or scripted stunt outcome overrides. Empty isolated profile seeded with a ranked record.

- Matched original source: 3/4 checks; stock Bell Trial physically underway; new hull immediately launched while old controls held, at tick 12, no actual burn. Log SHA256 `8a95914673bea95d97d78713c932a2fed0cc6ed3b6256e73d23ccbe07b4a8805`.
- Candidate: 15/15. Old held throttle + brace + jet cannot depart (tick 0, no boost, both crew), nor can partial release. Neutral keeps docked until new input. Deliberate one-shot rising-cue flight in fresh native hull: ignition at tick 370, dry airtime and supported upright return at tick 438, HOME at tick 982, 2/2 crew, no prior loss, BELL TRIAL CLEARED, zero stars/record eligibility. Exact seeded ranked bytes unchanged. Synthetic pad held-trigger retry similarly stays at tick 0 until neutral, then fresh input departs. Back restores previous course/boat and dispatch board; ordinary ranked held-throttle retry still launches. Log SHA256 `f631a6e9a27149bf8247f5ea53e1e511f76cad353ed25ba8493a557067a58df5`.

The source-level HUD design is exercised through its live state only; rendered readability and physical-controller use are not qualified. No portable release/RC3/live profile changes.