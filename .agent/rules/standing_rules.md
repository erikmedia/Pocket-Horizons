# Standing Rules & Skill Enforcement

1. **Read `docs/GDD_v2.md` Standing Rules before any non-trivial work.**
2. **Plan before building:** Present scope, files touched, tasks (with agent & model), risks, and verification steps. Wait for explicit approval before writing gameplay code, generating 3D assets, or exporting builds.
3. **Naming & Placement:**
   - Use `snake_case` everywhere.
   - Models use type prefixes (`ship_hansa_cog.glb`, `ship_collector_carrack.glb`, `isl_lisbon.glb`).
   - Goods icons are named `goods_<id>.png` matching `game/data/goods.csv`.
   - Keep `.blend` sources in `art_source/blender/` and exported `.glb` files in `game/assets/models/`. Never place `.blend` files inside `game/`.
   - Keep game data in `game/data/` CSV/JSON/`.tres` tables, not hard-coded in scripts.
4. **Save-safety:** IDs for ports, goods, ships, contracts, and regions are permanent. Never rename, reuse, or renumber IDs.
5. **Release gates:** Never bump versions, push to GitHub, or build an AAB without separate, explicit user approval for each action.
