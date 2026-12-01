# Chapter 4 / 5 evidence map

Working document. It exists so that when the rubric arrives, the prose only needs
arranging — every claim below already has a file, a test or an artifact behind it.

Sections: 1 scope deltas · 2 functional requirements · 3 non-functional
requirements · 4 database as built · 5 which number to quote · 6 objectives vs
benchmarks · 7 what is still missing · 8 screenshot checklist.

---

## 1. Scope deltas since FYP1 (declare these, do not hide them)

| FYP1 report says | As built | Where it must be addressed |
|---|---|---|
| Five varieties (§1.4, Abstract, §2.3) | Six labels, incl. `non-banana` | Ch4 intro: scope change + reason (a reject class stops a non-banana photo being forced into a variety) |
| §1.4 "excludes the identification of non-banana plant species" | `non-banana` is a working class (P 96.7 / R 100) | Reword §1.4 or state the extension explicitly in Ch4 |
| MobileNetV2 as the model | ResNet50 (validation 92.07 vs 84.99 / 89.80) | Ch4 architecture selection, with the size/latency trade-off table |
| 665 images, 80% target | 1,766 images (1,237/353/176), test 91.48% | Ch4 dataset + results |
| Separate About screen (FR 8) | About content lives inside Settings; `about_screen.dart` was unreachable code and was deleted | State the consolidation, or note FR 8 is satisfied by Settings → About BananaID |

## 2. Functional requirements → implementation → evidence

| FR | Implemented in | Evidence | Status |
|---|---|---|---|
| 1.1–1.3 Home dashboard, navigation, instructions | `main_shell.dart`, `dashboard_screen.dart` | 5-tab shell, screenshot | Done |
| 2.1 camera capture | `scan_screen.dart` (`image_picker`) | screenshot | Done |
| 2.2 gallery upload | `scan_screen.dart` | screenshot | Done |
| 2.3 identify variety | `banana_classifier_tflite.dart` (TFLite, isolate) | 91.48% test result, `reports/` | Done |
| 2.4 confidence score | `result_screen.dart` + `_ConfidencePanel` | screenshot | Done |
| 2.5 five varieties | six labels (see §1) | `_modelLabels` in the classifier | Extended |
| 2.6 auto-save scan | `scan_history_store.dart`, `app_database.dart` | table `scans`/`scan_results` | Done |
| 3.1 list of varieties | `library_screen.dart` | screenshot | Done |
| 3.2 detail page (name, flavour, texture, uses, facts) | `variety_detail_screen.dart`, `banana_data.dart` | 6 entries, screenshot | Done |
| 3.3 navigate to detail from result/history | `result_screen.dart`, `history_screen.dart` | screenshot | Done |
| 4.1 personal history | `scan_history_store.dart` (per `user_id`) | table `scans` | Done |
| 4.2 name + score + date per entry | `history_screen.dart` | screenshot | Done |
| 4.3 clear history | `_clearHistory` in `main_shell.dart` | confirm dialog | Done |
| 5.1 personalised stats | `dashboard_screen.dart` | screenshot | Done |
| 5.2 three most recent scans | `dashboard_screen.dart` | screenshot | Done |
| 5.3 quick navigation | `_selectDestination` | screenshot | Done |
| 6.1 usability form | `feedback_screen.dart` | `_RatingCard` × 4 | Done |
| 6.2 Likert on ease/accuracy/usefulness/satisfaction | `feedback_screen.dart` + table `feedback` | four 1–5 columns | Done |
| 6.3 optional comment | `feedback_screen.dart` | `comment` column | Done |
| 7.1 update name and email | `settings_screen.dart` → `AuthService.updateProfile` | screenshot | Done |
| 7.2 light/dark toggle | `settings_screen.dart` → `onThemeChanged` | screenshot | Done |
| 7.3 app version + project details | `settings_screen.dart` (`package_info_plus`) | screenshot | Done |
| 8.1 About screen | `settings_screen.dart` → "About BananaID" | screenshot | Done (consolidated) |

## 3. Non-functional requirements

