# Unranked Stunt Dispatch

From any dock, press **F7** or click **Stunt Dispatch**. Controller: open the Field Guide with the top face button, then press **Start** for the board. Pick with the arrows or D-pad and launch with Enter or the bottom face button. The keyboard numbers **1–8** and the cards also start the matching job.

The dispatch opens the actual existing native optional courses: Heroic, Fume Wing, Cape Reserve, Black Sluice, Outer Bar, Heavy Crew, Still Mooring and Crew Sling. Their brief tells you where to commit and how to recover. Back or the result **Board** button returns with the same job selected and the original dock/hull still underneath. Back again leaves the board. All existing direct shortcuts retain the original dock behavior.

A native DevRig controller run from the board fired Heroic's stock jet at tick **371**, hit the identified gull at **390**, banked a supported landing at **480**, and took both crew home at **922** ticks for **200**. The same loadout without the jet came home at **965** ticks without stunt credit. Each of the other seven board slots was checked at actual launch and exit, not replayed. Ranking data stayed byte-identical; no physics or scoring rules changed. The test uses synthetic normal input events, not a human playtest. To reproduce in a fresh profile, run `tests/inlet/test_stunt_dispatch.gd -- --isolated-stunt-dispatch`.
