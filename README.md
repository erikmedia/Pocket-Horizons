# Pocket Horizons: Sail & Trade

A cozy sandbox maritime trading and exploration sim built in **Godot 4** (Mobile renderer) with a claymorphism miniature diorama art style.

## Structure

- `docs/` — Game Design Document ([`docs/GDD_v2.md`](docs/GDD_v2.md)), economy tuning, and phase gate reports.
- `game/` — Godot 4 project root (`project.godot` lives here so `res://` only sees shippable files).
- `art_source/` — Blender `.blend` sources, `bpy` generators, icon renders, and AI concept art (not shipped).
- `tools/` — Economy simulator, export helpers, and data validators.
- `builds/` — Platform build outputs (gitignored).
- `release/` — Release notes, store listing assets, and pre-release checklists.

## Workflow

See [`AGENTS.md`](AGENTS.md) and [`production_plan.md`](production_plan.md) for standing rules, phase tracking, and build/review gates.
