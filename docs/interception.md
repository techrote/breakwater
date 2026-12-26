# Fowl Interception

**F4 FOWL at the dock** starts an unranked challenge on the ordinary Fowl Play launch. The stock shark and the original Rapier gull are both present.

1. Hold **W + Space** for power and bracing.
2. At the **white** buoy (x1160), hold **A** to pitch the bow up. At the **amber** buoy (x1250), tap **Shift** without releasing **A**, **W**, or **Space**.
3. At the **blue** buoy (x1330), let go of **A**. Stay powered and braced through contact and the landing.

**Controller:** press **View / Select** at the dock. Hold **RT** and
brace with **LB**, use left stick left for nose-up trim, and tap **RB**
for the jet. With swapped shoulders, these brace and jet buttons switch
places and the launch cue names the configured jet button. At the blue
buoy, center the stick. On results, **A** retries and **B** returns to
the previous dock selection.

Those are aiming cues, not switches: the jet follows the hull and the gull must actually collide with its bow. An interception credits the designated native gull within 90 physics ticks of actual ignition. The original hull then has to be upright and supported, with both riders held, for 12 consecutive ticks and 12 pixels of forward travel before the exit. A pass under the gull, a collision without a recent burn, a bounce without sustained support, or loss of either rider cannot complete the job. It uses the same stock water, steering, boost and adversaries as Fowl Play. No Lab overrides, throws or cruise assists; ordinary records are untouched.

**R** retries; **Esc** or **Tab** at results returns to the previous dock selection. **Enter** also retries from results.

## Qualification

The shorter quarter-start trial was dropped: several raw routes swatted the gull but lost crew, and the existing analog fixture was not proof of normal Game controls. In the full launch, actual raw key input with the three landmarks scored a real gull hit and a supported return with both riders. The matched no-Shift run gives no contact credit. Scripted raw keys establish feasibility, not what the manoeuvre feels like by hand.

Use Godot 4.7 stable with the included Rapier2D v0.35.2. Run the game and its verifier without importing any player record file. The isolated Game checks seed ordinary records, confirm they remain byte-identical and exercise retries and sibling side jobs. With the renderer enabled, freeze out private desktop interaction and capture the actual framebuffer around warning, native contact and recovery.
