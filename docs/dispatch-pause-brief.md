# Dispatch pause reminder

Base c3499d9bb70d5c7a044a06ce499d88d5d4353f32.

A paused dispatched job now shows its current card title, intent and recovery instruction above ordinary helm controls. Uses actual active job classification, not selected/previous card. Double Flight and Stern Sling have specific titles. Existing resume/dock/retry/FX buttons remain; nondispatch overlay retains old geometry. No new progression, ranking, options, physics or save behavior.

Native Godot 4.7 / Rapier2D 0.35.2 isolated DevRig CPU headless: 14/14. Underkeel ordinary board dispatch and ordinary helm moved native hull, paused at tick 60 / (164.993,234.3307), exact current text, new action target hit locations, 60 physics frames no transit time/hull movement, resume advances, dock clears. Deep Survey actual board dispatch has its own title. Normal nondispatch pause has no brief and retains original action targets. Ranked seed bytes identical. Variant labels source-grounded, not independently traversed; no rendered or human play claim.
