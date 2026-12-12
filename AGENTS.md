# Workspace Agent Instructions — Pocket Horizons

Every agent session in this repository **must** follow the Standing Rules in [`docs/GDD_v2.md`](docs/GDD_v2.md) (lines 5–20) and the modular rules in `.agent/rules/`.

## Quick Summary of Standing Rules

1. **Matt Pocock & Ponytail skills:** Use wherever applicable in planning and building (`grill-me`/`grilling`, `to-spec`, `to-tickets`, `tdd`, `implement`, `diagnosing-bugs`, `code-review`, `ponytail`).
2. **UI UX Pro Max skills:** Use for scenes, portrait phone and landscape tablet layouts, tap targets, readability, and accessibility.
3. **Plan first:** Always present a detailed implementation plan (scope, files touched, tasks with agent/model, risks, verification) and wait for explicit approval before building, generating, or exporting.
4. **Separate approvals for release actions:** Ask for an explicit yes before each of (a) bumping version code/number, (b) pushing to GitHub, (c) building an AAB — one at a time, never together or silently. Every version bump requires a <=500-char release note saved to `release/notes/<version>.md`.
5. **`production_plan.md`:** Maintain at the repo root with every phase, task, agent, model, and status.
6. **Lower models where they fit:** Use a lighter/faster model for research, lookups, and mechanical tasks, and record the choice in `production_plan.md`.
7. **Two code review passes at the end of each phase only:** Pass 1 (code scrutiny) and Pass 2 (separate agent verifying Pass 1's findings and fixes), saved to `docs/gate_reports/phase_<n>_review.md`.
8. **Parallel agents:** Run independent tasks in parallel; serialize only when sharing a resource or dependency.
9. **Be concise:** Short, direct answers; lead with the result or decision needed.
