# Chapter 4 writing plan — mapped to evidence that already exists

Built from the two documents your SV sent (`Chapter_4_Guidelines_FYP_JIT42504.pptx`,
`JIT42504 Report FYP2 Instructions.docx`) and from this repository. Every row points at a
file that already exists, so the chapter can be written without inventing anything.

## Read this first: which document is authoritative

| Document | Status | What to take from it |
|---|---|---|
| The PPTX deck | **Advisory.** Slide 3 says it is "a detailed recommendation, not an official UMK chapter template" | Section structure 4.1–4.7, the evidence rules, Track A + Track C specifics, the quality checklist |
| The DOCX instructions | The chapter **order** and submission rules | Chapter sequence, ≥30 APA 7 references, <20% similarity |
| Anything your SV says | Authoritative | Ask; the documents disagree on detail and one date is stale |

**The DOCX says "Submit by 02/01/2026", which has already passed.** That confirms the pack
is last semester's copy. Treat dates as stale, structure as a starting point, and get the
real deadline from your SV in writing.

**Which track is this project?** Primarily **Track A (system development)** — a mobile app.
Borrow **Track C** for the model evaluation in 4.5, because the classifier is a second,
separate claim that needs dataset, split and metrics language. Say this explicitly in 4.1:
"Track A applies to the application; the model evaluation follows Track C metric guidance."
That one sentence stops an examiner wondering why both vocabularies appear.

## Recommended outline, with the evidence for each section

### 4.1 Introduction — purpose, scope, link to objectives

Write: the three objectives again, one sentence each, and say which section of this chapter
answers each. Half a page. Nothing new is claimed here.

### 4.2 Implementation environment — Table 4.1

Fill this table exactly (values verified from `pubspec.lock` and the machine):

| Component | Version / configuration | Role | Reason |
|---|---|---|---|
| Device under test | CPH2531, Android 15 (API 35), arm64-v8a | Deployment target | Mid-range phone, on-device inference |
| Flutter | 3.29.2 (stable) | UI framework | Single codebase, mature TFLite bindings |
| Dart | 3.7.2 | Language | Ships with the Flutter SDK |
| tflite_flutter | 0.12.1 | On-device inference | No server, works offline |
| ResNet50 model | `bananaid_resnet50.tflite`, 90.6 MB, sha256 `5132bec7…` | Classifier | Best validation accuracy of three backbones |
| firebase_core / auth / firestore | 5.1.0 / 7.0.1 / 7.1.0 | Accounts and cloud sync | Managed auth, per-user documents |
| sqflite | 2.4.2 | Local database | Offline-first scan history |
| shared_preferences | 2.5.3 | Small settings | Consent flag, device id, theme |
| image_picker | 1.2.1 | Camera and gallery | Avoids a custom camera pipeline |
| share_plus | 10.1.4 | CSV export | Hands files to the system share sheet |
| Gemini API | `generateContent`, key injected at build | Second opinion, ripeness | No local model for open-vocabulary guidance |
| Build target | `app-arm64-v8a-release.apk`, 133.6 MB | Demo artefact | One model only; see 4.3.7 |

State how secrets are handled: the Gemini key is **not** in the repository, it is injected
with `--dart-define-from-file`, and `google-services.json` is git-ignored. Slide 3 requires
this and it is a good mark.

### 4.3 Implementation — one subsection per module

Each subsection: purpose → approach → screenshot → observed outcome. The code already has a
module boundary for each:

| 4.3.x | Module | Files | Screenshot to take |
|---|---|---|---|
| 4.3.1 | Architecture overview | — | **Figure 4.1 needed**: app → TFLite → SQLite → Firestore/Gemini |
| 4.3.2 | Authentication and authorisation | `auth_service.dart`, `login_screen.dart` | Sign-in screen, error state |
| 4.3.3 | Scan and classification | `scan_screen.dart`, `banana_classifier_tflite.dart` | Scan → result, and the "non-banana" refusal |
| 4.3.4 | Second opinion (Gemini) | `gemini_banana_service.dart`, result screen Gemini panel | Panel with ripeness and storage tip |
| 4.3.5 | Data management | `app_database.dart`, `scan_history_store.dart` | History list, delete, re-open |
| 4.3.6 | Cloud sync | `scan_cloud_sync_service.dart` | Firestore console, two documents |
| 4.3.7 | Deployment | `pubspec.yaml`, APK | `adb install` output, app running |
| 4.3.8 | Consent, inbox, activity log | `data_notice_screen.dart`, `inbox_sheet.dart`, `activity_log_service.dart` | Notice, bell badge, exported CSV |

**4.3.7 deserves a paragraph, not a bullet:** the APK contains exactly one `.tflite`
(90.6 MB). The three benchmark models in `assets/` are excluded from the bundle, verified by
listing the APK. That is a real, checkable engineering decision — an examiner will like it.

### 4.4 Results and demonstration — what the system does

Use the numbers, not adjectives:

| Claim | Evidence |
|---|---|
| 91.48% accuracy on 176 held-out images | `reports/eval_test_nearest.json` |
| 91.40% macro F1, 100% top-3, ECE 0.0568 | same file |
| 85.80% for the 3.87 MB MobileNetV3Small | `reports/eval_mobilenetv3small_test.json` |
| Reproduced on a second machine, identical metrics | `reports/README.md` |
| Classifier runs on-device, ~54–77 ms per image on this CPU | `eval_test_nearest.json`, `latency` |
| APK 133.6 MB including the 90.6 MB model | build output |

**Figure 4.3** can be the confusion matrix PNG that already exists
(`reports/confusion_test_nearest.png`). **Table 4.4** can be
`reports/per_class_test_nearest.csv` reformatted.

