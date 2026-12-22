# Controller Back in information and pause screens

On a controller, B closes the Dock field guide and returns a paused race
to the Dock. Active race B remains unused, and plain Dock B never quits.
Results B is unchanged. Controller prompts reflect these actions while
keyboard and mouse mappings remain unchanged.

Native headless DevRig test: 12 raw synthetic controller-input checks,
including repeat/hold and unaffected inputs. The prior implementation
failed the Back behavior. This is not physical-controller or graphical
validation. Tested without touching persistent profiles.
