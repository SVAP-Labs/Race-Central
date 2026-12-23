# qa-reviewer memory
Short index. Detail lives in the topic files; correct or delete wrong entries there.
Per-task review history (what was reviewed when, per-step test counts) lives in `.claude/memory/project-log.md`, not here.

## Current baseline (update after every review; changes must not exceed it)
- 2026-12-23 (after UP1 step 5): suite 1275 tests, `flutter analyze` 41 issues = 0 errors / 35 warnings / 6 infos.

## Every review
1. Read the brief, then `git status` + `git show HEAD --stat`: a "review uncommitted diff" brief may already be committed.
2. Check intentional behaviours in `.claude/memory/decisions.md` before flagging a bug.
3. Run `flutter analyze` and ONE `flutter test` at a time; compare with the baseline above (counting recipe in test-setup).
4. Walk the matching sections of review-patterns for the touched area; prove "untouched" claims with diff scripts.
5. New source pins: prove each regex matches `git show HEAD:<file>` first.
6. Rerun the full suite after any late fix from the coordinator.
7. After the review: update the baseline line, add durable lessons to the topic files.

## Topic files
- [Review patterns](review-patterns.md) — recurring regressions (caching, eqOrNull, go_router reuse/web back, auth, layout, fonts, a11y, uploads) + diff/pin tricks
- [Test setup](test-setup.md) — running/counting, what can be pumped, seams/fakes (router, auth, uploads, tyre lots), layout/motion recipes, pinned files
- [Code facts](code-facts.md) — verified app rules (dates, registration window, scrutiny forms, uploads, weighment, page template) + their pin tests
