# Physical salvage and driving controls

Owner direction on 21 December 2026. GitHub roadmap #7, control issue #19, physical opponents #3, jet #2 and accessible controls #9. Applies to the physical-throw preview, not the already-open earlier jet build.

| Control | Under way |
| --- | --- |
| W/S, A/D | Power/reverse, bow up/down |
| Shift | Stern jet, fresh press after READY; stock recharges on a timer even in air |
| G held + Shift | Downward jet when the U toggle is enabled in the unranked Physics Lab |
| Space | Hold to brace passengers |
| Ctrl | Hold precision throttle: 48% of the current power request, useful for slow approaches, pickup passes and lining up a throw |
| Left click | Aim and throw a salvage chunk toward the world cursor |
| X | Throw forward without snapping to a target |
| C | Toggle the closer camera |
| V | Hold to look astern; release returns to the ordinary look-ahead |
| F / Z | Cruise / careful cruise |
| F2 | Water effects, moved off V |
| P / R / Esc | Pause / Retry / return to dock |

The dock retains Enter to drive, F/G demonstrations, the existing buttons and practice/selection controls. Bare clicks at the dock do not throw. A deliberate first throw in manual play can start the clock. Menus, focus changes, pause and Retry should not convert held input into an accidental jet or throw. Existing demonstration and Lab record exclusions stay unchanged.

## Contact contract

A click releases a real bounded Rapier rigid body. Gravity, travel time and boat momentum affect where it goes. The boat and its own passengers are excluded from this object's collision masks. Only an observed live-enemy body contact at sufficient relative speed can disable that enemy; the old pulse path, target-assist and ray substitute are not part of player attack. A miss never disables anything. A contact already reported by Rapier is resolved before the rival acts on that tick, so a struck carrier cannot start another tractor pull after it is disabled. This does not undo effects of a previously accepted tick. Visible chunks are capped and expire; not a new physical or visible water solver. Preserve a clean no-throw passage and physical bow swats. Report an actual native hit/miss separately from a scripted route or a human playthrough.

## Using the jet twice

In ordinary play, the jet indicator reads BURNING, then shows the charge countdown. If the timer has finished while Shift is still held, it reads RELEASE SHIFT. Release it to see READY, then press again. Pause freezes both burn and recharge; Retry starts charged but does not spend the charge on a held key.

## Native route witness

On Fowl Play with the ordinary launch, the same scripted throttle, trim and brace reached a live shark without moving actors by test code. The forward and aimed native throws each hit; an otherwise matched higher-screen-coordinate aim missed and no throw produced no contact. Both riders remained aboard through the sample. This is an encounter witness, not a completed campaign leg or a hands-on judgement. The normal verifier also checks click and X dispatch separately.

The earlier pulse was an experimental comparison, not evidence for the new attack. Do not promote the new control scheme until normal play can read the arc and reach key controls without taking hands off steering. Continue ordinary small-window/input and feel review in #19.
