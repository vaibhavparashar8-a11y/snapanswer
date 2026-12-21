# SnapAnswer — Developer Guide

The deep reference. `CLAUDE.md` holds the short rules; this file holds the
details. Every behaviour change updates this guide in the same PR.

Status legend: ✅ done · 🚧 planned (PR number in brackets).

## 1. Overview

SnapAnswer is a private, single-user Android app:

1. **Camera** — live preview, shutter, flash, pick from gallery. 🚧 (PR 2)
2. **On-device OCR** — ML Kit Latin text recognition, rotation-corrected,
   layout rebuilt so the text reads like the page. 🚧 (PR 2)
3. **Auto-select** — blocks that look like the question + options are
   pre-ticked; tick boxes + editable text to correct. 🚧 (PR 3)
4. **Ask AI** — selected text → Cloud Function `answerQuestion` → Gemini
   (Pro / Flash) → answer sheet with Copy. 🚧 (PR 4)
5. **History** — last 50 Q&A pairs, copy/delete. 🚧 (PR 5)
6. **Share** — Q&A to any app via the share sheet. 🚧 (PR 5)

Release: signed arm64 APK at a fixed link (GitHub release tag `apk`,
asset `SnapAnswer.apk`). 🚧 (PR 6)

## 2. Setup & config

### Toolchain

| Tool | Version | Notes |
|---|---|---|
| Flutter | 3.50.3 stable (Dart 3.14.3) | latest stable on 2026-12-21 |
| Java (JDK) | 17 | Gradle 9.5 / AGP 9.3.1 need 17+ |
| Android compileSdk / targetSdk | 37 | Android 17, newest stable; 38 is beta |
| Android minSdk | 26 | |
| Node.js | 22 | Cloud Functions runtime |
| Firebase CLI | 16.x | only for deploying functions |

### Getting a working machine

| Where | How |
|---|---|
| Claude Code cloud session | automatic: `.claude/settings.json` SessionStart hook runs `scripts/cloud_session_setup.sh` (installs Flutter, `pub get`, `npm ci`) |
| Windows laptop | `Set-ExecutionPolicy -Scope Process Bypass; .\setup_dev_machine.ps1` |
| CI | `.github/workflows/build.yml` |

### Files that are never committed

| File | Purpose | Where it comes from |
|---|---|---|
| `android/app/google-services.json` | Firebase Android config | Firebase console → Project settings; CI: secret `GOOGLE_SERVICES_JSON` (PR 4) |
| `android/key.properties` | keystore passwords/alias | you; CI: written from secrets (PR 6) |
| `*.jks` | release keystore | you; CI: secret `KEYSTORE_BASE64` (PR 6) |

## 3. Architecture

```
screens / widgets  ──►  controllers  ──►  repositories (interfaces)  ──►  services
   (render only)       (ChangeNotifier,     (swap real/fake in tests)     (static, platform/
                        no Firebase)                                       network, testMode)
                                   utils/ = pure functions used by any layer
```

Rules: controllers and models never import Firebase; screens hold no
business logic; pure logic lives in `lib/utils/` with unit tests.

App entry: `lib/main.dart` (edge-to-edge) → `lib/app.dart`
(`DynamicColorBuilder` → `MaterialApp` with `AppTheme.light/dark`).

## 4. Data / schema

### SharedPreferences keys

| Key | Type | Meaning |
|---|---|---|
| _(none yet)_ | | history and model choice arrive in PR 4–5 |

### Firestore

Not used. History is stored only on the device.

## 5. Module docs

| Module | File | Purpose |
|---|---|---|
| `AppTheme` | `lib/theme/app_theme.dart` | colours, radii, spacing, text styles; light/dark from dynamic colour or seed; predictive-back transitions |
| `LogService` | `lib/services/log_service.dart` | in-memory ring buffer (200) + `dart:developer` log; `testMode` silences output |
| `SnapAnswerApp` | `lib/app.dart` | root widget |
| `HomeScreen` | `lib/screens/home_screen.dart` | placeholder until the camera screen (PR 2) |
| `validateQuestionText` | `functions/answer_question.js` | trims; rejects non-string, empty, > 8000 chars |

## 6. Data flows

Planned end-to-end flow (filled in as each PR lands):

```
shutter / gallery → image file → OCR service (ML Kit) → layout util
  → blocks → relevance util (pre-ticked) → user edits → Ask AI
  → AnswerRepository → callable answerQuestion (auth + App Check)
  → Gemini → answer sheet → history (prefs) / share sheet
```

## 7. Common issues & fixes

| Symptom | Cause | Fix |
|---|---|---|
| `Woah! You appear to be trying to run flutter as root` | cloud containers run as root | harmless warning |
| Analyzer says `package:flutter/material.dart` is deprecated | Flutter ≥ 3.47 moved Material to `material_ui` | import `package:material_ui/material_ui.dart` |
| Release APK installs but is signed with debug keys | `android/key.properties` missing | create it (section 8); `build_release.ps1` refuses to build without it |

## 8. Release

🚧 Completed in PR 6. Summary of the plan:

- APK is built **only** after a merge to `main` (never on PRs).
- `flutter build apk --release --split-per-abi --target-platform android-arm64`.
- Signed with the owner's keystore restored from GitHub secrets; signature
  verified with `apksigner verify`.
- Uploaded to the rolling release tagged `apk` as `SnapAnswer.apk`, so the
  download link never changes.
- Locally on Windows: `.\build_release.ps1` (runs analyze + tests first,
  aborts on failure).

## 9. Testing

Run everything: `flutter analyze && flutter test && (cd functions && node --test)`.

### Test tree

```
test/
  app_test.dart                    app boots to home screen
  services/log_service_test.dart   entries, ring-buffer cap
  theme/app_theme_test.dart        M3, brightness, dynamic colour, predictive back
functions/test/
  answer_question.test.js          input validation, 8000-char limit
```

**Count:** 6 Flutter tests, 3 Cloud Functions tests.

### Seams (how tests avoid device/network)

| Seam | Used by | Fake |
|---|---|---|
| `LogService.testMode` | all tests | silences console output |
| _camera platform_ | PR 2 | fake `CameraPlatform` |
| _OCR results_ | PR 2 | `testBlocks` |
| _AI answers_ | PR 4 | `askOverride` |

## 10. Security

- Gemini API key: Firebase Secret Manager only (`GEMINI_API_KEY`, read with
  `defineSecret`). Never in the APK, repo, logs or chat.
- The callable function requires Firebase Auth (anonymous) and App Check
  (Play Integrity, enforced). 🚧 (PR 4 / PR 6)
- `google-services.json`, keystores and `key.properties` are git-ignored from
  the first commit; CI restores them from GitHub secrets.
- `LogService` must never receive secrets or the user's question text.

## 11. Cloud Functions

🚧 Completed in PR 4. Layout already in place:

- `functions/answer_question.js` — pure logic, tested with `node --test`.
- `functions/index.js` — wiring only (auth, App Check, secret). (PR 4)
- Functions are **not** auto-deployed. Manual deploy command, secret setup
  and cost per call are documented here in PR 4.
