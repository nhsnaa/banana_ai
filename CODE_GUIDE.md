# BananaID Code Guide

This guide explains the project in terms of responsibilities and data flow. The comments at the top of Dart files give a quick orientation; use this guide when you want the longer explanation. It is not necessary to understand every screen before you can make a small change.

## The Basic Shape

- A **screen** is a Flutter widget that displays a page and reacts to taps or text input.
- A **service** performs work that should not be mixed into the page layout, such as database access, sign-in, or image classification.
- A **model** is a Dart class describing data passed between screens and services.
- **Data** is curated reference content used to populate the banana library.
- **Widgets** are small reusable pieces of UI.

Most feature work is under `lib/`. The usual direction is:

```text
Screen -> Service -> database / Firebase / model runtime
   ^                                           |
   +------------- result/data ----------------+
```

## Startup and Navigation

### `lib/main.dart`

1. `main()` ensures Flutter's platform services are ready.
2. `Firebase.initializeApp(...)` configures Firebase using the generated platform options.
3. `BananaIdApp` loads the saved theme preference and creates the app-wide `MaterialApp` theme and route transition style.
4. `_AuthenticationGate` asks `AuthService` for the current signed-in profile. While it waits, it shows a loading indicator; then it chooses Login or `MainShell`.

### `lib/src/screens/main_shell.dart`

`MainShell` is the coordinator for the signed-in section of the app:

- It builds the five tab pages and the bottom navigation bar.
- `_selectDestination` changes tabs and animates the page view.
- `_handleScanComplete` receives a photo and its prediction, creates the history record, updates the visible result/history state, and starts cloud sync when configured.
- `_updateScanFeedback` saves a user's correct/incorrect/unsure response locally and syncs that change. Feedback is useful for evaluation, but it does **not** retrain or modify the model automatically.
- `_deleteHistoryScan` and `_clearHistory` remove records from local history and request deletion from Firestore.
- `_NetworkStatusStrip` indicates whether the device reports a network connection. A connected network does not guarantee that Firebase is reachable; sync failures are logged separately.
- `_KeepAlivePage` keeps tab state alive; `_AnimatedTabPage` applies the tab transition effect.

## Photo Identification: Follow This Path

### 1. Image selection: `scan_screen.dart`

- `_selectImage` opens the camera or gallery using `image_picker`, reads the chosen still image as bytes, and remembers its source label.
- `_identifyBanana` checks that an image exists, sets the loading state, and calls `_classifier.classify(imageBytes)`.
- The returned prediction is converted to a `ScanResult`. If the model returns the non-banana label, the screen shows the unsupported-image flow instead.
- The screen calls `onScanComplete`; it does not own the app-wide history or cloud sync.

### 2. Platform choice: `services/banana_classifier.dart`

This file is a conditional export. Dart chooses the native TensorFlow Lite implementation on platforms with `dart:io`, and the web preview implementation on web. It lets `scan_screen.dart` call one `BananaClassifier` API without branching on platform itself.

### 3. Native inference: `services/banana_classifier_tflite.dart`

- `load()` opens `assets/bananaid_resnet50.tflite` (the ResNet50 export, 90.6 MB) the first time the classifier is needed.
- `classify()` decodes and resizes the photo to 224 by 224 pixels, builds the model input tensor, and invokes the TFLite interpreter.
- `_modelLabels` gives output index meanings. Its order must exactly match the model's training class order.
- `_bestScoreIndex` selects the largest output score; `_alternativesFor` returns the next likely labels; `_varietyForLabel` connects a model label to library data.
- `close()` releases the interpreter when the scan screen is disposed.

The app code applies RGB normalization to `[-1, 1]`. The training pipeline and bundled model must use matching image size, channel order, normalization, and label order. The TFLite file is the trained model; this Flutter code runs inference but does not train it.

### 4. Web behavior: `services/banana_classifier_web.dart`

This platform variant never fabricates a result: `classify()` throws `UnsupportedError` and the screen tells the user that real classification is available in the BananaID mobile app. It is not an inference path and must not be used for accuracy claims.

### 5. Result display: `result_screen.dart`

`ResultScreen` receives a `ScanResult` and renders the image, predicted variety, confidence, alternative predictions, and scan-feedback controls. It displays the inference result; it does not run the model. Feedback callbacks go back to `MainShell`, which updates storage.

## Storage and Accounts

### Local SQLite: `services/app_database.dart`

`AppDatabase` is a singleton that opens `banana_id.db` in the app's private storage. It creates tables for user profiles, banana varieties, scans, scan results, overall feedback, and model-performance records. `_databaseVersion` and `_upgradeSchema` handle changes to the schema while preserving existing installations. `_seedBananaVarieties` inserts the curated varieties if they are not already present.

### Scan records: `services/scan_history_store.dart`

