# Chromeside (Godot 4.8, GDScript, Forward+)

Read `notes/HANDOFF.md` before changing anything. Game rules are in `notes/DESIGN.md`.

- Smoke test after every change (commands in the handoff). It must print `TOUR OK` with no `SCRIPT ERROR`.
- City props go through `kit.put` / `kit.box` in `scripts/city_kit.gd`, not one node each. Run `tests/walk.gd` after adding solid things, `tests/rooms.gd` after changing an interior.
- Keep rules in `scripts/state.gd` and `scripts/venues.gd`, free of scene code where possible.
- Districts: add blocks and landmarks in `scripts/districts.gd`; keep building the core first and in the same order, because saves name its doors. Run `tests/districts.tscn`.
- Scripts reference each other with `preload`, not `class_name`.
