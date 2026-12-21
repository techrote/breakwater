# Outboard impact / gibs prototype

The animated burst follows a continuous swept probe at the outboard against live Rapier collision shapes. A strike needs a released rider, a powered motor with grip, and enough relative speed. The probe follows the part's previous/current transforms; it is a bounded chord approximation, not exact rotational continuous collision detection. It does not apply a force or change custody. Each rider can trigger once per crossing, and this separate event leaves the original loss reason, crew count, scoring and records untouched.

The presentation adds a short, capped burst of red flecks and irregular pixel gibs while the existing native ragdoll keeps tumbling. Cosmetic pieces are not physics bodies. Launch with --no-outboard-gibs to disable the burst without changing contact events. No water shading or browser work is part of this experiment.

The **OUTBOARD STRIKE** notice now marks the actual contact, which may come well after the initial loss of a rider. It appears with or without cosmetic gibs. It does not replace the original loss cause, hide the hazard countdown, or award any bonus in F5 Heroic Endangerment.

## Reproduce in the ordinary physics

Use the stock F5 Fowl Play exhibition, no Lab modes. Follow the white, amber and blue buoys for a jet swat as described in the Heroic guide. After banking, release Space when past the return area (x1800) and keep driving. The scripted witness naturally loses crew on a later hard landing. When that happens it holds reverse for 90 simulation ticks (1.5 s), then drives forward again. Timing may vary when driven by hand. The pinned run with no reverse command is the matched miss. Both use only normal controls; neither repositions a rider or declares a hit. On the recorded run the first loss is at tick 659 (boat x2424); the forward input resumes near x2616, and native contact occurs at tick 877. The original score remains 100 ×1 because neither rider is still held.

The Windows verifier checks real swept contact, miss, low relative speed, unpowered/seated/repeat-overlap rejection and capped cosmetic FX. It then compares the full fixed-input route with gibs on and off, verifies that the actual event and final result match, and verifies the matched miss. These are scripted paths; the hands-on qualification is still open.