This is the repository layer for scan data. It translates between `ScanResult` objects and related SQLite rows. It also supports cloud IDs, so a local scan can be matched with its Firestore document and safely inserted/updated instead of duplicated.

### Firebase history: `services/scan_cloud_sync_service.dart`

- Each account's scans live under `users/{Firebase UID}/scans/{scan ID}`.
- `start()` subscribes to that account's Firestore scan collection and uploads legacy local scans that do not yet have cloud IDs.
- `_applySnapshot` applies Firestore additions/updates/deletions to SQLite, then asks the UI to reload history.
- `uploadScan` and `syncLocalResult` write scan data and later feedback changes to Firestore.
- Firestore can queue writes while offline; when they reach the server depends on connectivity and security rules.

In this design SQLite is the device's local working copy/history, and Firestore is the cross-install/account copy. Removing the app removes its local database, but a later sign-in can repopulate history from Firestore.

### Authentication: `services/auth_service.dart`

`AuthService` wraps Firebase Authentication operations: email/password registration and sign-in, Google sign-in, password reset, profile changes, and sign-out. It also synchronizes a small local SQLite profile so screens can use the app's `AppUser` model. Passwords are managed by Firebase Auth, not stored as plaintext in the app's SQLite user row.

### Preferences and app feedback

- `services/app_preferences_store.dart` stores small device-level settings such as theme and scan tips using `SharedPreferences`; these are not cloud-synced account settings.
- `services/feedback_service.dart` validates and stores overall app ratings/comments in SQLite.

## Reference Data and Models

- `data/banana_data.dart` defines `bananaVarieties`, the curated content for the library. Each entry includes its display name, asset path, description, flavour, uses, visual cues, and other guide text. These values do not influence classifier scores.
- `models/banana_variety.dart` defines `BananaVariety` for that content, `PredictionAlternative` for another model candidate, `ScanFeedbackStatus` for the user's response, and `ScanResult` for a completed scan.
- `models/app_user.dart` defines the small profile object shared by account-related screens.

## Screens

- `login_screen.dart`: sign-in form, Google option, and password reset UI.
- `register_screen.dart`: registration form.
- `dashboard_screen.dart`: home summary and shortcuts based on the user's scan list.
- `scan_screen.dart`: photo input, analysis state, and prediction request.
- `result_screen.dart`: one result and per-scan feedback.
- `history_screen.dart`: saved records, filters, details, and delete actions.
- `library_screen.dart`: search/filter/list view of curated varieties.
- `variety_detail_screen.dart`: overview, traits, ripeness guide, and other variety reference sections.
- `settings_screen.dart`: profile, preferences, theme, and sign-out UI.
- `feedback_screen.dart`: overall app feedback form.
- `model_performance_screen.dart`: fixed, documented Experiment A/B/C metrics and dataset counts. These are evaluation results entered in code, not metrics collected live from every scan.

## Theme and Reusable UI

- `theme/app_colors.dart` centralizes palette values and the current theme mode.
- `widgets/app_card.dart` is a shared card/container style.
- `widgets/banana_art.dart` draws small decorative artwork for places without a photo.

## Tests

- `test/widget_test.dart` checks that the login page renders key text.
- `test/app_preferences_store_test.dart` checks preference defaults and persistence.
- `test/result_screen_uncertainty_test.dart` checks important result-screen states, especially uncertain predictions.

Run the checks from the project directory with `flutter test`. These are automated checks of the listed behaviors; they do not measure model accuracy or replace trying the app on a phone.

## Root and Platform Folders

- `pubspec.yaml`: app metadata, Dart/Flutter package dependencies, and bundled assets.
- `pubspec.lock`: exact resolved dependency versions; normally keep it committed with app changes.
- `firebase.json`, `.firebaserc`, `firestore.rules`: Firebase CLI project/rules configuration. Rules restrict each signed-in user to their own scan collection.
- `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`: platform wrappers and build configuration. Most feature UI and business logic is shared in `lib/`.
- `assets/`: the model and image files bundled into the app. Backup model files are not automatically used; the active model path is the one named in the native classifier.
- `test/`: automated tests.
- `.dart_tool/` and `build/`: generated Flutter/Dart output; generally do not edit these by hand.
- `.gitignore`: tells Git to omit generated files and local-only artifacts.

## A Good Learning Order

1. Read `models/banana_variety.dart` to learn the data objects.
2. Trace `_identifyBanana` in `screens/scan_screen.dart` into `services/banana_classifier_tflite.dart`.
3. Follow the callback into `_handleScanComplete` in `screens/main_shell.dart`.
4. See how `scan_history_store.dart` writes locally and `scan_cloud_sync_service.dart` syncs the record.
5. Compare the saved `ScanResult` with what `result_screen.dart` displays.

Try changing one harmless piece of text or a visual style yourself, run `flutter analyze` and `flutter test`, and then trace why the change appears. Understanding a project grows by following one behavior at a time, not by memorizing every file.
