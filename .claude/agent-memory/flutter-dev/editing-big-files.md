---
name: editing-big-files
description: How to edit huge FlutterFlow files safely: line endings per file, scripted-edit tooling, git/sed traps, regex traps (flutter-dev)
metadata:
  type: project
---

## Line endings (always check with Python before a scripted edit)

- 2026-11-29 Git Bash `sed -n | cat -A` hides CR on this machine; check CRLF with Python (`open(p,'rb')`) before scripted line edits.
- 2026-12-06 `user_home_page_widget.dart` is CRLF (an earlier `count(b'\n')` check misled me: compare CRLF count to LF count).
- Checked 2026-12-23: CRLF = iame_registration_widget, j_k_registration_widget, meco_registration_widget, kart_scrutinycheck_widget, user_home_page_widget; LF = meco_form_helpers.dart.
- 2026-11-30 Line endings: JK vehicle forms (touring/open_wheel/onemake4w/two_wheeler) are LF; kart vehicle form + the 3 driver forms are CRLF. Check with Python before scripted edits.
- 2026-12-06 Git Bash `sed -i` rewrote a CRLF file as LF — re-convert with Python after sed on CRLF files.
- 2026-12-06 `git checkout -- <file>` on this machine writes CRLF (autocrlf) even when the working copy was LF before — normalise before scripted edits.
- 2026-12-07 (B1) Never `git stash` for before/after checks: other agents' uncommitted work sits in the tree, and stash pop rewrites LF files as CRLF (autocrlf). Use `git show HEAD:path` into the scratchpad instead.

## Scripted edits

- 2026-11-29 Big FlutterFlow files: scripted edits worked best as Python files written with the Write tool (bash heredocs mangle `'\'`) + a bracket matcher that skips string literals; verify Supabase writes unchanged by diffing normalized `Table().update(...)` blocks against `git show HEAD:`. The tooling lives in the session scratchpad only; compare every `Table().update(data:{...})` key→expr with helper spreads expanded.
- 2026-11-29 Scripted edits: a Python f-string in a quoted heredoc turned `\\'` into a bare `'` and broke Dart strings — use Dart double quotes for apostrophes; measure indentation (awk) before multi-line exact-match replacements.
- 2026-12-05 Bash heredoc again mangled `'\'` in Python → use `chr(92)` or the Write tool.
- 2026-11-29 Regex gotcha: turning `row!\n   .x!` into `row?\n   .x` breaks parsing (`?` + newline = ternary) — keep `?.` together on the member's line.
- 2026-11-29 `'functions.' in src` is always true while the `custom_functions.dart` import line exists — strip the import line before testing whether the alias is still used.
- 2026-11-29 Removing a `font: GoogleFonts.x(...)` override is safe only when family + weight equal the base style (theme: title/headline/display InterTight w600, body/label Inter normal) — no lineHeight in base styles, so output is identical.
- Wrapping widgets by line number: see [[form-feedback-wiring]].
