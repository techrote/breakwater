# Outboard impact / gibs prototype

The animated burst follows a continuous swept probe at the outboard against live Rapier collision shapes. A strike needs a released rider, a powered motor with grip, and enough relative speed. The probe follows the part's previous/current transforms; it is a bounded chord approximation, not exact rotational continuous collision detection. It does not apply a force or change custody. Each rider can trigger once per crossing, and this separate event leaves the original loss reason, crew count, scoring and records untouched.

The presentation adds a short, capped burst of red flecks and irregular pixel gibs while the existing native ragdoll keeps tumbling. Cosmetic pieces are not physics bodies. Launch with --no-outboard-gibs to disable the burst without changing contact events. No water shading or browser work is part of this experiment.

Focused native fixture: real swept shape strike and reported contact point, near miss, stationary/slow, unpowered, seated, and repeat overlap checks. The presentation fixture checks deduplication, cap, expiry and Off. The original stock gull swat and practice/retry checks continue to pass. This checkpoint is not a hands-on game-route outboard wipeout; capture a real playthrough and verify readability before closing #13.

Heroic Endangerment is an optional later scoring idea, not implemented here. Preserve separate scoring from Rescue. The wave-to-dive bridge route is tracked separately as #14.
