# Source and third-party notices

Breakwater preserves the local December 2026 inlet experiment developed alongside [CyberSand at 7f34f8d](https://github.com/techrote/cybersand/tree/7f34f8d926275ec1faac59af2bec31ccf77c2829) on codex/pixelboats-inlet20. The inlet scripts and tests were working-tree additions. The two vessel scripts came from that base. The standalone project adds its own startup scene, user profile, launcher and verification. Original code and art have no public license grant.

Godot Engine is obtained separately. See [Godot license and credits](https://godotengine.org/license/) before distributing an executable.

[Godot Rapier Physics](https://github.com/appsinacup/godot-rapier-physics) v0.35.2, MIT, copyright 2023 Fabrice Cipolla, Sp3ctralCat and Dragos Daian. See [license](addons/godot-rapier2d/LICENSE) and [third-party notices](addons/godot-rapier2d/THIRDPARTY.txt). Only the Windows x86-64 runtime is bundled and the extension descriptor is restricted to it.

The DLL includes the CyberSand cooperative deferred-BVH join backport for rapier2d 0.35.1, Apache-2.0, copyright 2020 Sébastien Crozet. See [patch](third_party/patches/rapier-0.35.1-cooperative-bvh-join.patch), [build lock](third_party/rapier-bvh-build.lock.json) and [upstream Windows build record](addons/godot-rapier2d/runtime-provenance.windows.json). The latter records the DLL's origins, including upstream CI paths and qualifications. Breakwater has separate tests.

Windows DLL SHA-256
8643a3178a1eb6ff66e298f4792d6b0db0811e0a7b5f6c4c277fc578b1bffd22
