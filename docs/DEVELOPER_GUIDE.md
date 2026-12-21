# SnapAnswer — Developer Guide

The deep reference. `CLAUDE.md` holds the short rules; this file holds the
details. Every behaviour change updates this guide in the same PR.

Status legend: ✅ done · 🚧 planned (PR number in brackets).

## 1. Overview

SnapAnswer is a private, single-user Android app:

1. **Camera** — live preview, shutter, flash (torch), pick from gallery via the Android photo picker. ✅
2. **On-device OCR** — ML Kit Latin text recognition, rotation-corrected,
   layout rebuilt so the text reads like the page. ✅
3. **Auto-select** — blocks that look like the question + options are
   pre-ticked; tick boxes + editable text to correct. ✅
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

### Android permissions

| Permission | Why |
|---|---|
| `CAMERA` | requested at runtime by the camera plugin on first start |
| _no storage/media permission_ | gallery uses the system photo picker; `RECORD_AUDIO`, `WRITE/READ_EXTERNAL_STORAGE`, `READ_MEDIA_IMAGES` are stripped with `tools:node="remove"` |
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

### OCR data model (`lib/models/ocr_models.dart`)

| Type | Meaning |
|---|---|
| `OcrPoint` | x/y in image pixels |
| `OcrLine` | text + 4 corners in **text-relative** order TL, TR, BR, BL |
| `OcrBlock` | ML Kit block = list of lines |
| `UprightBox` / `UprightLine` | axis-aligned box after rotation correction |
| `LaidOutBlock` | block text with layout rebuilt, box, median line height, row count, reading-order index |
| `OcrLayout` | page text + blocks + corrected angle |

### Firestore

Not used. History is stored only on the device.

## 5. Module docs

| Module | File | Purpose |
|---|---|---|
| `AppTheme` | `lib/theme/app_theme.dart` | colours, radii, spacing, text styles; light/dark from dynamic colour or seed; predictive-back transitions |
| `LogService` | `lib/services/log_service.dart` | in-memory ring buffer (200) + `dart:developer` log; `testMode` silences output |
| `SnapAnswerApp` | `lib/app.dart` | root widget |
| `CameraScreen` | `lib/screens/camera/` (`camera_screen.dart` + part `camera_controls.dart`) | preview (cover-fit), shutter, torch toggle, gallery; releases the camera when the app is backgrounded; specific errors for denied permission / no camera |
| `ResultScreen` | `lib/screens/result/result_screen.dart` | renders `ScanController`: "Reading text…", error with Retake / Try again, one tick box per block, editable "Question to send" field (rebuilt from ticked blocks on every tick change; manual edits kept until then) |
| `ScanController` | `lib/controllers/scan_controller.dart` | idle → scanning → done/error; never throws; safe after dispose; `selected` (pre-filled by the relevance guess), `toggleBlock`, `selectedText` |
| `relevance.dart` | `lib/utils/relevance.dart` | pure guess of question + option blocks; `selectedText` |
| `OcrRepository` / `MlKitOcrRepository` | `lib/repositories/ocr_repository.dart` | image path → `OcrLayout` |
| `OcrService` | `lib/services/ocr_service.dart` | ML Kit Latin recogniser → `OcrBlock`s; seams `testBlocks`, `testError` |
| `ImagePickerService` | `lib/services/image_picker_service.dart` | system photo picker (`useAndroidPhotoPicker = true` at startup); seam `testPickedPath` (`''` = cancelled) |
| `ocr_layout.dart` | `lib/utils/ocr_layout.dart` | pure layout: see below |
| `UserMessages`, `cameraErrorMessage` | `lib/utils/user_messages.dart` | user-facing texts, camera error-code mapping |

### OCR layout algorithm (`lib/utils/ocr_layout.dart`)

1. **Angle per line** = direction of the top edge, corner 0 → corner 1
   (`atan2`, image coords, y down).
2. **Dominant angle**: every line votes with weight = top-edge length; the
   angle with the most weight within ±15° wins; the winners are averaged
   (circular mean, so 179° and −179° average to 180°). Tilts under 0.5° snap
   to 0. A stray sideways page number cannot tilt the page.
3. **Rotate upright**: every corner rotated by −angle; axis-aligned box.
4. **Rows**: lines whose vertical centres differ by < 0.5 × median line
   height share a row; each row sorted left → right.