| NFR | Target | As built | Evidence needed |
|---|---|---|---|
| 1.1 | result < 3 s | on-device inference; 51–77 ms per `invoke()` on a desktop CPU | **Measure on the phone**: capture → result |
| 1.2 | tab switch < 300 ms | `jumpToPage` (no animation) + `RepaintBoundary` per tab; blur removed | Screen recording or stopwatch, on device |
| 1.3 | launch < 5 s | not measured | **Measure on the phone** |
| 2.1 | Material or iOS HIG | Material 3 dark theme, single accent | Screenshot set |
| 2.2 | primary actions ≤ 2 taps | Scan is one tab tap from Home | Screenshot |
| 2.3 | onboarding before login | login screen copy + optional image tips (`showScanTips`) | Screenshot |
| 2.4 | human-readable errors | `errorBuilder`s, snackbars, `GeminiRequestException` messages | Screenshot of one failure |
| 3.1 | image failure handled | `FormatException` on undecodable images, `errorBuilder` on assets | Test or screenshot |
| 3.2 | persistence across sessions | SQLite + `shared_preferences` + `flutter_secure_storage` | Restart test |
| 3.3 | survives background/resume | `WidgetsBindingObserver.didChangeAppLifecycleState` | Manual test |
| 4.1 | Android 10+ | `minSdk = 24` (Android 7.0) — exceeds the requirement | State the device and Android version tested |
| 4.2 | Flutter, cross-platform | one codebase; web builds but classification is disabled | Note the web limitation |
| 5.1 | secure auth state | `flutter_secure_storage` session key | Code reference |

## 4. Database as built (ERD was implemented, then extended)

Six tables, same names as Figure 3.12: `users`, `banana_varieties`, `scans`,
`scan_results`, `feedback`, `model_performance`.

Deltas to present in Ch4 as "design vs implementation":

| Table | Added after FYP1 | Why |
|---|---|---|
| `users` | `firebase_uid` | Firebase Auth identity |
| `scans` | `cloud_id`, `image_thumbnail` | Firestore sync; thumbnail for history lists |
| `scan_results` | `feedback_status`, `corrected_label`, `alternatives_json`, `ranking_complete`, `gemini_insight_json`, `model_prediction_label`, `model_prediction_confidence`, `gemini_status` | feedback loop, top-3 alternatives, optional Gemini second opinion |
| `feedback` | four 1–5 ratings replacing the single `rating` column | matches FR 6.2 exactly |

## 5. Which number to quote, and where

| Figure | Source | Quote it as |
|---|---|---|
| 91.48% accuracy, 91.40% macro F1 | notebook stage 10 + `reports/eval_test_nearest.json` | **test-split result of the shipped model** |
| 92.07% / 84.99% / 89.80% | notebook architecture table | **validation** accuracy used for model selection — never as test |
| 90.91% | `reports/eval_camera_sim.json` | test images under a 1280 px downscale (what a phone photo costs) |
| 100% (14/14) | `reports/eval_external_nearest.json` | indicative only, two classes, CI 78.5–100% |
| ECE 0.0568 | `reports/eval_test_nearest.json` | calibration: scores are mildly over-confident |
| 90.6 MiB model | `assets/bananaid_resnet50.tflite` | install-size cost |

Do **not** reuse the numbers in the draft Ch4 notes currently at the end of the
FYP1 PDF (MobileNetV3Small 91.50%, MobileNetV2 89.52%): they do not appear in any
notebook output. The notebook is the only authority.

## 6. Objectives vs benchmarks (Table 3.12)

| Objective | Benchmark | Current status |
|---|---|---|
| 1. App execution: all features work without crashing | 100% of features | Runnable + `flutter analyze` clean + 9/9 tests; a manual feature checklist still needs recording |
| 2. Classification accuracy | ≥ 80% | **Met: 91.48%** on 176 held-out images, with caveats (§5, limitations §1–2) |
| 3. Usability, average Likert | ≥ 4.0 / 5.0 | **No data yet** — instrument exists, participants required |

## 7. What is still missing before Ch4/5 can be written

1. **Usability data** (objective 3): 5–10 participants, four Likert items + comment.
   Highest risk item because it needs other people.
2. **On-device timing**: launch, tab switch, capture → result. Desktop numbers do
   not count.
3. **Screenshots**: one per screen, light and dark where relevant.
4. **Manual test log** for Table 3.11 — one row per module, pass/fail, with the
   date and device.
5. **Consent note** for participants: what is collected (ratings, optional
   comment) and that it is linked to their app account.

## 8. Screenshot checklist

Login · Register · Home dashboard · Scan (camera) · Scan (gallery picker) ·
Result (high confidence) · Result (Review suggested) · Correction sheet ·
Library list · Variety detail · History · Settings → About · Model performance ·
Feedback form (four ratings).