### 4.5 Testing and evaluation — the section that earns marks

Four layers, each with its own table. Do not merge them into one pass rate.

**4.5.1 Automated unit and widget tests** — 46 tests, all passing.
`flutter test` output, grouped: classifier label mapping, result screen uncertainty,
ambiguity threshold, consent flow, inbox rules, CSV builders, activity log format.

**4.5.2 Functional test table** — the deck's suggested columns
(`Test ID | Module/Requirement | Steps | Expected | Actual | Status | Evidence`).

Two ready sources, used for different purposes:

- `docs/study_instruments.md` has **12 UAT rows (U1–U12)**, each with an acceptance
  criterion. These become the functional test table in 4.5.2.
- `docs/device_checklist.md` has **36 on-device verification steps (A1–F6)** — the raw log
  behind those rows. Put the full list in an appendix and cite it, rather than filling the
  chapter with 36 rows.

State the pass rate as **passed ÷ executed**, with the denominator visible.

**4.5.3 Model evaluation** — dataset 1,237 / 353 / 176, six classes, single test pass, macro
F1 because the classes are balanced, top-3 because the app shows alternatives.
State the leakage caveat here, not only in Limitations: the test images were seen during
development, so 91.48% is an optimistic bound.

**4.5.4 Usability** — SUS (10 items, score = sum × 2.5) plus the UAT task sheet.
Instruments and analysis are specified in `docs/study_instruments.md`. Report n, mean ± SD,
and per-task pass counts. Say **"SUS score out of 100"**, never a percentage.

**4.5.5 Defect analysis** — you have a real log, use it. These were found and fixed during
development, which is exactly what this subsection wants:

| Defect | Symptom | Fix |
|---|---|---|
| Result screen overflow | 32 px overflow hid the "Non-banana" option | `SingleChildScrollView` + `Column` |
| Intro text underlined | Yellow double underline on every word | Text rendered outside a `Material`; wrapper added |
| Meta row overflow | Row overflowed at large system text | `Flexible` + ellipsis |
| Inbox overflow | Sheet overflowed 19 px with three items | Scrollable list inside fixed header/footer |
| Exports leaked accounts | One participant's CSV contained another's rows | Both exports filter by user id |
| Ambiguous results reported as decisions | 88% vs 85% shown as a verdict | 8-point lead threshold, comparison card |
| Ratings not backed up | Reinstall erased usability ratings | Documented; cloud sync is future work |

**4.5.6 Performance** — reported honestly: notebook CPU latency for both models, on-device
latency range, and the statement that debug builds are not a valid measurement.

### 4.6 Discussion — interpretation against objectives

Structure it as objective → evidence → verdict → limit. Then the three cross-cutting points
an examiner will probe:

1. **Score ≠ accuracy.** The number on a scan is per-image confidence; 91.48% is the test
   accuracy. The app says so in the result screen.
2. **The app abstains.** Below 70%, or when the top two are within 8 points, it shows both
   candidates and their physical features. State that 8 was chosen a priori, not tuned.
3. **What it cannot do.** Taste, origin, price. It narrows the field; it does not certify a
   fruit.

### 4.7 Summary

Three paragraphs: what was built, what the evidence says, what is left for Chapter 5.

## Figures and tables to produce (the only real gap)

| Item | Status |
|---|---|
| Figure 4.1 architecture diagram | **Missing** — draw once, app → TFLite → SQLite → Firestore / Gemini |
| Figure 4.2 user flow (scan → result → save → feedback) | **Missing** — reuse the flow in `README.md` as the basis |
| Figures 4.3+ annotated screenshots | **Missing** — take from a release build; annotate the score ring and the abstain card |
| Table 4.1 environment | Ready above |
| Table 4.2 traceability (requirement → module → evidence → status) | **Missing** — one row per functional requirement |
| Table 4.3 schema summary | Derive from `app_database.dart` (users, varieties, scans, results, feedback, activity_log) |
| Table 4.4 test summary | Derive from 46 tests + 12 manual rows |
| Confusion matrix figure | Ready: `reports/confusion_test_nearest.png` |
| Per-class metrics table | Ready: `reports/per_class_test_nearest.csv` |

## Chapter 5 outline (from the DOCX)

**Conclusion** — restate the three objectives, then for each: achieved / partly achieved /
not achieved, with the number that proves it. One paragraph per objective, no new evidence.

**Recommendation** — future work in priority order: (1) field evaluation with real buyers,
(2) int8 quantisation to cut 90.6 MB to ~23 MB and re-measure, (3) sync the usability
ratings so a reinstall cannot erase study data, (4) a fresh field-photo hold-out so the
accuracy is not the optimistic bound, (5) distinguishing-feature guidance beyond the top two.

## Before submission

- ≥30 references, APA 7, cited in text and listed (DOCX requirement)
- Similarity under 20%
- Mask nothing in screenshots — but remove real names from any CSV or History shown
- Ask your SV three things in writing: the actual deadline, whether Chapter 4 must follow
  the PPTX order or the DOCX order, and whether the model evaluation belongs in Chapter 4
  or 5

## What this project already has that most do not

Do not undersell these; they are the difference between a report that claims and a report
that proves:

- A model card, limitations register and evidence map (`docs/`)
- An evaluator that reproduces the shipped model's metrics, plus a second independent run
- 46 automated tests and an on-device checklist with acceptance criteria
- A consent notice and a withdrawal path that deletes local **and** cloud data
- Anonymous activity logging that drafts part of the UAT evidence
- A defect log with symptoms and fixes, rather than a claim that nothing broke
