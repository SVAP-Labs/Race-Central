# Consolidation rules — registration, scrutiny, sealing

Reference for CLAUDE.md. Read before merging or sharing code between championship forms or scrutiny
variants.

- Championship forms stay separate (IAME, JK, MECO, …) because each collects different data; share
  **sections/widgets and logic**, not one giant form.
- Before consolidating: build a field matrix (fields, validations, defaults, Supabase writes, PDF/Excel
  output per variant) and get user sign-off. Matrices live in
  `.claude/agent-memory/<family>-championship/field-matrix.md` (scrutiny: `scrutineer`).
- Add tests that pin each variant's current behaviour *before* changing it; after the change the same
  tests must pass unchanged.
- One variant at a time; old and new must write identical data for the same input.
- Consult the affected championship representative(s) before (brief) and after (verdict) — see
  `agents.md`.
