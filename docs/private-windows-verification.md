# Private Windows ZIP verification

From a source checkout with Python, verify the archive before extracting it:

    python tools/verify_private_windows.py "Breakwater-0.1.0-rc2.zip" --commit FULL_SOURCE_SHA --sha256 ZIP_SHA256

Take both values from the separately delivered build receipt. With no archive
checksum the command still checks internal consistency, but this is not proof
that the archive is the one the build producer delivered. A successful check
does not run the game or qualify it on a clean Windows machine.

The verifier checks the source and version, exact manifest inventory, all file
contents, and pinned Godot executables without extraction. It reports a nonzero
exit and a reason if the archive does not match.
