# Breakwater: Physics Lab and mission direction

Breakwater is a physics-driven boat stunt game, not only a rescue game. The working order is to keep a complete and fair Rescue loop, then use the same hull, water and active opponents for different jobs. Good play can be careful, recklessly skilful or a spectacular failed attempt worth retrying. In each case the result should follow from what actually happened to the scene.

## Distinct ways to play

| Lane | What success means |
| --- | --- |
| Rescue | Bring the actual passengers home. A safe run counts; optional swats and violence are not score requirements. |
| Heroic Endangerment | Prototype a separately scored stunt/chaos mode. Give credit for demonstrated risk and clean recoveries. Try a double-score bonus for verified risk followed by everyone getting home. A loose-parts manifest is a gag, not Rescue custody. |
| Interception or stunt trial | Clear a timed route or outplay real moving opponents. A safe escort finish is not the objective. |
| Salvage or payload | Recover and deliver a genuine native load; line choice and arrival condition matter more than clock time alone. |
| Underkeel excursion | Dive, clear a physical submerged passage, and surface under control. Keep a rescue/bailout route. |

Prototype short playable witnesses before authoring a large second campaign. Test a distinct decision, a fair alternative, and readable failure for each. Roadmap: #7, #15 and #17.

## Physics Lab controls and isolation

At the dock, K toggles the original pitch limiter bypass; J removes the jet's normal refire/rearm gate once the last burn ends; L extends the held F burn up to 1.8 seconds; U unlocks the downward nozzle on G+F. F by itself retains the ordinary direction. Toggles are independent and start off on fresh launch. An attempt started with any override is marked UNRANKED for its lifetime; it may not write bests, comparison splits, campaign medals or future stunt records. Changing dock choices affects the next run only.

The stock 0.24-second rocket may light in the air when charged and continues on its own timer. Stock limits remain on. There is no new water solver, graphics overhaul, Salva or Web work. The new downward nozzle is a Lab-only experiment; it is not a submarine physics model. Roadmap: #2 and #16.

## Underwater investigation

Start with matched stock versus one override at a time. Try a wave-fed approach, then a purposeful submerged corridor and natural recovery. A fully submerged hull requires the highest point of its actual hull polygon below the local surface; hull-center depth and a wetness flag alone do not prove submergence. Log depth/duration, control input, exit speed and angle, crew state, and how controllable the recovery felt. Label seeded starts and automated runs separately from ordinary keyboard play.

Stock baseline (DevRig, Still Reach, Rescue Runner, start pose and velocity seeded once): six native trials across three nose-down angles, with and without boost. No fully submerged hull; the steep boosted case briefly put its center about 11 px below the water, recovered, and kept both crew. This is a baseline for those six entries, not proof that stock diving is impossible. Next build an intentional entry, submerged traverse and exit with natural inputs before committing to new buoyancy or a dive craft. Roadmap: #14 and #18.

## Acceptance and delivery

Each hourly pass should produce a tested playable improvement, not just a new fixture. Report the clean rescue, intended stunt and understandable failure that the changes enable; keep first Windows evaluator delivery independent from later experiments. Current and future checkpoints stay on the isolated preview branch until reviewed. No public deployment, merge or release by implication.

### First controlled Lab result

Pinned Godot 4.7 / Rapier 0.35.2, Still Reach, Rescue Runner; identical seeded +55-degree entry (center 5 px above the local surface, forward velocity 90 px/s), then scripted native controls, no ongoing transform forcing. Hold boost for the first 72 ticks and apply corrective trim from tick 20. In this matched run: stock and dive-only never fully submerged; dive plus duration fully submerged for 126 consecutive ticks (2.10 s), peaking at 96.3 px clearance above the highest hull point. Both riders were still held in all three cases. The combined run left full submersion but did not regain upright supported travel within four seconds (final pitch about 53 degrees). This proves a candidate descent, not a controllable excursion or reachable keyboard setup. Next make the exit work, then try an ordinary-input entry, a submerged gate and a matched stock/assist comparison.

The focused Lab suite passed 46 native checks, including each switch separately and no PB, split or medal writes for modified attempts. A fresh clean attempt still qualifies. No real-world controls or hardware are implied by these arcade probes.

### Second Lab pass: recovery without another actuator

The matched Still Reach / Rescue Runner comparison used an identical seeded +55-degree entry, hull center 5 px above that tick's surface and 90 px/s forward speed. Only the initial setup was imposed. After that it used native simulated movement and the existing controls (dive + duration, no added recovery force). Hold and corrective-trim start are counted from ignition. Recovery here means the first tick with pitch within 15 degrees, visible emergence, and wet stern support. There is no required forward speed or sustained recovery window in this fixture. All successful examples retained both riders.

| Hold / begin bow-up trim (ticks) | Fully submerged ticks | Upright recovery tick |
| --- | ---: | ---: |
| Stock comparison | 0 | not an underwater run |
| 18 / 6 | 12 | 168 |
| 24 / 8 | 24 | 177 |
| 38 / 12 | 54 | 224 |
| 52 / 16 | 83 | 184 |
| 72 / 20 | 126 | 295 |

The previous 72-tick observation ended at 240, before it recovered. Two 30-tick timings did not recover within 360 ticks; this is nonmonotonic, not a recipe to hold the button as long as possible. Prefer 24 / 8 as the shallow witness and 52 / 16 as the deeper one. These are matched native fixtures, not results from the dock or proof that users can hit those timings manually. Full submersion means each scaled hull vertex is at least 1 game pixel below its local surface. No ranked or Lab rocket forces were changed. Next qualify ordinary input on the route with matched controls, some real forward underwater travel and a longer supported exit window, then decide whether a player-facing practice gate or another control is warranted.

### Ordinary-spawn witness

Still Reach, Rescue Runner, Dive (U) and Long Burn (L). Two deterministic analog-input replays now reach full submersion from the normal starting spawn without changing any actor position or velocity. With 60% power and bow-down input in the approach, a 45-tick entry gave 9 consecutive submerged ticks and first upright wet stern support 25 ticks after ignition. A 120-tick entry gave 12 submerged ticks and first upright support at tick 30. Both used 24 held dive ticks, correction from tick 8, and retained both riders. At intermediate timing (90 approach ticks) the tested inputs did not fully submerge. These are genuine movement from an ordinary spawn, but exact scripted values and feedback are not hand-played keyboard controls; no separate gate or full level has passed.

The matching stock-flags-off control never fully submerged. After rewet, the two ordinary-input successes sustained upright (within 15 degrees), stern-supported forward travel for 299 and 289 consecutive ticks, covering about 364 and 354 game pixels. The tracked regression requires at least 15 supported forward ticks and 20 pixels, not those exact trace values.
