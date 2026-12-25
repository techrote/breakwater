# Lost Mooring: Amber Reef

Course 12 keeps its usual finish, hulls, two crew, and no hostile actors.
The reef now concentrates real travelling crests around the amber flag,
followed by a quieter band near the mint flag. The flags are navigation marks,
not colliders, timers, scripted damage, or scoring gates. The image and the
boat read the same wave surface.

Approach braced, ease off before the amber flag, and read the boat's contact
with the water. The conservative line retains precision throttle into the lee.
An earlier return to power late in the reef is an alternative to explore once
trim and wave motion look settled. Holding full throttle from the approach
can throw a rider even while braced. No jet is required.

Lost Mooring personal bests and split references use a new
â€˜_amber_reef_v2â€™ key; pre-reef records remain stored, but aren't compared
against this course revision. Course medals and all other course record keys
retain their existing semantics. F3 Cargo and F12 Lee Tow do not use this sea.

The isolated raw-input fixture starts from the normal ranked dock, logs
the ordinary helm keys and native outcome, and seeds its own pre-reef test
records. It does not represent hands-on owner play or qualify every wave phase.


On the tested Inlet Runner departure, continuous precision through the reef
held both crew to HOME at tick 1838. Returning to full power around x1670
rather than the x1800 lee marker held both and arrived at tick 1799 (39 ticks
faster). Holding full power without easing off, even while braced, lost one
rider to native long airtime at x1603/t632: HOME was only a partial recovery
and not a personal best. A second conservative launch held both crew as well.

Both baseline lines miss the unchanged 28-second par. The current draft now
has a three-star line at the same par, without any gameplay changes.

## Three-star line: save the jet for the lee

With the Inlet Runner, drive braced the whole way. Use precision from about
x1260 to x1670 (after the worst crest, but before the mint lee marker). Wait
until past the mint marker at x1800 and another short boat length or two
(x1880 in the replay), then tap/hold the stern jet in short bursts. The replay
held each burst for 15 physics ticks, 90 ticks between burst starts. In this
test, there was no jet ignition on the reef itself.

| Boat | No jet | Jets after the reef only | Jets before and after |
| --- | --- | --- | --- |
| Inlet Runner | 29.98 s, 2/2, two stars | 27.15 s, 2/2, three stars | 16.62 s, 1/2, ineligible |
| Rescue Runner | 17.98 s, 2/2, three stars | 15.93 s, 2/2, three stars | 11.78 s, 2/2, three stars |

The no-jet and late-jet arms had identical per-tick position, velocity, angle
and crew readbacks up to the first eligible late-jet point for each hull. The
Inlet Runner's four late ignitions were x1885, 2270, 2719 and 3131. The
Rescue Runner's no-jet result is the simplest proven alternative. The much
quicker early-jet Inlet Runner lost a rider to a hard landing; a fast arrival
alone is not a clear route or a valid personal best.

Reproduce with `tests/inlet/test_amber_reef_par.gd` on a fresh isolated
Godot profile and pass `-- --isolated-reef-par`. The six runs use ordinary
ranked-origin keyboard events, stock hulls and untouched tide, finish and
record rules. This is a scripted native headless result, not a human
playthrough, physical-gamepad test, or a new RC3 build.