5. **Columns / indents**: one space ≈ median character width (line width ÷
   characters). Each line goes to column `round((left − origin) / charWidth)`
   (at least one space after the previous text, gap capped at 40 spaces).
6. **Paragraphs**: a gap between rows > 0.75 × median line height inserts a
   blank line.
7. **Blocks**: each ML Kit block is laid out the same way with its own left
   edge as origin; blocks sorted top → bottom, then left → right.

### Relevance guess (`lib/utils/relevance.dart`)

1. **Anchor** = block with the most non-space characters (the question).
2. **Grow** repeatedly: add any block that is
   - in the same column: ≥ 50 % of its width lies inside the selection's
     horizontal span (options indented under a wide question qualify,
     a sidebar does not);
   - similar line height: within ±35 % of the anchor's (headings, footnotes,
     page numbers stay out);
   - close: vertical gap ≤ 2.5 × anchor line height.
3. Ticked blocks are joined in reading order, one per line.

Tuning constants: `minColumnOverlap`, `lineHeightTolerance`, `maxGapLines`.
| `validateQuestionText` | `functions/answer_question.js` | trims; rejects non-string, empty, > 8000 chars |

## 6. Data flows

Photo → text (✅):

```
CameraScreen shutter ─► CameraController.takePicture ─► path ─┐
CameraScreen gallery ─► ImagePickerService (photo picker) ────┴─► ResultScreen(path)
  ResultScreen ─► ScanController.scan ─► MlKitOcrRepository
     ─► OcrService.recognize (ML Kit) ─► buildLayout (pure) ─► OcrLayout
     ─► guessRelevantBlocks (pure) ─► tick boxes ─► selectedText ─► editable field
```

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
| Camera screen says "Camera permission is off" | permission denied (or "don't ask again") | Settings → Apps → SnapAnswer → Permissions → Camera → Allow, then tap Try again |
| Text comes out in the wrong order / sideways | ML Kit returned corners that are not text-relative, or the page has several orientations | check `OcrLayout.angleDegrees`; add a regression test in `test/utils/ocr_layout_test.dart` with the offending corners |
| Wrong blocks pre-ticked | photo has an unusual layout (e.g. options much smaller than the question) | one tap on the tick boxes fixes it; if it happens often, add the case to `test/utils/relevance_test.dart` and tune the constants |
| Columns look ragged | proportional font: char width is a median estimate | text is shown in monospace (`AppTheme.ocrText`); spacing is approximate by design |
| `minifyReleaseWithR8` fails: `Missing class com.google.mlkit.vision.text.korean…` | ML Kit plugin references optional non-Latin recognisers we don't bundle | keep the `-dontwarn` rules in `android/app/proguard-rules.pro` |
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
  app_test.dart                         app boots to the camera screen
  controllers/scan_controller_test.dart success, no text, exception + retry, dispose race, tick/untick
  fakes/fake_camera_platform.dart       in-memory CameraPlatform
  fakes/fake_ocr.dart                   synthetic pages, rotated by any angle
  repositories/ocr_repository_test.dart sideways ML Kit blocks → upright text
  screens/camera/camera_screen_test.dart preview, shutter → text, torch, permission denied, no camera, gallery pick/cancel
  screens/result/result_screen_test.dart pre-ticked guess, one-tap fix, editable text, OCR error + retry
  services/log_service_test.dart        entries, ring-buffer cap
  theme/app_theme_test.dart             M3, brightness, dynamic colour, predictive back
  utils/relevance_test.dart             exam page, sideways page, side-by-side options, far block, empty
  utils/ocr_layout_test.dart            angle (0/±90/180/tilt/stray/wrap), rows, indents, columns, paragraphs, blocks
  utils/user_messages_test.dart         camera error mapping
functions/test/
  answer_question.test.js          input validation, 8000-char limit
```

**Count:** 46 Flutter tests, 3 Cloud Functions tests.

### Seams (how tests avoid device/network)

| Seam | Used by | Fake |
|---|---|---|
| `LogService.testMode` | all tests | silences console output |
| `CameraPlatform.instance` | camera screen, app | `FakeCameraPlatform` |
| `OcrService.testBlocks` / `testError` | OCR | `fakeBlock(...)` synthetic pages |
| `ImagePickerService.testPickedPath` | gallery | path, or `''` for cancel |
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
