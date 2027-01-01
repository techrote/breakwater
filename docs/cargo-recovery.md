# Still Reach: Cargo Recovery

**F3 Cargo** at the dock starts this stand-alone unranked job on the Still Reach sea with a Rescue Runner. It does not need Lab settings, a thrown projectile or a rocket. Press **R** to retry, or **Esc** to return to the dock and restore the old course and hull.

**Controller:** D-pad Down from the dock opens Cargo Recovery. Right/left triggers drive and brake; hold L3 for precision. The left face button (Xbox X) secures or unloads cargo instead of throwing while in either cargo job. Start pauses; bottom face retries from the result.

1. **Ctrl + W** to approach the amber crate at reduced throttle. Press **E** when SECURE appears. The crate can bounce off the bow if you push past it.
2. Carry it to the twin mint posts. Stay off the rocket and ease off **W** once the crate enters the berth. **Ctrl + S** brakes; **Space** braces.
3. When UNLOAD appears, release reverse and press **E**. The **crate**, not the bow, must stay in the berth. It drifts freely for a short settling window; the berth then secures the same body.

If the crate has not travelled far enough or is still tilted, the berth says what to fix instead of showing UNLOAD. The cue means the crate is ready at that instant, not that it will necessarily stay settled after release.

Going quickly through the boom is faster, but throwing away that speed is part of the job. You can overshoot with the crate still hooked, or dump it so fast it skips out of the berth. Neither scores. The report distinguishes a missed berth, lost cargo, and never having picked it up.

## Native rules

- Cargo is one 9-mass Rapier RigidBody2D on its own collision bit (512), floating against the existing live wave. A breakaway elastic mooring holds it loosely until close-range, low-relative-speed pickup. The bow pin then transfers actual force/weight; nothing is teleported or re-created.
- One edge releases the pin, keeping the original body, mass, transform and velocity. Delivery requires the genuine crate RID to overlap the berthï¿½s native receiver and remain 18 subsequent physics ticks at acceptable depth, attitude and speed after meaningful carriage. The receiver is a non-blocking sensor, not a solid bumper. On success a real static dock pin keeps the crate in the berth; no snap to a replacement body.
- Other objects, crossing the checkpoint with the hull or keeping the crate pinned to the bow cannot pay out. The trial never writes campaign records or medals. Standard 18-course Rescue, Y/T Outer Bar, and O Survey are unchanged.
- Keep this optional first #17 slice distinct from a future interception mission and Heroic Endangerment. Actual steering feel still needs hands-on play; automation uses real input and normal spawn, not seeded positions.

## Verification

`Breakwater.ps1 -Verify` includes raw Game input success, early release, fast in-berth release, pass-through still attached, no pickup, retry and isolated record cases. The original crate must stay in the receiver under real physics; a separate rigid body that overlaps it and a geometrically valid release with sensing disabled both fail to earn credit. On a candidate with Godot 4.7 and Rapier2D v0.35.2, also test the same short drive in a clean visible renderer and examine dock targets and scoring placement.

## Optional Lee Tow

After a successful Cargo Recovery, press **N**, **D-pad Right**, or the **Lee Tow** result button to take the exposed follow-up contract. Retry still repeats Cargo Recovery. The tougher job remains unranked and Back returns to the dock selection you started from. Keyboard **F12** at the dock also opens Lee Tow directly.

A separate unranked Still Reach contract, with the Rescue Runner and two crew.
The same crate travels more than 450 world pixels under tow, across a wave
group bracketed by amber flags. The HUD warns before the first flag; ease off there and use Ctrl
precision across the exposed water. If the crate leaves the water and slams
back in too hard, the actual native tow joint parts before the berth. A quiet
band follows the second flag; start braking **before** the taller mint posts.

Inside the lee receiver, use **E** when UNLOAD appears. Sealed freight can settle
on either broad face, but not on an edge. The same freed crate and native
receiver still have to meet the 18-tick settlement rule. F3 keeps the shorter
original contract, including its upright crate tolerance. Nothing about the
campaign, saved records or other side-mode bindings changes.

The raw-input test approaches normally from the dock, compares precision and
full-throttle over the same exposed group, and checks an early dump plus a
second precision start. This demonstrates game behavior, not a human
playthrough or a claim that every timing is safe.

## Recover a parted Lee Tow

A hard crate re-entry can break the original native pin while the same crate
keeps floating. Ease off, match the crate's speed, and bring the bow back
within pickup range. When the crate marker turns mint and **USE SPARE** appears,
press **E** (or the left face button). You get one spare. A second hard re-entry,
leaving the floating crate behind at the breakwater, or running out of time
ends the attempt. Deliberately unloading early is not a line break and does
not give you a spare-line pickup. Recovering the crate doesn't reset the
distance already towed or waive the receiver's settle requirement.

On DevRig with ordinary keyboard inputs from the dock, the precision tow
delivered at tick 447. Full power through the exposed group caused the same
crate's real water re-entry to part the line, around 128 units/s into the
surface. Matching speed and attaching the spare saved that crate: both crew
aboard, 18-tick receiver settle, tick 390 headless and 389 in rendered Godot
Compatibility. Driving on without retrieving it failed at the breakwater;
early manual release still failed. That makes the faster, riskier recovery
possible without making it the only way to deliver. These are scripted
native inputs, not human controller or performance results.

## Re-hook a skimming crate at the lee berth

Lee Tow now gives you one real chance to catch the crate after a rushed release **inside** the native receiver, once you have already towed it the full distance. If custody never starts and the crate drifts, match its speed, bring the original bow tow point near it, and press **E** or the controller's left face button once **REHOOK** appears. The dashed line shows your tow point relative to the real crate. Bring that same crate back between the posts, release slowly and let it settle for the normal 18 ticks. No teleport, no free payout and no reset to the haul distance. The outside wash is finite; driving away still loses the crate. Early drops remain unrecoverable. This is separate from the spare for a wave-parted tow.

From the ordinary dock on native DevRig Rapier, the clean stock line delivered at tick **447**. The unchanged approach released at **441** near the back of the berth at **93.53** units/s, well above the **37** custody limit. Matching speed re-hooked the original crate at **455** near **x827.16**, reversed back into the berth, and delivered at **670**. Continuing straight after the exact same release lost cargo at **520**. All three kept both riders; ranked save bytes were identical. Reproduce with `tests/inlet/test_lee_berth_rehook.gd -- --isolated-cargo-profile` and a fresh profile. These are scripted normal controls, not a human playtest.


## Lee Tow: return for an overshot crate

The existing bow pickup still works. In the exposed F12 Lee Tow job, if
the crate slips astern, brake and reverse to match it instead of
restarting. Follow the amber stern cross, hold brace, then press E
(controller's cargo action) when the cross turns mint and the stern-hitch
cue appears. The same relative-speed and distance limits apply at the
actual stern hitch. Ease back into forward power and tow through the
swell, then slow the trailing crate between the mint berth posts before
unloading. Charging past without returning will not secure anything.

The hitch joins the original native crate to the running boat; it
does not reposition the crate or turn the pass into a pickup. The ordinary
Cargo job remains bow-only. From the normal dock a native input witness
reversed into the stern hitch at tick 584 (hull vx −42.14), towed that
crate about 476 pixels, and finished at tick 1027 with both crew and
18 ticks of actual berth custody. The matching held-forward miss made no
pickup. These are scripted normal controls, not a human play claim.
