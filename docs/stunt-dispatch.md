# Unranked Stunt Dispatch

From any dock, press **F7** or click **Stunt Dispatch**. Controller: open the Field Guide with the top face button, then press **Start** for the board. Pick with the arrows or D-pad and launch with Enter or the bottom face button. The keyboard numbers **1–8** and the full cards (including the briefing text) also start the matching job. Use **Page Up / LB** for the previous page and **Page Down / RB** for the next; both wrap around. The two on-screen buttons provide the same actions. Returning to a visited page remembers its last selected card for the session; partial pages never launch a missing card.

The dispatch opens the actual existing native optional courses: Heroic, Fume Wing, Cape Reserve, Black Sluice, Outer Bar, Heavy Crew, Still Mooring and Crew Sling. Their brief tells you where to commit and how to recover. Back or the result **Board** button returns with the same job selected and the original dock/hull still underneath. Back again leaves the board. All existing direct shortcuts retain the original dock behavior.

A native DevRig controller run from the board fired Heroic's stock jet at tick **371**, hit the identified gull at **390**, banked a supported landing at **480**, and took both crew home at **922** ticks for **200**. The same loadout without the jet came home at **965** ticks without stunt credit. Each of the other seven board slots was checked at actual launch and exit, not replayed. Ranking data stayed byte-identical; no physics or scoring rules changed. The test uses synthetic normal input events, not a human playtest. To reproduce in a fresh profile, run `tests/inlet/test_stunt_dispatch.gd -- --isolated-stunt-dispatch`.

## All optional jobs in one board

Page one remains the original eight courses. Page two exposes the authored Cargo Recovery, Lee Tow, Underkeel, Deep Survey, Cinder Sample, Fume Relay and Fowl Intercept jobs directly, plus the four-crew sheltered Lee Drill. This is the same job-specific helm and scoring as their existing entry points, not a second physics variant. The drill starts at the existing loaded midway spawn; its full-route follow-up and retry remain available. Every page preserves the original dock and hull underneath and returns to the selected card. No ranked result from a board job is written to the record.

Native DevRig qualification, Godot 4.7 / Rapier2D 0.35.2: 29/29 isolated checks across both pages, page/column/row navigation, all eight new job entry and return paths, direct loaded drill retry, and unchanged record bytes. From the actual Cargo card, stock physical controls approached and attached the original native crate at tick 85, retaining its RID and joint. Only this short new-entry witness was driven; the established full routes were not replayed. CPU headless scripted input, not rendered or human gamepad qualification. The initial test reported nine ObjectDB exit instances; the final rerun exited cleanly. Reproduce in a fresh user profile with `tests/inlet/test_stunt_dispatch_expansion.gd -- --isolated-dispatch-expansion`.

## Double Flight — two airborne interceptions on one crossing

Launch **Heroic** from the board (or F5), then press **N** before driving, or **D-pad Right**. The result card also switches between the standard one-bank exhibition and the optional two-bank Double Flight. Retry keeps the selected exhibition; returning to the board or dock resets it to Single. The standard reserve-gull fallback remains unchanged.

Double Flight requires two *different* physical gulls, independent jet pulses, and a supported, braced forward landing after each hit. Bank the first at the familiar white/amber/blue marks. After the first bank, look ahead to the second white trim marker (2520) and amber jet marker (2610). After the second bow contact, bring the bow level with opposite trim (D / stick right), keep bracing, then drive both crew home. The second blue marker is a release reference, not a substitute for watching the live pitch. The same ordinary hull, crew, weather, jet cooldown and native contact rules apply; no teleport, forced stunt, adjusted physics, or fake finish marker. A contact made while too wet, or a missed/failed landing, leaves only partial credit. Two actual banks award a base of 200, doubled to 400 only if all crew reach HOME without a loss. Default Heroic still awards at most one bank; normal ranked Rescue records are untouched.

### WIP / native qualification — 2027-01-01 03:50 wake

Base `112e3f3f537097e4044efbd5a4f4e23988df163d`; all 34 retained production script/shader/scene/config raw Git blobs matched remote before edits. Headless DevRig, Godot 4.7 stable and Rapier2D 0.35.2, standard synthetic gamepad events from the ordinary dock. The second gull launches in a different sea/boat phase after the first jet. Blindly reusing the old reserve launch at 2530 missed; 2610 physically intercepted the second airborne gull but held nose-up too long, capsizing with both crew lost. At 2630 the two native contacts returned both aboard, but the second was wet and therefore cannot bank as a flight. Counter-trimming the actual 2610 airborne contact produced the genuine new route without changing the motion model.

Final **34/34** changed-contract checks in a fresh private profile:

- Two-flight: ignition t371, original gull ID 1 hit t390 (wet 0.0), supported bank t480; independent ignition t731, original gull ID 3 hit t750 (wet 0.01493), supported braced bank t817; both crew HOME t880, score 400. Same run, original hull RID and crew instance throughout. Native contact RIDs matched the observed target bodies, both airborne.
- Wet-control: ignition t738, second genuine hit t751 (wet 0.22059); both HOME t862 but no second bank, score 200, honest 1/2 result.
- Default Single: identical successful two-hit movement still returns HOME t880 with 200, never claims second credit.
- Keyboard and gamepad pre-flight toggle, mid-flight N refusal, retry with fresh hull and ledger, result-pad toggle, dock restoration, exact ranked record bytes.

Reproduce in a new user profile: `tests/inlet/test_heroic_double_flight.gd -- --isolated-double-flight`. Headless physics, no rendered screenshot, human-controller or full-CI claim. Next: visual readability of the relocated second diamonds/counter-trim cue at ordinary camera scale, when the shared capture lease is available.

## Dispatch navigation — 2027-01-01

The eighteen-job board now has distinct previous and next controls. The last
valid selection on each visited page is remembered independently in memory;
moving through the two-card final page no longer forgets the selected card on
the earlier pages. Mouse targets cover the full visible cards, and bare space
and the page counter remain inactive. Targets from a previous page retire immediately, before the next redraw, so a buffered second click cannot launch the wrong job. The dock and ranked record are unchanged.
No job, score, motion, solver, input while under way, or release artifact changed.

Focused test: `godot --headless --path . --script res://tests/inlet/test_dispatch_paging.gd -- --isolated-dispatch-paging` in a fresh profile. On
parent `639138c85141bd86e32d63c7a57261c700bda8d6`, this increment passed
24/24 actual scene UI contract checks under Godot 4.8 stable Linux with the
reference GodotPhysics2D engine selected in an isolated temporary override.
The checked-in Windows Rapier extension remained unchanged. The UI test drives
keyboard and synthetic mapped controller events, logical mouse coordinates at
480x270, actual selection/launch of Carrier Thread at tick zero, Back and
seeded record-byte retention. There is no native Rapier gameplay, rendered
window or Windows qualification in this increment. Existing game teardown
reported two ObjectDB instances on the first run; the final rerun exited cleanly.
