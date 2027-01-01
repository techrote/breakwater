# Carrier Thread (Stunt Dispatch, unranked)

From the dock open the Stunt Dispatch board, page down twice, then select the
second card (right or 2). This uses the ordinary Rescue Runner and the existing
Null Channel terrain, two live carrier threats and rescue physics.

Purple triangular poles mark the beginning of each suggested brace-release
corridor; blue diamonds mark its end. The trial repeats the guidance on the HUD
and counts actual tractor engagement edges. A clean trial requires HOME with
both original crew never lost, both scheduled carriers encountered and still
operational, and at most one tractor engagement. Destroying one of the carriers
cannot substitute for threading their beams. The marks suggest an ordinary
full-throttle line, not a force field or guarantee; adjust for your own approach.
The trial remains playable after budget failure so getting home still matters.

Retry returns to the same trial, while Back restores the previous dock and
board. The campaign route, medals, records and optional ranked Null Thread bonus
are unchanged. No native physics, hazard or route data is modified.

## Isolated verification

Run the changed-contract test with a fresh user profile:
`godot --headless --path . --script res://tests/inlet/test_null_trial.gd -- --isolated-carrier-thread`.
The test uses ordinary pad throttle/brace events and dock keyboard navigation;
it drives the suggested route, a full-brace negative and a no-brace negative.

### Native CPU witness — 2027-01-01

Exact draft parent `30e16e42caa2b614669d8c2ec237611e1c74d351`.
CloudPC isolated Godot 4.7 stable (5b4e0cb0f), native Rapier2D 0.35.2
Linux counterpart to the retained Windows addon. The recorded build commit,
source tree and source-input list are identical, and build-record differences are
platform, artifacts, compiler and engine binary. Linux addon SHA-256
`e2be5d38669582939730dc03492c5df9ca200ce93d5d3c489d55d6aa5954fc6e`.
The checked-in Windows DLL is unchanged
(`8643a3178a1eb6ff66e298f4792d6b0db0811e0a7b5f6c4c277fc578b1bffd22`).
The local Linux binding was only used for verification, not introduced into
the draft.

**18/18** changed trial checks passed. Normal full-throttle pad input:
- Following brace-release cues: HOME at tick 1266, both aboard, no losses,
  one real lock, original carrier IDs 0 and 3 encountered, neither disabled,
  no throws or boosts. Both cue states were encountered. THREAD CLEARED.
- Holding brace throughout: HOME at tick 1268, both aboard, two actual locks;
  LOCK BUDGET EXCEEDED.
- Never bracing: HOME at tick 1145, one aboard, first loss tick 238 (hard
  landing), zero locks; CREW NOT INTACT. All three campaigns had zero stars,
  record-ineligible and exact seeded ranked record bytes unchanged.
- Retry and return to the original dock and board verified.

Older dispatch navigation fixture brought up to date for three pages; 31/31
assertions, including its short original cargo-coupling witness, passed. Its
existing multi-job scene lifecycle leaves seven ObjectDB exit instances on
Linux; no such warning in the Carrier Thread test. The previous Bell fixture
has a narrow change in its page-navigation assertion only; its unchanged route
arms were not replayed. This is headless native Linux qualification, not a
Windows evaluator, graphical capture, human-controller, or full release claim.
