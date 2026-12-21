# SnapAnswer — rules for every change

Private Android app (Flutter): photo → on-device OCR → pick the question →
Gemini answer via a Firebase Cloud Function. Package id `com.snapanswer.app`.
Deep reference: `docs/DEVELOPER_GUIDE.md` (update it in the same PR as any
behaviour change).

**Current test count:** 46 Flutter tests, 3 Cloud Functions tests.
Update these numbers whenever tests are added or removed.

## Pinned versions

| What | Version | Where else it is pinned |
|---|---|---|
| Flutter | 3.50.3 (Dart 3.14.3) | `build.yml`, `scripts/cloud_session_setup.sh`, `setup_dev_machine.ps1` |
| Java | 17 | `build.yml`, `android/app/build.gradle.kts` |
| Node | 22 | `build.yml`, `functions/package.json` |
| compileSdk / targetSdk | 37 (Android 17) | `android/app/build.gradle.kts` |
| minSdk | 26 | `android/app/build.gradle.kts` |

Material widgets come from `package:material_ui/material_ui.dart`
(`package:flutter/material.dart` is deprecated since Flutter 3.47).

## Layering

UI (`screens/`, `widgets/`) → `controllers/` → `repositories/` (interfaces) →
`services/`.

- Controllers and models **never import Firebase**.
- Screens contain **no business logic**; they render controller state and
  forward taps.
- Pure logic (OCR layout, relevance guess, error mapping) lives in
  `lib/utils/` as **pure functions with unit tests**.

## Folder map

```
lib/
  models/        immutable data classes
  controllers/   ChangeNotifier state holders (no Firebase, no widgets)
  repositories/  abstract interfaces + implementations backed by services
  services/      static-method classes wrapping platform/network (LogService…)
  screens/       one file per screen; big screens → part files in a subfolder
                 (screens/camera/, screens/answer/)
  widgets/       reusable widgets
  theme/         app_theme.dart — all colours, radii, spacing, text styles
  utils/         pure functions
test/            mirrors lib/
functions/       Cloud Functions (Node 22). answer_question.js = pure logic,
                 index.js = wiring only (auth, App Check, secret)
docs/DEVELOPER_GUIDE.md
```

## Services and test seams

Services are static-method classes with a `testMode` flag or an injectable
override (e.g. `askOverride`, `testBlocks`) so tests never touch the network,
camera or ML Kit. Fakes for the camera platform, OCR results and AI answers
live under `test/`.

## Dart idioms

- `const` wherever possible; `final` for locals.
- No `dynamic` except when deserialising JSON.
- `SizedBox` for spacing (sizes from `AppTheme.gap*`).
- No `!` unless provably non-null.
- `if (!mounted) return;` after every `await` inside a `State`.
- `unawaited(...)` for fire-and-forget futures.
- Dispose every controller, focus node and subscription.

## Errors

Never a silent `catch (_) {}`. Log through `LogService` and show user-facing
failures in a SnackBar with a specific, useful message. Never log secrets or
the user's question text.

## Theme

All colours, radii and text styles live in `lib/theme/app_theme.dart`. Never
hard-code a `Color` anywhere else.

## File size

~400 lines soft limit, ~500 hard. Split big screens into `part` files.

## Surgical changes

Change only what the task needs. No drive-by reformatting or renames.

## Testing (mandatory)

- Every feature: unit/widget tests for the happy path and key edge cases.
- Every bug fix: a regression test that fails before the fix.
- Tests run with no device and no network.
- Before every commit: `flutter analyze` reports **No issues found** and
  `flutter test` passes; `cd functions && node --test` passes.

## Security

- The Gemini API key lives only in Firebase Secret Manager (`GEMINI_API_KEY`).
  Never in the APK, the repo, a log line or chat.
- Never commit `android/app/google-services.json`, `android/key.properties`,
  `*.jks` / `*.keystore` (all in `.gitignore`). CI restores them from GitHub
  secrets.

## Git workflow

- Never commit or push to `main`. One branch per change: `feat/…`, `fix/…`,
  `chore/…`. Push, open a PR; the owner merges on GitHub.
- After each merge: `git fetch origin && git pull origin main`.
- PR description: what changed, why, how it was tested, and anything that
  could not be tested (and why).
- Cloud Functions are deployed manually (see the guide, section 11); CI never
  deploys them.

## Working with the owner

Ask before: choosing/creating the Firebase project, anything that costs money,
and spawning sub-agents. Keep replies short: what changed and why.
