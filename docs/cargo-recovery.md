# Still Reach: Cargo Recovery

**F3 Cargo** at the dock starts this stand-alone unranked job on the Still Reach sea with a Rescue Runner. It does not need Lab settings, a thrown projectile or a rocket. Press **R** to retry, or **Esc** to return to the dock and restore the old course and hull.

1. **Ctrl + W** to approach the amber crate at reduced throttle. Press **E** when SECURE appears. The crate can bounce off the bow if you push past it.
2. Carry it to the twin mint posts. Stay off the rocket and ease off **W** once the crate enters the berth. **Ctrl + S** brakes; **Space** braces.
3. When UNLOAD appears, release reverse and press **E**. The **crate**, not the bow, must stay in the berth. It drifts freely for a short settling window; the berth then secures the same body.

Going quickly through the boom is faster, but throwing away that speed is part of the job. You can overshoot with the crate still hooked, or dump it so fast it skips out of the berth. Neither scores. The report distinguishes a missed berth, lost cargo, and never having picked it up.

## Native rules

- Cargo is one 9-mass Rapier RigidBody2D on its own collision bit (512), floating against the existing live wave. A breakaway elastic mooring holds it loosely until close-range, low-relative-speed pickup. The bow pin then transfers actual force/weight; nothing is teleported or re-created.
- One edge releases the pin, keeping the original body, mass, transform and velocity. Delivery requires the genuine crate RID to overlap the berth’s native receiver and remain 18 subsequent physics ticks at acceptable depth, attitude and speed after meaningful carriage. The receiver is a non-blocking sensor, not a solid bumper. On success a real static dock pin keeps the crate in the berth; no snap to a replacement body.
- Other objects, crossing the checkpoint with the hull or keeping the crate pinned to the bow cannot pay out. The trial never writes campaign records or medals. Standard 18-course Rescue, Y/T Outer Bar, and O Survey are unchanged.
- Keep this optional first #17 slice distinct from a future interception mission and Heroic Endangerment. Actual steering feel still needs hands-on play; automation uses real input and normal spawn, not seeded positions.

## Verification

`Breakwater.ps1 -Verify` includes raw Game input success, early release, fast in-berth release, pass-through still attached, no pickup, retry and isolated record cases. The original crate must stay in the receiver under real physics; a separate rigid body that overlaps it and a geometrically valid release with sensing disabled both fail to earn credit. On a candidate with Godot 4.7 and Rapier2D v0.35.2, also test the same short drive in a clean visible renderer and examine dock targets and scoring placement.
