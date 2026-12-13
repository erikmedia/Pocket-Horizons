# Pocket Horizons: Sail & Trade — Game Design Document v2.0 — Launch Scope

*File: `GDD_v2.md` (v2.0 — Launch Scope). Revision of GDD v1 after a design review. v1's 24-ship / 100-item / 8-region design is kept as the post-launch roadmap. This document defines the **launch scope**, production architecture, and AI/procedural asset generation prompts.*

## Standing Rules (Apply to Every Task, in Planning and Building)

These rules override any prompt in this document and are enforced at the start of every agent session via `AGENTS.md` and `.agent/rules/`.

1. **Matt Pocock and Ponytail skills:** Use them wherever they apply, in the plan and in the build. Matt Pocock examples: `grill-me`/`grilling` to stress-test a plan, `to-spec` and `to-tickets` to break it down, `wayfinder` for large plans, `tdd` and `implement` to build, `diagnosing-bugs` for failures, `code-review` for the phase reviews.
2. **UI UX Pro Max skills:** Use them wherever they apply, in the plan and in the build (scenes, portrait phone and landscape tablet layouts, tap targets, readability, accessibility).
3. **Plan first:** Always present a detailed implementation plan and wait for explicit approval before building. The plan states scope, files touched, tasks with agent and model, risks, and how each task will be verified. Nothing is built, generated or exported until the plan is approved.
4. **Separate approvals for release actions:** Ask for an explicit yes before each of these, one at a time, never together and never silently: (a) bumping the version code or number, (b) pushing to GitHub, (c) building an AAB. A yes for one is not a yes for another, and does not carry over to the next release. Every version bump needs a release note of up to 500 characters (the Google Play limit), shown with the request and saved to `release/notes/<version>.md`.
5. **`production_plan.md`:** Always maintain it at the repo root: every phase, the tasks in each phase, the agent that does each task, its model, and its status. Update it when the plan changes, when a task starts or finishes, and at the end of each phase. Default model: Sonnet 5.5 or the latest available version.
6. **Lower models where they fit:** Use a lower model (for example Haiku 5.5) for research, lookups and mechanical tasks when it is the better fit. Record the choice in `production_plan.md`.
7. **Two code review passes, at the end of each phase only (not per task):**
   * **Pass 1:** Scrutinize the code to ensure it does what it should.
   * **Pass 2 (a separate agent):** Scrutinize Pass 1's findings, find additional issues, and verify Pass 1's fixes are correct.
   Save both to `docs/gate_reports/phase_<n>_review.md`.
8. **Parallel agents:** Run independent tasks as parallel agents wherever possible to finish sooner. Work serially only when tasks depend on each other or share one resource (one Blender MCP session, one Godot project file, one test device).
9. **Be concise:** Short, direct answers with no fluff. Lead with the result or the decision needed.

## 1. Summary

* **Genre:** Cozy sandbox maritime trading and exploration sim
* **Platform:** Android first (soft launch, then global), iOS later
* **Engine:** Godot 4, **Mobile renderer**
* **Visual style:** Claymorphism miniature diorama, tilted 2.5D camera
* **Audience:** Ages 13+ (target rating 9+/12+), outside Apple Kids and Google Play Families. A neutral age screen runs on first launch.
* **Business model:** Free-to-play with opt-in rewarded ads and ship-only IAP. No forced ads, energy timers or currency packs.
* **Framing:** A stylized fantasy inspired by the 16th-century Age of Sail, on real-world miniature geography. The slave trade, ivory, forced-labor mining and colonial framing are omitted. An "About This World" note appears in the store listing and main menu.

## 2. Launch Scope

| Area | Launch content |
| :--- | :--- |
| Regions | Europe (Mediterranean + North Sea), Ottoman/Arabia/Persia, India & Southeast Asia, East Asia (sub-tagged `east_asia_china` and `east_asia_japan` for taboo rules) |
| Ports | 25 at initial launch / closed-testing start (Mediterranean open, marked "Unvisited" until docked), +25 mid-closed-testing (50 total), +30 post-closed-testing (80 total), plus 4 neutral Provision Waystations |
| Ships | 12 base + 4 Collector variants |
| Trade goods | 50 (~12–13 per region: staples, regional exports, port specialties) |
| Hidden discoveries | 12–15 (natural wonders, shipwrecks, 1 Smuggler Cove) |
| Captain Ranks | 8 |
| Held back | Africa and the Americas, behind misty clay cloud walls. They are built into the full world coordinate space (storing Fog-of-War as sparse coordinate chunks and snapping ship coordinates to open water on `save_version` migration), so expansions lift the fog without breaking saves. |

**Launch ships (12):** Balsa, Hansa Cog, Dhow, Light Galley\*, Caravela Latina, Chebec\*, Brigantine, Pinnace, Nao, Junk, Carrack, Venetian Galeass\* (\* rowing). The Treasure Galleon is held back as a post-launch endgame update.

**Collector variants (4):** One per tier, each a distinct clay model with the same stat package over its earnable base: +15% Cargo Hold, +10% Speed, +20% Fog-of-War reveal radius. *(Proposed in Section 12.)*

## 3. Core Loop

1. **Plan and provision:** Check the Port Cravings banner and the Forbidden ($0) row. Buy goods and top up Food and Water.
2. **Chart and sail:** Tap a port to auto-plot a route. Wind and oars set speed.
3. **Discover:** Clear fog, dock at new ports, find hidden spots.
4. **Sell and reinvest:** Sell across multiple ports, invest in ports, upgrade ships, build the Home Port.

## 4. Time, Stakes and Modes

* **Clock:** 1 in-game day = 15 real seconds at 1×. Free 2× and 4× fast-forward. Ships sail at 4–8.5 knots (about 144 nm per day at 6 knots).
* **Leg length:** Port-to-port hops take ~20 s to 4 min at 1×. Constantinople to Nagasaki (~7 stops) takes ~23 min at 1×, or ~5 min 45 s at 4×.
* **Pause-on-leave:** Closing or backgrounding the app pauses everything and autosaves mid-voyage. All recovery timers (market recovery, Cravings re-rolls) run on in-game days only. There are no real-time countdowns or energy gates.
* **Setbacks (storm wreck, sinking, out of supplies):** The player is towed to the nearest discovered port, pays a scaled fee and loses part of the cargo and provisions. There is no soft-lock.
* **Cozy Mode (default):** Hitting 0 gold with one ship grants a Harbor Guild bailout and a starter Balsa.
* **Classic Mode:** Hitting 0 gold with one ship ends **that save slot only**. Purchased Collector ships and Grand Atlas stickers persist account-wide. Classic saves carry a mode flag and compete on a separate leaderboard.
* **Naval Encounters:** A New Game toggle (On / Peaceful).
  * ~25% chance on open-ocean voyages, rarer near home. Enemy strength scales with fleet size.
  * Broadside / Ram / Evade shifts win probability. Hull HP, Cannons and Figureheads matter.
  * Win: gold and Fame. Loss: the standard setback. An Auto-Resolve button always picks the best-odds formation.

## 5. Fleet Rules

* Start with 1 ship, up to a 4-ship convoy. Cargo is pooled into one inventory.
* **Sail:** +35% in tailwind, 100% in crosswind, 20–40% in calm or headwind.
* **Oar:** Steady 80% base speed regardless of wind, +10% from tailwind, +25% rations, +20% storm damage on open ocean.
* **Upgrades:** 4 slots (Hull, Sails/Oars, Cargo Hold, Figurehead/Cannons), Lv. 1–5. Details are as in v1.
* **Crew and provisions:** One Crew Pool per ship, hired at taverns for a flat gold fee. Daily consumption = crew × days (+25% for oar ships). A color-coded "days of supply" gauge shows status. Above 20% supply the "Happy" buff applies (+5% speed, +10% repair efficiency). Consumption is calibrated so cross-world trips need 1–2 waystation resupplies.

