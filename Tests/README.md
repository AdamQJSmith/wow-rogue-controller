# Development and release checks

From the repository root, use Python 3.12 and Lupa 2.8 in a virtual environment. Only contributors need these tools. The Lua 5.1 tests simulate the game without connecting to WoW.

```sh
python -m pip install lupa==2.8
python Tests/check.py
python tools/maps.py --check
python tools/package.py
```

- `Tests/check.py` exercises first install, protected positions, macro collisions, restoration, supplies, combat and hidden data. Pass `--installed "path/to/AddOns/AdamController"` to compare the manifest and loaded scripts byte for byte before running the same cases on a local copy.
- `Tests/field_cases.lua` uses one fresh client per `-- CASE`. Use `SECRET` for unavailable readings. Use `expect(unit, seconds)` to advance simulated time and check the highlighted slot. Use `expect(nil)` for a pause.
- `tools/maps.py` reads the shared slots and all three sets from `Layout.lua` through Lupa. Run it without `--check` after changing the layout. Inspect the diagrams and update the short examples in the README and quick guide.
- `tools/package.py` validates the map files, creates a reproducible `dist/AdamController.zip` from an explicit file list and tests an extracted copy. The ZIP must have a single top-level `AdamController` folder. Keep the asset name stable for the setup links.

## In-game checks for a new release

1. On a test Rogue with the English Gamepad UI enabled, record all three sets. Confirm preview leaves them unchanged. Install, compare the reported count with expected gaps and check all trigger layers.
2. Try each label style in the demo. Check the spell locations on a physical pad. Verify set switching and the plain face buttons. Log out and back in to check persistence.
3. Check an interrupt, a fleeing target and a target change when possible. Review one PvE and one PvP fight separately. Save any useful trace lines before a reload.
4. Move one spell by hand. Confirm refresh leaves the change alone. Check previous and original snapshots, stance override and manual macros. Automated tests cannot validate actual hardware, client restrictions or damage output.
