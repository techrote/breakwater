# Cape Reserve: recover the rider who actually went overboard

At the Black Cape dock, select **Cape Reserve / One Burn**. Both robots begin strapped in. The clean air-beacon line and the slower surface-float line still work. If a real landing or encounter throws an intact rider, the mint marker now follows that original floating vest. Ease off, back up if you pass it, and hold **Brace** close to the marker. Once slung, keep the load steady and bring it across the finish. A broken or missed rider does not count. The result distinguishes a tow from two seated crew and does not grant a ranked result or a standard Reserve clear.

For a reproducible drill: take the Cape jet at about x=1420. Apply right trim through the landing, then ease back and brace as soon as the rider is thrown. Normal driving is the preferred line; the point of the recovery is to save a bad landing without restarting. **Still Reach / Crew Sling** still offers the simpler staged practice.

Native input reproduction: `tests/inlet/test_cape_live_sling.gd`, in a disposable Godot profile with `-- --isolated-cape-reserve`. Starting from the dock, the under-braced jet landing released one rider at tick 444. The same vest was secured at tick 460; the hull reached home with one seated and one in tow (tick 1432 headless, 1437 in the first rendered run). Driving on from the same landing with no pickup finished at tick 1068 with **Crew Short**. No rider or hull was moved by the test driver. The disposable ranked record fixture was unchanged.
## Reading the recovery

The Cape and Still Reach sling overlays now say whether the vest is ahead or astern, distinguish water contact from an overly fast approach, and display the actual brace progress beside the rider and in the HUD. The tow bar tracks line extension between slack and the parting distance, not a force measurement. Ease off as it approaches amber. These cues do not brake, steer, or change the pickup window.

The DevRig Compatibility/GTX 1650 SUPER game ran the same real-input dock-to-finish recovery: overboard 444, original vest secured 460, home 1437, and the no-pickup line still ended Crew Short at 1068. Inspected the pickup and tow frames at normal camera scale. The headless Rapier run returned at 1432. These are scripted pad controls, not a human or keyboard-only recovery proof.