## 6. Economy

**Price:** `Final Price = Base Price × Regional Multiplier × Market Index`

* **Selling:** The price compounds down by `0.97` per 10 crates sold, with a hard floor at **40% of base**. The floor is reached at ~300 crates, so large ships (Nao 320+, Carrack 450) are meant to split cargo across ports.
* **Buying:** Scarcity raises the price (v1: +2% per 10 crates).
* **Recovery:** Indices drift 1% per in-game day back toward 100%.
* **Port Cravings:** Each port re-rolls 3 Craving Goods (+25% to +50% bonus) every few in-game days.
* **Regional multipliers:** Home 0.7–0.9×, cross-region luxury 1.8–3.5×.
* **Progression targets:** Tier 2 at ~30 min, Tier 3 at ~3 h, Tier 4 at ~10 h, 4-ship convoy and core upgrades at ~25–30 h. Each ship tier costs ~8–10× the profit of a typical voyage with the previous tier's ship.
* **Late-game gold sinks:** Port Star Ratings (5 per port), Home Port upgrades, cosmetics.

### $0 / Prohibited Goods (launch rules)

Stylized and gameplay-driven, not strictly historical.

| Region / Sub-Tag | $0 items |
| :--- | :--- |
| Ottoman, Arabia & Persia | All alcohol (`Table Wine`, `Brandy`) |
| Europe | `Common Glass Beads`, `Ship Biscuit` (basic rations) |
| India & SEA | `Wool Cloth` (heavy woolens) |
| China (`east_asia_china`) | `Wool Cloth` (raw wool), `Table Wine` |
| Japan (`east_asia_japan`) | `Classical Sculptures` (foreign luxury art; replaces v1's firearms ban, a 1630s Sakoku rule) |

One hidden **Smuggler Cove** on a single route at launch proves the black-market mechanic.

## 7. Guild Contracts, Home Port and Progression

* **Guild Contracts:** 3–5 per port, max 3 active. Soft expiry in in-game days with no penalty. Rewards are gold plus Guild Reputation (unlocks higher tiers and cosmetics). An optional "Express" bonus rewards fast delivery.
* **Home Port:** Chosen at game start from Lisbon (default), Seville or Venice. Three buildings, 3 levels each.
  * Warehouse: capped storage for contract staging, isolated from market speculation.
  * Drydock: free repairs at home and lower towing fees everywhere.
  * Monuments: cosmetic only, give Fame, earnable in play (no IAP).
* **Exploration and Fame:** First visits, Atlas stickers and large profits grant Fame. Fame unlocks rank-gated shipyard tiers, contract tiers and cosmetics. The Cartographer sells directional rumor hints for gold.
* **Grand Atlas:** Account-wide sticker collection.
* **Tutorial:** A skippable micro-loop under 60 s in Lisbon: buy a local good, top up provisions, sail a ~15–20 s hop to Seville, sell. It awards the first Atlas sticker and unlocks the Shipyard, Contracts and the Cravings banner.

## 8. Monetization

**Rewarded ads** (about 1 offer per voyage, ~5 per day, tuned in soft launch):

* +25% Sailing/Oar speed for 5 real minutes (one buff at a time, paused when backgrounded)
* Next-Trade +25% Sell Price or -25% Buy Price (whole trade, no crate cap, does not stack with a Cravings bonus on the same good)
* Contract Reroll (one port board)
* Instant Sea Repair (waives the fee)

**IAP (Collector ships only):** 4 Collector variants (~$2.99–$4.99 each) and a ~$9.99 bundle of all four. Nothing else is sold: no skins, passes, ad-removal, currency packs or paywalls. Rewarded ads provide boosts only.

**Leaderboards** (Game Center / Play Games Services): Grand Atlas Completion %, Guild Contracts Completed, Total Distance Sailed. Each is split into **All Ships** and **Earned Ships Only**, with a separate **Classic Mode** board. Price-buffed trades are excluded from profit metrics. Best Single Trade Profit is local only (Captain's Log). Safeguards: platform score caps, signed saves, and plausibility checks that flag edited saves as local-only.

## 9. Tech and Art

* **Renderer:** Godot 4 **Mobile**. Per the Godot docs, SDFGI and SSAO are Forward+ only, so v1's "built-in SSAO/SDFGI" lighting plan is dropped.
* **Lighting:** Baked lightmaps on static diorama islands and ports. Ships use a custom clay shader (Fresnel rim, procedural micro-noise normal, baked vertex-color AO).
* **Target hardware:** ~2020 mid-range Android, 4 GB RAM.
* **3D pipeline:** Procedural Blender scripts (Blender MCP) plus CC0 kits where helpful, exported as .glb. **Triangle budgets per ship tier:** Tier 1 ~2,000, Tier 2 ~3,500, Tier 3 ~4,500, Tier 4 ~6,000 (Section 13). **Phase 1 gate:** prototype 3 hulls (Hansa Cog, Light Galley, Junk) and pass four checks (64 px silhouette readability, seamless oar loop, per-tier triangle ceiling, stable 60 FPS on target Android hardware) before generating all 16.
* **Icons:** All 50 goods rendered in Blender with one locked clay camera (256×256 transparent PNG), avoiding CC BY attribution.
* **AI-assisted art:** Google Flow is limited to port banners, loading screens and store promo art, and is declared in store metadata.
* **Localization:** English at launch, with Godot translation tables wired from day one.

## 10. Roadmap (~30 weeks solo, 5 phases of ~6 weeks)

1. Clay-look prototype and ship gate; tap-to-sail with wind/oar modifiers
2. Economy simulation and core trade loop
3. Content: ports, goods, ships, contracts, Home Port
4. Systems and polish: encounters, ads, IAP, leaderboards, audio, UI
5. Android Closed Testing → soft launch (Canada or Philippines) → global Android → iOS (needs a Mac, iOS test device and Apple Developer account)

**Soft-launch gates:** Continue to global launch at D1 ≥ 35%, D7 ≥ 10%, and about 20% of daily users watching a rewarded ad. If both retention bars are missed after two tuning passes, stop adding content and rework the loop. If a third pass still misses, shelve the project.

**Scope cut ladder:** The core stays: trade loop, Market Index economy, wind/oar sailing, clay look and local autosave. If the schedule slips, cut in this order: leaderboards and cloud saves → naval encounters → Collector IAP ships → Smuggler Cove → Home Port Monuments → Drydock and Warehouse → trim 12 ships to 8 (keep Light Galley and Venetian Galeass to preserve the oar-vs-sail identity).

## 11. Project Folder Structure

The repo root holds everything. The Godot project lives in `game/` so that `res://` only sees shippable files. Blender sources, builds and release material stay outside it and never bloat the exported app.

```text
pocket-horizons/
├── README.md
├── AGENTS.md                     # workspace instructions pointing agents at the Standing Rules in docs/GDD_v2.md
├── .agent/
│   └── rules/                    # modular agent workflow and skill enforcement rules
├── production_plan.md            # phases, tasks, agent and model per task, status
├── .gitignore                    # builds/, .godot/, *.blend1, keystores, art_source/_export_tests/
├── .gitattributes                # Git LFS: *.blend, *.glb, *.png, *.ogg, *.wav
│
├── docs/
│   ├── GDD_v2.md                 # this document (earlier versions in docs/archive/)
│   ├── economy/                  # tuning sheets, simulation results
│   ├── gate_reports/             # Phase 1 gate and other pass/fail reports
│   └── archive/                  # GDD_v1.md and superseded docs
│
├── game/                         # Godot 4 project root (project.godot lives here)
│   ├── project.godot
│   ├── export_presets.cfg
│   ├── addons/
│   ├── assets/
│   │   ├── models/
│   │   │   ├── ships/
│   │   │   │   ├── base/         # 12 launch ships, one .glb each
│   │   │   │   └── collector/    # 4 Collector variants
│   │   │   ├── world/            # diorama islands, harbors, cloud walls, waystations
│   │   │   └── props/            # lighthouses, monuments, buildings
│   │   ├── textures/             # clay materials, noise normals, baked lightmaps
│   │   │   ├── banners/          # approved port header banners
│   │   │   └── loading/          # approved loading and title screens
│   │   ├── icons/
│   │   │   ├── goods/            # 50 trade good icons, 256x256 PNG
│   │   │   ├── ui/               # buttons, badges, rank and map icons
│   │   │   └── app/              # app icon and adaptive-icon layers
│   │   ├── shaders/              # clay shader, fog/cloud, water, wind ribbons
│   │   ├── audio/
│   │   │   ├── music/
│   │   │   └── sfx/
│   │   └── fonts/
│   ├── scenes/
│   │   ├── world/                # ocean map, ports, diorama hub
│   │   ├── ships/
│   │   ├── ui/                   # market, shipyard, tavern, ledger, atlas
│   │   ├── main/                 # boot, menu, age screen, About This World
│   │   └── dev/                  # test scenes (e.g. phase1_perf_test.tscn), not shipped
│   ├── scripts/
│   │   ├── core/                 # game state, save/load, autosave, clock
│   │   ├── economy/              # market index, saturation curve, cravings
│   │   ├── sailing/              # pathfinding, wind, oars, provisions
│   │   ├── systems/              # contracts, encounters, ranks, home port
│   │   ├── services/             # ads, IAP, leaderboards, cloud saves
│   │   └── ui/
│   ├── data/                     # game data tables (CSV/JSON/.tres)
│   │   ├── goods.csv
│   │   ├── ports.csv
│   │   ├── ships.csv
│   │   ├── contracts.csv
│   │   └── taboos.csv            # $0 rules per region
│   ├── content/                  # post-launch content packs (see below)
│   │   ├── _registry.json        # list of installed packs and load order
│   │   └── <pack_id>/            # e.g. africa/, americas/, treasure_galleon/
│   │       ├── pack.json         # manifest: id, version, requires, unlocks
│   │       ├── data/             # goods.csv, ports.csv, ships.csv, contracts.csv rows
│   │       ├── models/           # ships/, world/, props/
│   │       ├── icons/            # goods icons for this pack
│   │       ├── scenes/
│   │       └── localization/
│   ├── localization/             # translation tables (English at launch)
│   └── tests/
│
├── art_source/                   # NOT shipped; the source of truth for art
│   ├── blender/
│   │   ├── ships/                # .blend sources
│   │   ├── world/
│   │   ├── packs/<pack_id>/      # Blender sources for each post-launch pack
│   │   └── icons_scene.blend     # locked clay studio camera for icon renders
│   ├── scripts/                  # bpy generators, batch export and render scripts
│   ├── icon_renders/             # raw render output; checkpoints/ holds contact sheets
│   ├── _export_tests/            # throwaway glTF exporter self-test output (gitignored)
│   └── ai_concept/               # raw Flow output, always saved first, with prompt .txt files
│       ├── banners/
│       ├── loading/
│       └── store/
│
├── tools/                        # economy simulator, export helpers, validators
│
├── builds/                       # gitignored build output
│   ├── android/
│   │   └── <version>/            # e.g. 0.3.0/  .aab, .apk, mapping files
│   └── ios/
│       └── <version>/
│
└── release/
    ├── notes/
    │   ├── CHANGELOG.md          # running changelog
    │   └── <version>.md          # per-release notes, e.g. 0.3.0.md
    ├── store/
    │   ├── listing/              # store text, About This World note
    │   ├── screenshots/
    │   ├── feature_graphic/
    │   └── video/                # short clay-diorama clips
    └── checklists/               # pre-release, Closed Testing, compliance
```

**Placement rules**

* **3D assets:** Edit in `art_source/blender/`, export `.glb` with a script, and place it in `game/assets/models/` by category. Never edit a `.glb` by hand. Never put `.blend` files in `game/`.
* **Naming:** `snake_case` everywhere, with a type prefix for models (`ship_hansa_cog.glb`, `ship_collector_carrack.glb`, `isl_lisbon.glb`) and goods icons named by item ID (`goods_silk.png`).
* **Game data:** Ships, goods, ports, contracts and taboos live in `game/data/` tables, not hard-coded in scripts. This makes balance changes and the post-launch expansions data-only edits.
* **Builds:** Everything goes in `builds/<platform>/<version>/` with the version matching the Godot export version and the release notes filename. Builds are never committed.
* **Release notes:** One `release/notes/<version>.md` per release, plus a running `CHANGELOG.md`. Closed Testing and store release notes are written here first and pasted into the console.
* **Secrets:** The Android keystore, signing keys and ad/IAP credentials are never in the repo. Store them in a password manager or an encrypted location outside the project, and keep only a placeholder note in `release/checklists/`.
* **Large files:** Track binary assets with Git LFS, or keep `art_source/` in a separate repo if size becomes a problem.

### Post-Launch Content (new ports, ships, goods, regions)

Launch content lives in the core `game/assets/`, `game/scenes/` and `game/data/` paths. **Every update after launch ships as a self-contained content pack** under `game/content/<pack_id>/`, mirroring the same layout. A drop is therefore mostly new files plus new rows, not edits to existing code.

**Planned packs (from the v1 roadmap)**

| Pack ID | Adds |
| :--- | :--- |
| `africa` | Africa region, lifts its cloud wall, new ports and goods, reworked without ivory or forced-labor framing |
| `americas` | Americas region, lifts its cloud wall, new ports and goods, reworked without colonial framing |
| `treasure_galleon` | Treasure Galleon endgame flagship |
| `ships_wave_2` | Remaining ships from the v1 roster (24 total) |
| `goods_wave_2` | Remaining goods toward the v1 catalog (~100 total) |
| `events_<season>` | Seasonal events: wind shifts, port festivals |

**How a pack is added**

1. **Source:** Author models in `art_source/blender/packs/<pack_id>/`, export `.glb` with the same script into `game/content/<pack_id>/models/`, and render icons with the locked icon camera into `.../icons/`.
2. **Data:** Add new rows in the pack's own `data/*.csv`. Ports reference an existing region ID, goods reference an origin region, and ships reference a shipyard tier. Nothing is hard-coded.
3. **Register:** List the pack in `content/_registry.json`. `pack.json` declares its version, dependencies and unlock rules (rank, shipyard tier, region unlock).
4. **Localize:** New strings go in the pack's `localization/` using namespaced keys (`africa.port.zanzibar`).
5. **Release:** Bump the app version, write `release/notes/<version>.md`, update `CHANGELOG.md`, build to `builds/<platform>/<version>/`, and run the pre-release checklist.

**Rules that protect existing saves**

* **IDs are permanent.** Never rename, reuse or renumber an ID for a port, good, ship, contract or region. Add new IDs only. Retire an entry by marking it deprecated, not deleting it.
* **Saves store IDs, not names or indices,** and every save carries a content version so older saves load cleanly.
* **Unknown content is safe.** If a save references a pack that isn't installed, the loader skips it instead of crashing.
* **World coordinates are fixed.** Africa and the Americas already have reserved space behind the cloud walls. A pack lifts the wall with a flag. It never moves existing ports or coastlines.
* **Economy changes are additive.** New goods get multipliers and `$0` rules in `taboos.csv`. Rebalancing existing goods goes through a tracked tuning sheet in `docs/economy/` and a changelog entry.
* **Leaderboards and Atlas totals** read their totals from the loaded packs, and a pack release doesn't reset any score. Atlas completion % rises as new stickers are added, which is intended and should be called out in the release notes.
* **Size:** Watch the app bundle as packs grow. If it approaches store limits, move heavy packs to on-demand delivery (Play Asset Delivery on Android) instead of the base build.

## 12. Content Lists: Launch vs Post-Launch

*Proposed from the v1 catalog and the v2 decisions. ★ = Signature Port Specialty, unlocked by investing in that port. Anything involving the slave trade, ivory, or forced-labor mining is excluded, and entries flagged ⚠ must be reworked or dropped before they ship.*

### A. Pre-Launch (Launch Build)

#### 1. Ships (12 base + 4 Collector)

| # | Ship | Tier | Type |
| :--- | :--- | :--- | :--- |
| 1 | Balsa | 1 | Sail |
| 2 | Hansa Cog | 1 | Sail |
| 3 | Dhow | 1 | Sail |
| 4 | Light Galley | 1 | **Oar** |
| 5 | Caravela Latina | 2 | Sail |
| 6 | Chebec | 2 | **Oar** |
| 7 | Brigantine | 3 | Sail |
| 8 | Pinnace | 3 | Sail |
| 9 | Nao | 3 | Sail |
| 10 | Junk | 3 | Sail |
| 11 | Carrack | 4 | Sail |
| 12 | Venetian Galeass | 4 | **Oar** |

**Collector variants (proposed, one per tier):** Pearl Dhow (Tier 1), Royal Caravela (Tier 2), Jade Junk (Tier 3), Golden Carrack (Tier 4). Each has the same +15% Hold / +10% Speed / +20% Reveal package.

#### 2. Ports (25 Launch + 25 Mid-Closed-Testing + 4 waystations)

**Initial Launch / Closed Testing Start (25 ports, Mediterranean open):**

| Region | Ports (★ specialty) |
| :--- | :--- |
| **Europe & Mediterranean (13)** | Lisbon (home), Seville (home), London, Barcelona ★ Toledo Steel Blades, Valencia ★ Saffron, Marseille, Genoa, Rome, Naples, Palermo, Valletta, Venice (home) ★ Venetian Glassware, Athens ★ Classical Sculptures |
| **Ottoman, Arabia & Persia (5)** | Constantinople, Smyrna, Beirut, Alexandria ★ Damascus Steel, Aden ★ Arabian Pearls |
| **India & SEA (4)** | Goa, Calicut, Colombo ★ Ceylon Sapphires, Malacca |
| **East Asia (3)** | Quanzhou ★ Imperial Brocade Silk, Macao ★ Blue-and-White Porcelain, Nagasaki ★ Urushi Lacquerware |

**Mid-Closed-Testing Wave (+25 ports → 50 total):**

| Region | Ports (★ specialty) |
| :--- | :--- |
| **Europe & North Sea / Med (6)** | Antwerp, Hamburg ★ Clockwork & Astrolabes, Porto, Ragusa, Rhodes, Candia |
| **Ottoman, Arabia & Persia (5)** | Famagusta, Jeddah, Muscat, Hormuz ★ Persian Carpets, Basra ★ Lapis Lazuli |
| **India & SEA (8)** | Diu ★ Kashmir Cashmere, Surat, Cochin, Madras, Pegu, Sunda Kelapa, Banda ★ Nutmeg & Mace, Ternate ★ Cloves |
| **East Asia (6)** | Ningbo, Hakata ★ Matcha Ceremonial Tea, Busan ★ Korean Celadon, Manila, Sakai, Hangzhou |

**Neutral Provision Waystations (4, no trading):** Madeira, St. Helena, Socotra, the Maldives.
**Launch Smuggler Cove (1, proposed):** A hidden Red Sea cove, supplying alcohol into the Arabian market where it is otherwise `$0`.

#### 3. Trade Goods (50)

| Region of origin | Goods |
| :--- | :--- |
| **Europe (13)** | Wheat, Dried Cod, Olive Oil, Table Wine, Brandy, Wool Cloth, Ship Biscuit (basic rations), Common Glass Beads, ★ Venetian Glassware, ★ Toledo Steel Blades, ★ Saffron, ★ Clockwork & Astrolabes, ★ Classical Sculptures |
| **Ottoman, Arabia & Persia (12)** | Dates, Pistachios, Sesame, Frankincense, Myrrh, Mocha Coffee Beans, Rosewater, Copper Ore, ★ Persian Carpets, ★ Damascus Steel, ★ Arabian Pearls, ★ Lapis Lazuli |
| **India & SEA (13)** | Basmati Rice, Raw Cotton, Teak Wood, Black Pepper, Cinnamon, Cardamom, Indigo Dye, Sandalwood, Cotton Calico, ★ Kashmir Cashmere, ★ Ceylon Sapphires, ★ Nutmeg & Mace, ★ Cloves |
| **East Asia (12)** | Green Tea, Raw Silk, Rice Wine (Sake), Bamboo Paper, Ginseng, Firecrackers, Inkstones, ★ Blue-and-White Porcelain, ★ Imperial Brocade Silk, ★ Urushi Lacquerware, ★ Matcha Ceremonial Tea, ★ Korean Celadon |

`$0` rules map onto this list: Table Wine and Brandy in Arabia; Common Glass Beads and Ship Biscuit in Europe; Wool Cloth in India & SEA and China; Table Wine in China; Classical Sculptures in Japan.

### B. Post-Launch (Free Content Packs)

#### 1. Ships (12 more, bringing the roster to 24 + Collector additions)

| Pack | Ships |
| :--- | :--- |
| `treasure_galleon` | Galleon / Frigate (Tier 5 headline flagship, "Treasure Galleon") |
| `ships_wave_2` | Fusta, Caravela Redonda, Tallette, Kansen, La Reale, Buss, Xebec, Atakebune, Panokseon, Maltese Galley, Full-Rigged Ship (unlockable Tekkousen variant) |

Tier 5 shipyards (Port Lv. 5) arrive with these packs. New Collector variants are optional later drops.

#### 2. Ports (+30 post-closed-testing → 80 total)

| Pack | Ports |
| :--- | :--- |
| `europe_expansion` (6) | Bordeaux, Dublin, Bergen, Danzig ★ Amber, Riga ★ Sturgeon Caviar, Algiers (second Smuggler Cove) |
| `africa` (12) | Tangier, Dakar, Cape Verde, Sierra Leone ★ Malagueta Pepper, Elmina, Mogadishu, Mombasa, Kilwa, Zanzibar ★ Civet Musk, Sofala, Toamasina, Table Bay |
| `americas` (12) | Havana ★ Havana Cigars, Santiago de Cuba, Santo Domingo, San Juan, Veracruz ★ Royal Cacao & Chocolate, Campeche, La Guaira ★ Vanilla Pods, Recife, Rio de Janeiro, Acapulco ★ Cochineal Crimson Dye, Callao, Valparaíso |

#### 3. Trade Goods (about 50 more, toward the v1 ~100)

| Pack | Goods |
| :--- | :--- |
| `goods_wave_2` | ★ Fine Broadcloth, ★ Vintage Sherry & Port, ★ Amber, ★ Sturgeon Caviar, ★ Gobelins Tapestry, ★ Herbal Elixir, ★ Wootz Ingots, ★ Sandalwood Chess Sets (replaces the ivory set), ★ Bird's Nest Delicacy, ★ Burmese Jadeite, plus more common goods (Hops, Ale & Beer, Honey, Beeswax, Flax, Linen, Figs, Almonds, Lemons, Raisins, Ginger, Star Anise, Camphor and others from v1) |
| `africa` | Yams, Millet, Palm Oil, Shea Butter, Salt Blocks, Ebony Wood, Copper Ingots, Hides, Ostrich Feathers, Gum Arabic, Aloe, ★ Civet Musk, ★ Malagueta Pepper, ★ Gold Dust ⚠, ★ Rough Diamonds ⚠, ★ Tanzanite & Rubies ⚠ |
| `americas` | Maize, Potatoes, Tomatoes, Peanuts, Cassava, Pine Timber, Fish Oil, Cane Sugar, Molasses, Spiced Rum, Raw Cacao, Mahogany Wood, Allspice, Chicle, ★ Havana Cigars & Tobacco, ★ Royal Cacao & Chocolate, ★ Vanilla Pods, ★ Cochineal Crimson Dye, ★ Colombian Emeralds ⚠ |

**Dropped from v1:** Ivory Tusks, Ivory Chess Sets, Tortoiseshell, Iwami Silver Bullion and Potosí Silver & Gold.

**⚠ Review before shipping:** Gold, silver, diamonds and gems (mining), Arguin, Cartagena and Panama (historically tied to the slave trade and colonial extraction) must be reframed as stylized, clearly fictional trade goods, or cut, to stay consistent with the "About This World" framing. Americas' regional `$0` rules (Raw Cane Sugar, Raw Tobacco, Raw Cacao) apply when that pack ships.

## 13. Agent Blender MCP Prompt Pack (3D Assets & Icons)

Run these prompts **in order** in your coding agent while connected to Blender via **Blender MCP** (enforced by `AGENTS.md` and `.agent/rules/`). All scripts save `.blend` masters in `art_source/blender/` and export `.glb` / `.png` outputs into `game/assets/` following the Section 11 naming rules. Every batch ends with a **checkpoint**: the agent stops, shows the render or report, and waits for approval before the next batch starts.

**Per-tier triangle budgets (hard ceilings, counted after modifiers, oars and props included):**

| Tier | Budget | Ships |
| :--- | :--- | :--- |
| 1 | ~2,000 tris | Balsa, Hansa Cog, Dhow, Light Galley |
| 2 | ~3,500 tris | Caravela Latina, Chebec |
| 3 | ~4,500 tris | Brigantine, Pinnace, Nao, Junk |
| 4 | ~6,000 tris | Carrack, Venetian Galeass |

Collector variants use the same ceiling as their base tier.

### Batch 1 — Shared Clay Material Library, Path Resolution & Export Verification

> **Prompt 1 (Copy & Paste into Agent):**
> "Connect to Blender via MCP and create a reusable Python module `art_source/scripts/clay_kit.py` that establishes the shared claymorphism art pipeline for *Pocket Horizons*:
> 0. **`PROJECT_ROOT` resolution (top of the file):** Define `PROJECT_ROOT` as a `pathlib.Path`. Use the `POCKET_HORIZONS_ROOT` environment variable if set. Otherwise walk upward from the directory of the saved `.blend` (`bpy.data.filepath`), or from `__file__` when available, until a folder containing both `art_source/` and `game/` is found. If nothing is found, raise a clear error. Build **every** path in this module and in every later script from `PROJECT_ROOT`; never depend on Blender's working directory or on relative paths.
> 1. **Clay Palette Materials (`Principled BSDF`):** Create matte clay materials (`Roughness = 0.78`, specular `0.25`, subtle subsurface weight `0.05`) for: `Clay_WoodDark`, `Clay_WoodWarm`, `Clay_WoodLight`, `Clay_SailCream`, `Clay_SailTerracotta`, `Clay_SailCrimson`, `Clay_SailTeal`, `Clay_GoldTrim`, `Clay_Jade`, `Clay_PearlWhite`, `Clay_StoneGrey`, `Clay_SandWarm`, `Clay_GrassOlive`, `Clay_RoofTerracotta`, `Clay_IronDark`, and `Clay_SnowCloud`. Set the specular input through a helper that uses `Specular IOR Level` when the installed Blender has it, and falls back to `Specular` otherwise, and logs which one it used.
> 2. **Vertex-Color Ambient Occlusion Baker:** Write `bake_clay_ao(obj)` that computes dirt/vertex-color ambient occlusion into a color attribute named `Col`, so Godot 4's Mobile clay shader gets soft contact shadows without heavy textures.
> 3. **Triangle budgets:** Define `TRI_BUDGET = {1: 2000, 2: 3500, 3: 4500, 4: 6000}`. Write `count_tris(obj_or_collection)` that counts triangles on the evaluated (post-modifier) meshes, and `verify_ship(obj_or_collection, tier)` that returns the count, the budget and PASS/FAIL.
> 4. **Subdivision & Bevel Helper:** Write `apply_clay_finish(obj, tier, subdiv_levels=None, solidify_thickness=0.0)` that gives sharp edges a soft, hand-molded polymer clay silhouette. It must pick the highest subdivision level that stays within the tier's `TRI_BUDGET`, and fall back to a Decimate modifier if even level 0 is over budget.
> 5. **Batch `.glb` Exporter:** Write `export_game_glb(collection_name, output_path)` that centers the root pivot at `(0, 0, 0)` waterline, applies scale/rotation, exports vertex colors, shape keys and animations, and writes clean `.glb` files. Detect the glTF exporter's vertex-color parameter for the installed Blender version (inspect `bpy.ops.export_scene.gltf.get_rna_type().properties`) instead of hard-coding its name.
> 6. **Self-test (run it before reporting):** Create a test cube with a clay material and baked AO, export it to `art_source/_export_tests/test_cube.glb`, parse the `.glb` JSON chunk, and assert that the mesh primitive has a `COLOR_0` attribute. Also assert that the Principled BSDF specular helper resolved. Print `bpy.app.version_string` and a PASS/FAIL table for: path resolution, specular input, `Col` attribute baked, `COLOR_0` present in `.glb`. Delete the test files afterwards. If anything FAILS, fix `clay_kit.py` and re-run the self-test. Do not move on until every check passes."

**Checkpoint 1:** The PASS/FAIL table must be all PASS, with the Blender version and the specular input name recorded in the report.

---

### Batch 2 — Phase 1 Gate: 3-Ship Silhouette, Animation & Performance Prototype

> **Prompt 2 (Copy & Paste into Agent):**
> "Using `art_source/scripts/clay_kit.py` via Blender MCP, run the **Phase 1 Art Gate**. Build 3 distinct prototype ships side-by-side (`X = -6, 0, +6`) in `art_source/blender/ships/phase1_gate.blend`, each facing `+Y` with the pivot at the waterline `Z = 0`, each with vertex AO and a 24-frame `SailBillow` shape key on every sail:
> 1. **`ship_hansa_cog` (Tier 1, ≤ 2,000 tris):** High-sided tubby clinker-style clay hull, raised squared stern castle, single stout central mast, wide square cream sail with a crimson cross emblem, and chunky wooden rudder.
> 2. **`ship_light_galley` (Tier 1 Oar, ≤ 2,000 tris, oars included):** Long, narrow low-profile clay hull with a pointed bronze ram bow, low lateen triangular sail, and 6 pairs of low-poly clay oars (`Oar_Port_01..06`, `Oar_Stbd_01..06`) keyframed in a 24-frame looping rowing stroke (`Action: RowLoop`).
> 3. **`ship_junk` (Tier 3, ≤ 4,500 tris):** High swept stern, flat-bowed hull with horizontal clay strakes, and 2 lug-rigged battened junk sails with visible bamboo ribs and terracotta-red clay cloth.
> Export all three to `game/assets/models/ships/base/`.
>
> Then run the **acceptance checks** and write the results to `docs/gate_reports/phase1_gate.md` with the images saved beside it:
> - **Check A — 64 px silhouette readability:** Render each ship as a flat black silhouette on white at 64×64 px from the game camera angle (`50°` pitch, `45°` yaw). Place the three side by side in one image (`phase1_silhouettes_64px.png`). Compute the pairwise silhouette overlap (IoU, after normalizing each silhouette's bounding box). **PASS** if every pair is below `0.70` **and** the three ships are visually distinguishable at a glance.
> - **Check B — Seamless oar loop:** For `RowLoop`, verify the pose at frame 1 equals the pose at frame 25 (every oar channel within `1e-4`), the action uses a cyclic F-curve modifier or matching end keys, and there is no pop when it wraps. Render a contact sheet of frames 1, 7, 13, 19, 25 (`phase1_rowloop_frames.png`). **PASS** if the loop is seamless and the 5 frames show a clear stroke.
> - **Check C — Per-tier triangle ceiling:** Use `verify_ship()` on each ship. **PASS** only if every ship is at or under its tier budget (Hansa Cog and Light Galley ≤ 2,000, Junk ≤ 4,500).
> - **Check D — 60 FPS on target hardware:** Build `game/scenes/dev/phase1_perf_test.tscn` (Godot 4, **Mobile** renderer) with 12 animated ship instances (4 of each prototype, oars and sails animating) on a simple ocean plane, plus a script that samples `Engine.get_frames_per_second()` once per frame for 60 seconds and writes `user://phase1_fps.csv`. Add an Android debug export preset. The agent cannot run this on a phone, so stop here and tell me how to install and run it on the reference device (a ~2020 mid-range Android phone with 4 GB RAM). When I paste back the CSV, compute average FPS and the 1% low. **PASS** if the average is ≥ 58 and the 1% low is ≥ 50.
>
> **Gate rule:** All four checks must PASS. If any fails, propose the smallest fix (simplify the hull, reduce oar geometry, merge meshes), apply it, and re-run only the failed checks. Do not start Batch 3 until the gate report says `PHASE 1 GATE: PASS`."

**Checkpoint 2:** `docs/gate_reports/phase1_gate.md` contains the four results and `PHASE 1 GATE: PASS`. This is the decision point for the Section 9 note: if ships still look samey or the budgets don't hold, consider commissioning the 12 ships instead of generating them.

---

### Batch 3 — Full 12 Base Launch Ships & 4 Collector Variants

Every ship in this batch: reads `clay_kit.py`, carries a `SailBillow` shape key, has vertex AO, is checked with `verify_ship()` against its tier budget, and is exported to the path shown. **After each batch, render a contact sheet of the ships made so far, save it to `art_source/icon_renders/checkpoints/<batch>_contact.png`, report each ship's triangle count against its budget, and stop for approval.**

> **Prompt 3A-1 — Balsa, Dhow, Caravela Latina (Copy & Paste into Agent):**
> "Using `clay_kit.py` via Blender MCP, generate these 3 launch ships in `art_source/blender/ships/base_fleet.blend` and export each `.glb` to `game/assets/models/ships/base/`:
> - **`ship_balsa` (Tier 1, ≤ 2,000 tris):** Simple bound-log clay raft with a small woven reed square sail and steering paddle.
> - **`ship_dhow` (Tier 1, ≤ 2,000 tris):** Sleek curved Arab hull with a long sweeping bow and a single large triangular lateen sail.
> - **`ship_caravela_latina` (Tier 2, ≤ 3,500 tris):** Agile Portuguese hull with raised poop deck and 2 angled lateen triangular sails.
> Save the checkpoint contact sheet as `batch_3a1_contact.png`, report the triangle counts, and wait for my approval."

> **Prompt 3A-2 — Chebec, Brigantine, Pinnace (Copy & Paste into Agent):**
> "Continue in `base_fleet.blend` with the same rules, exporting each `.glb` to `game/assets/models/ships/base/`:
> - **`ship_chebec` (Tier 2 Oar, ≤ 3,500 tris, oars included):** Fast Barbary-style narrow hull with 3 lateen sails and 5 pairs of keyframed rowing oars (`RowLoop`, seamless 24-frame loop).
> - **`ship_brigantine` (Tier 3, ≤ 4,500 tris):** Two-masted merchant vessel with a square-rigged foremast and fore-and-aft mainmast, and balanced cargo deck crates.
> - **`ship_pinnace` (Tier 3, ≤ 4,500 tris):** Sleek, fast reconnaissance/courier vessel with raked masts, jib headsail, and trim stern gallery.
> Save the checkpoint contact sheet (all 6 ships so far) as `batch_3a2_contact.png`, report the triangle counts, and wait for my approval."

> **Prompt 3A-3 — Nao, Carrack, Venetian Galeass (Copy & Paste into Agent):**
> "Continue in `base_fleet.blend` with the same rules, exporting each `.glb` to `game/assets/models/ships/base/`:
> - **`ship_nao` (Tier 3 Heavy, ≤ 4,500 tris):** Round-bellied ocean cargo carrier with high forecastle, towering stern castle, and 3 masts (square fore/main, lateen mizzen).
> - **`ship_carrack` (Tier 4 Heavy, ≤ 6,000 tris):** Massive 4-masted flagship merchantman with multi-tiered forecastle/sterncastle, crow's nests, and broad billowed square sails.
> - **`ship_venetian_galeass` (Tier 4 Oar, ≤ 6,000 tris, oars included):** Grand heavy merchant-galley hybrid with a broad hull, 3 lateen masts, decorative gilded bow, and 8 pairs of keyframed oars (`RowLoop`, seamless 24-frame loop).
> Save the checkpoint contact sheet (all 9 ships plus the 3 gate ships, so 12 total) as `batch_3a3_contact.png`, report the triangle counts, and wait for my approval."

> **Prompt 3B — 4 Collector Variant Ships (Copy & Paste into Agent):**
> "Using `clay_kit.py` via Blender MCP, create the 4 distinct Collector IAP ships in `art_source/blender/ships/collector_fleet.blend` and export each `.glb` to `game/assets/models/ships/collector/`. Each must have unique sculpted clay ornaments, not just a recolor, and must stay within the tier budget of its base ship (verify with `verify_ship()`):
> - **`ship_collector_pearl_dhow` (Tier 1, ≤ 2,000 tris):** Sculpted pearl-white and gold filigree bowsprit, pearl-white silk lateen sail with gold sun motif, and ornate stern lantern.
> - **`ship_collector_royal_caravela` (Tier 2, ≤ 3,500 tris):** Royal crimson-and-gold hull trim, twin billowing cream sails bearing a golden compass rose, and sculpted lion figurehead.
> - **`ship_collector_jade_junk` (Tier 3, ≤ 4,500 tris):** Lacquered dark-teak hull inlaid with `Clay_Jade` dragon-head bow, gilded stern pavilion, and imperial gold-trimmed battened sails.
> - **`ship_collector_golden_carrack` (Tier 4, ≤ 6,000 tris):** Gilded stern gallery balconies, sculpted sea-serpent figurehead, royal purple/gold heraldic sails, and brass astrolabe deck prop.
> Save the checkpoint contact sheet (each Collector ship next to its base ship) as `batch_3b_contact.png`, report the triangle counts, and wait for my approval."

---

### Batch 4 — Modular Diorama Islands, Ports, Waystations & Cloud Walls

> **Prompt 4 (Copy & Paste into Agent):**
> "Using `clay_kit.py` via Blender MCP, build a modular clay diorama environment kit in `art_source/blender/world/diorama_kit.blend` and export individual `.glb` files to `game/assets/models/world/` and `game/assets/models/props/`:
> 1. **Regional Port Harbor Prefabs (`world/`):** Create 4 distinct architectural harbor clusters (`port_style_europe.glb`, `port_style_ottoman.glb`, `port_style_india_sea.glb`, `port_style_east_asia.glb`) each sitting on a rounded clay peninsula base with a wooden pier, market stalls, and regional roofs (terracotta tiles, onion domes, stepped temple roofs, curved pagoda eaves).
> 2. **Neutral Waystation (`world/waystation_outpost.glb`):** A cozy miniature island cove with a stone dock, stacked supply barrels, freshwater well, and signal brazier.
> 3. **Home Port Buildings (`props/`):** Create 3 upgradeable building models (`prop_warehouse_lv1..3.glb`, `prop_drydock_lv1..3.glb`, `prop_monument_lv1..3.glb`) showing visible clay expansion from Lv. 1 to Lv. 3.
> 4. **Cloud Walls & Discoveries (`world/`):** Create fluffy, overlapping sculpted `Clay_SnowCloud` border banks (`cloud_wall_segment.glb`) to seal off Africa and the Americas, plus miniature shipwreck (`discovery_shipwreck.glb`), natural wonder volcano/arch (`discovery_wonder.glb`), and hidden cove (`discovery_smuggler_cove.glb`) props.
> Report the triangle count of each exported file, save a checkpoint contact sheet to `art_source/icon_renders/checkpoints/batch_4_contact.png`, and wait for my approval."

---

### Batch 5 — All 50 Trade Good Icons (`256×256` Studio Renders, 4 Regional Batches)

**Single source of truth:** `game/data/goods.csv`. Icon filenames are always `goods_<id>.png` where `<id>` is the `id` column. Never invent or rename an ID in an icon prompt.

**Goods IDs (seed for `goods.csv`):**

| Region | IDs |
| :--- | :--- |
| Europe (13) | `wheat`, `dried_cod`, `olive_oil`, `table_wine`, `brandy`, `wool_cloth`, `ship_biscuit`, `common_glass_beads`, `venetian_glassware`, `toledo_blades`, `saffron`, `clockwork_astrolabes`, `classical_sculptures` |
| Ottoman, Arabia & Persia (12) | `dates`, `pistachios`, `sesame`, `frankincense`, `myrrh`, `mocha_coffee_beans`, `rosewater`, `copper_ore`, `persian_carpets`, `damascus_steel`, `arabian_pearls`, `lapis_lazuli` |
| India & SEA (13) | `basmati_rice`, `raw_cotton`, `teak_wood`, `black_pepper`, `cinnamon`, `cardamom`, `indigo_dye`, `sandalwood`, `cotton_calico`, `kashmir_cashmere`, `ceylon_sapphires`, `nutmeg_mace`, `cloves` |
| East Asia (12) | `green_tea`, `raw_silk`, `rice_wine_sake`, `bamboo_paper`, `ginseng`, `firecrackers`, `inkstones`, `blue_white_porcelain`, `imperial_brocade_silk`, `urushi_lacquerware`, `matcha_ceremonial_tea`, `korean_celadon` |

> **Prompt 5-0 — Data File & Icon Studio (Copy & Paste into Agent):**
> "Using `clay_kit.py` via Blender MCP:
> 1. If `game/data/goods.csv` does not exist, create it from the Section 12 launch goods table with columns `id,name,origin_region,is_specialty,specialty_port,base_price`, using the IDs in the Goods IDs table above and leaving `base_price` empty (it is set later by the economy simulation). If it exists, do not overwrite it; instead report any IDs that differ from the table.
> 2. Create `art_source/scripts/icon_render.py` (all paths from `PROJECT_ROOT`) with `render_icon(obj, goods_id)` that renders to `game/assets/icons/goods/goods_<goods_id>.png`, refusing any ID not present in `goods.csv`; and `contact_sheet(ids, out_path)` that tiles the rendered icons into one labeled image (use Blender's image API, or Pillow if it is installed).
> 3. Set up `art_source/blender/icons_scene.blend` with a **locked** isometric-tilted studio camera (`35°` pitch, `45°` yaw), soft 3-point warm area lighting, and a transparent `RGBA` `256×256` PNG film. Save it and do not change the camera, lights or the clay material library in any later batch.
> Report the number of rows in `goods.csv` (expected: 50) and wait for my approval."

Each of the four batches below: reads `goods.csv` and checks that every ID listed exists in it and belongs to that region (stop and report any mismatch); procedurally sculpts one chunky, instantly readable clay miniature per good (1 per collection) using the locked `icons_scene.blend`; renders every item with identical framing via `render_icon()`; then builds a contact sheet at `art_source/icon_renders/checkpoints/icons_<batch>_contact.png`, and **stops for approval**.

> **Prompt 5A — Europe (13) (Copy & Paste into Agent):**
> "Render the 13 Europe goods: `wheat` (tied golden sheaf), `dried_cod` (salted fish bundle), `olive_oil` (terracotta amphora), `table_wine` (wooden cask with grape badge), `brandy` (oak barrel with amber bottle), `wool_cloth` (rolled cream textile bolt), `ship_biscuit` (crate of stamped hardtack), `common_glass_beads` (open pouch of colorful beads), `venetian_glassware` (ornate cobalt-and-gold goblet), `toledo_blades` (**stylized pair of crossed clay swords with rounded tips, bloodless, resting on a velvet cushion**), `saffron` (brass bowl piled with crimson threads), `clockwork_astrolabes` (golden brass astrolabe), `classical_sculptures` (miniature marble-clay bust). Follow the shared rules above."

> **Prompt 5B — Ottoman, Arabia & Persia (12) (Copy & Paste into Agent):**
> "Render the 12 Ottoman/Arabia/Persia goods: `dates` (woven basket of dark dates), `pistachios` (burlap sack of green nuts), `sesame` (clay jar of golden seeds), `frankincense` (gold censer with amber resin), `myrrh` (terracotta bowl of dark resin), `mocha_coffee_beans` (open burlap sack of roasted beans), `rosewater` (pink-tinted glass flask), `copper_ore` (chunky reddish-copper nuggets), `persian_carpets` (rolled patterned crimson/gold rug), `damascus_steel` (**stylized curved rippled-steel scimitar with a rounded tip, bloodless, displayed on a small stand**), `arabian_pearls` (open oyster shell with luminous pearl), `lapis_lazuli` (deep ultramarine stone blocks). Follow the shared rules above."

> **Prompt 5C — India & SEA (13) (Copy & Paste into Agent):**
> "Render the 13 India & SEA goods: `basmati_rice` (tied white grain sack), `raw_cotton` (fluffy white cotton bolls in basket), `teak_wood` (bound timber logs), `black_pepper` (wooden bowl of black peppercorns), `cinnamon` (tied bundle of rolled bark sticks), `cardamom` (bowl of green pods), `indigo_dye` (clay vat of deep blue pigment), `sandalwood` (carved fragrant wood blocks), `cotton_calico` (patterned floral cloth bolt), `kashmir_cashmere` (folded pastel shawl), `ceylon_sapphires` (faceted royal-blue gem cluster), `nutmeg_mace` (split nutmeg pods in bowl), `cloves` (terracotta dish of dark cloves). Follow the shared rules above."

> **Prompt 5D — East Asia (12) (Copy & Paste into Agent):**
> "Render the 12 East Asia goods: `green_tea` (wooden tea chest with green leaves), `raw_silk` (spools of shimmering cream silk thread), `rice_wine_sake` (ceramic sake jug and cup), `bamboo_paper` (rolled parchment scrolls tied with ribbon), `ginseng` (wooden box with sculpted ginseng root), `firecrackers` (bundle of red-and-gold paper tubes), `inkstones` (carved black slate inkstone with brush), `blue_white_porcelain` (ming-style blue-and-white clay vase), `imperial_brocade_silk` (gold-embroidered crimson silk roll), `urushi_lacquerware` (glossy red-and-black lacquered box), `matcha_ceremonial_tea` (ceramic bowl with bamboo whisk), `korean_celadon` (jade-green glazed crane vase). Follow the shared rules above. After approval, also build a final contact sheet of all 50 icons at `art_source/icon_renders/checkpoints/icons_all_50_contact.png`, and report that `game/assets/icons/goods/` contains exactly 50 files, one per row of `goods.csv`."

---

### Batch 6 — World Landmass Relief (Stylized Clay Continents)

> **Prompt 6 — World Landmass (Copy & Paste into Agent):**
> "Using `art_source/scripts/clay_kit.py` via Blender MCP, build the stylized miniature clay world landmass in `art_source/blender/world/world_landmass.blend` mapped to our `lat`/`lon` equirectangular world coordinate space (matching `game/data/ports.csv` and `game/content/*/data/ports.csv` so coastlines align with port coordinates, with open sea lanes through the Mediterranean, Red Sea, Persian Gulf, Malacca Strait, and East China Sea):
> 1. **`landmass_launch.glb` (`game/assets/models/world/`):** Sculpted, softly beveled polymer-clay continent reliefs for **Europe & Mediterranean**, **Arabia & Persia**, **India & Southeast Asia**, and **East Asia** (≤ 18,000 tris total). Use regional clay materials (`Clay_GrassOlive` for temperate Europe/Asia, `Clay_SandWarm` for Arabia/Persia, `Clay_StoneGrey` for mountain ridges) with baked vertex AO (`Col`). Do **not** include port buildings—ports are spawned dynamically in Godot from `ports.csv`.
> 2. **`landmass_africa.glb` (`game/content/africa/models/world/`):** Separate sculpted clay continent chunk for **Africa** (≤ 6,000 tris, matching `africa/data/ports.csv` coordinates, positioned behind the launch cloud wall).
> 3. **`landmass_americas.glb` (`game/content/americas/models/world/`):** Separate sculpted clay continent chunk for **the Americas** (≤ 8,000 tris, matching `americas/data/ports.csv` coordinates, positioned behind the launch cloud wall).
> Save `art_source/blender/world/landmass_projection.json` recording the exact `lat`/`lon` ↔ `(X, Z)` world-space scale and origin so Godot's map projection matches 1:1. Render a top-down checkpoint overview with port coordinate markers overlaid to `art_source/icon_renders/checkpoints/batch_6_landmass_contact.png`, report triangle counts for each `.glb`, and wait for my approval."

---

## 14. Google Flow Prompt Pack (2D Banners, Loading Screens & Store Art)

Google Flow is used strictly for **non-gameplay static illustrations** (port header banners, loading screens, and store promotional art) and declared in App Store / Google Play metadata.

### Flow UI Settings and Output Routing

**Aspect ratio is set in Flow's UI controls, not in the prompt text.** Do not add `--ar` or any other parameter flags to prompts.

| Asset | Flow aspect ratio setting | Raw output goes to (first) | Approved final goes to |
| :--- | :--- | :--- | :--- |
| Port header banners | 16:9 | `art_source/ai_concept/banners/` | `game/assets/textures/banners/` |
| Loading / title screens | 16:9 (and 9:16 if Flow offers it, for the portrait phone layout) | `art_source/ai_concept/loading/` | `game/assets/textures/loading/` |
| Feature Graphic | Widest available (16:9) | `art_source/ai_concept/store/` | `release/store/feature_graphic/` |
| App icon | 1:1 | `art_source/ai_concept/store/` | `game/assets/icons/app/` and `release/store/listing/` |

**Routing rules:** Every generation is saved raw to `art_source/ai_concept/` first, with the exact prompt text and the Flow settings saved next to it in a `.txt` file of the same name. Only approved images are then copied (and resized or cropped) into `game/` or `release/`. The **Feature Graphic** must be exactly `1024×500` (about 2.05:1), which is wider than 16:9, so generate at 16:9 and **crop wide** from the center, keeping the left third as clean title-logo space. Note that crops lose the top and bottom, so keep the main subject in the middle band of the image.

### Global Style Prefix (Prepend to Every Google Flow Prompt)
> **Style Anchor:** `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements`

### A. Regional Port Header Banners (4 Base Templates + Port Variations)
Generate wide scenic harbor headers for the Port UI banner (16:9 in Flow's UI; raw to `art_source/ai_concept/banners/`, approved finals to `game/assets/textures/banners/`):

1. **European Harbor (Lisbon / Seville / Venice):**
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Miniature clay European port city on sunlit coastal hills, terracotta clay rooftops, whitewashed walls, stone lighthouse, wooden merchant piers with tiny colorful cargo crates, caravel ships with billowing cream sails in turquoise clay harbor water.`
2. **Ottoman, Arabian & Persian Harbor (Constantinople / Hormuz / Aden):**
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Miniature clay Eastern Mediterranean and Arabian spice port, sculpted sandstone domes, bustling harbor bazaar with colorful fabric awnings, palm trees, brass lanterns, curved wooden dhow ships docked along stone quays.`
3. **India & Southeast Asian Harbor (Goa / Malacca / Ternate):**
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Miniature clay tropical spice-island harbor, lush emerald clay palm groves, terraced wooden port warehouses, piles of colorful spice sacks on docks, outrigger boats and merchant ships anchored in calm aquamarine water.`
4. **East Asian Harbor (Quanzhou / Nagasaki / Busan):**
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Miniature clay East Asian harbor nestled against misty green mountain cliffs, curved tiled pagoda roofs, red wooden harbor gate, stone lanterns, traditional battened-sail junk ships floating in peaceful jade-blue bay.`

### B. Loading Screen & Title Splash Art
Set 16:9 in Flow's UI (plus a 9:16 variant if offered). Raw to `art_source/ai_concept/loading/`, approved finals to `game/assets/textures/loading/`.

1. **Main Title & Loading Diorama:**
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Bird's-eye tilted diorama of a miniature clay globe ocean dotted with tiny colorful islands, a cute wooden merchant ship sailing along a dotted compass route toward a golden horizon, soft fluffy clay clouds around the edges, cozy inviting atmosphere.`
2. **Open-Ocean Voyage / Storm Loading Screen:**
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Miniature clay sailing ship bravely riding stylized sculpted ocean waves under dramatic warm sunset clouds, glowing brass lantern on the stern, playful miniature scale, warm and cozy adventure mood.`

### C. Google Play / App Store Promotional Art

1. **Feature Graphic (final `1024×500`):** Generate at 16:9 in Flow's UI, then crop wide to `1024×500`. Raw to `art_source/ai_concept/store/`, approved final to `release/store/feature_graphic/`.
   > `Tactile claymorphism miniature diorama illustration, handcrafted polymer clay textures, soft matte finish, subtle fingerprint-free sculpted bevels, warm golden-hour sunlight, tilt-shift depth of field, cozy 16th-century Age of Sail aesthetic, vibrant saturated palette, no text, no watermarks, no modern elements, Wide panoramic clay diorama showing four distinct miniature ports—Europe, Arabia, India, and East Asia—connected by turquoise sea lanes with tiny clay merchant ships carrying colorful crates, spices, and porcelain, clean open sky space on the left for title logo, main scene centered in the middle band of the image so a wide crop keeps it.`
2. **App Icon (`1024×1024`):** Set 1:1 in Flow's UI. Raw to `art_source/ai_concept/store/`, approved final to `game/assets/icons/app/` and `release/store/listing/`.
   > `Tactile claymorphism 3D app icon, a charming miniature wooden caravel ship with a billowing cream-and-gold sail riding a single curled turquoise clay wave, warm golden sunlight, soft studio rim light, centered composition, vibrant sky-blue background, no text`

---

## 15. Known Risks and Open Items

**Risks to watch**

* **Uncapped price buffs:** A Next-Trade +25% sell on a 500+ crate sale is a large payout. Watch gold inflation and consider a cap if soft-launch data shows it.
* **Procedural ships:** Scripted Blender models may look samey or flat. The Phase 1 gate exists to catch this early.
* **Scope:** 16 ships, 50 icon renders, ~30 ports and a full economy in 30 weeks solo is tight. Use the cut ladder.
* **Market recovery:** 1% per day needs about 60 in-game days (~15 min of sailing at 1×) to recover from the floor. Expect tuning.
* **Compliance:** Verify current Google Play Console closed-testing requirements (tester count and duration) before planning the schedule. Set up ad consent flows and a child-directed-treatment-off ad configuration.

**Still to define**

* Approval of the proposed launch and post-launch lists in Section 12
* The 12–15 hidden discoveries (the launch Smuggler Cove is proposed in Section 12)
* Exact gold values: ship prices, upgrade costs, port investment costs, towing fees
* Naval encounter enemy fleet definitions and combat formula
* Final Collector ship and bundle prices