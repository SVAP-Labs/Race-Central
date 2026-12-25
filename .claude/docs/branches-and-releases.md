# Branches, releases and FlutterFlow exports

Reference for CLAUDE.md. Read before building a release, merging into `main` or cherry-picking.

## Branches
- `main` — **release branch** (GitHub default, created 2026-12-23 from f19fcc5): only what goes to the
  stores/web. Every store build (Play, App Store, web) is made from `main`; tag each build
  (e.g. `android-1.0.4-14`). Work reaches `main` by merging a tested point of `migration_to_flutter`;
  cherry-pick only single fixes (then bring the fix back to `migration_to_flutter`).
- `migration_to_flutter` — **the working branch**; all Claude Code development happens here. Bigger
  features may use side branches off it (e.g. `ios-push-ready`, iOS push kept aside until iOS 1.0.4's
  App Review ends).
- `flutterflow` — FlutterFlow export branch (user exports here occasionally). Being retired; never develop
  on it. No longer the GitHub default branch (2026-12-23).
- The user may ask to bring specific commits from `flutterflow` into the working branch. Cherry-pick only
  the commits named, resolve conflicts in favour of hand-written work unless told otherwise, and report
  every conflict resolved (owned by `release-platform`).

## Building releases
- **Before every deploy (web or store):** `dart run tool/bump_version_text.dart`, then commit. It raises the
  version text on the Profile page (`v 1.0.4_B7.26` → `…B7.27`; app version from `pubspec.yaml`), so you can
  see that the latest build is live.
- Build store releases from a clean `main` (a separate git worktree if the working folder has
  uncommitted work). Release checklists: `.claude/memory/release-checklist.md` and `docs/`.
- Android signing: `android/key.properties` (git-ignored) — never print, log or commit key material.

## iOS (built on the user's Mac)
Code is changed on this Windows machine; the user builds on their Mac:
```
git pull                      # on the Mac
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace   # workspace, not .xcodeproj; sign + archive in Xcode
```
Keep the Flutter version the same on both machines. iOS-only changes (Info.plist permissions, Podfile,
entitlements) can be edited here but are only verified on the Mac — say so when reporting.
