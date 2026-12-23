---
name: upload-component
description: Shared AppFileUpload component (UP1): files, presets, source pins, which spots use it (flutter-dev)
metadata:
  type: project
---

Full spot inventory: `.claude/memory/up1-upload-inventory.md`.

- 2026-12-23 (UP1) Uploads: map .claude/memory/up1-upload-inventory.md; shared `AppFileUpload` + presets (lib/components/app_file_upload*.dart), service lib/backend/app_upload.dart; source pins in app_file_upload_presets_test break when a spot switches (by design).
- Switched spots (2026-12-23): profile photos ([[auth-profile]]), JK ID proof + insurance ([[jk-form]]), IAME payment proof ([[registration-forms]]).
- 2026-12-07 (B5) FF pickers in `flutter_flow/upload_data.dart` return null on cancel; generated sites only assign inside `if (selected != null ...)` → safe. Wipes come from sheets whose `.then(value)` result is assigned unconditionally (SignatureComponentWidget pops null on dismiss/"Clear") — wrap with `signatureAfterSheet`. Source pins: test/unit/pages/picker_cancel_keeps_file_test.dart (add new picker sites there).
