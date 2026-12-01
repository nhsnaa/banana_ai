# BananaID

A Flutter app that identifies Malaysian banana varieties from a photo using an
on-device TensorFlow Lite model, with optional cloud second opinion, sign-in and
synced scan history.

Final Year Project (FYP) prototype. It is a working app, not a published product;
the limitations section below is part of the submission, not small print.

## What it does

- **Photo identification** — pick or capture an image; a bundled ResNet50 model
  returns the variety, a score, the top-3 alternatives, and a `non-banana` reject
  class so unrelated photos are not forced into a banana label.
- **Explicit uncertainty** — below 70% the result is marked *Review suggested*
  instead of presented as an answer.
- **Offline history** — scans are stored in SQLite and optionally mirrored to
  Firestore per account, so a reinstall can repopulate history after sign-in.
- **Reference library** — curated guide for each supported variety: traits,
  ripeness, uses.
- **Feedback capture** — correct / not correct / unsure, plus a suggested label,
  stored with the scan. It records evidence for a future model revision; it does
  **not** retrain or alter the running model.
- **Gemini second opinion** (optional) — an independent suggestion and visual
  ripeness note. Gated on an API key; the app works fully without it.
- **Model performance screen** — documented evaluation results and dataset counts.

## Architecture

| Layer | Location | Responsibility |
|---|---|---|
| Screens | `lib/src/screens/` | `main_shell` coordinates tabs, history and cloud sync; `scan_screen` requests inference; `result_screen` displays a result |
| Services | `lib/src/services/` | `banana_classifier_tflite` (native inference), `scan_history_store` (SQLite), `scan_cloud_sync_service` (Firestore), `auth_service` (Firebase Auth), `gemini_banana_service` (Gemini API) |
| Models / data | `lib/src/models/`, `lib/src/data/` | Dart data objects and the curated variety content |
| Platform variants | `banana_classifier.dart` | Conditional export: TFLite on native, `UnsupportedError` on web — the web build never fabricates a prediction |

`CODE_GUIDE.md` walks the same structure in prose and is the best entry point for
reading the code.

## The model

| Property | Value |
|---|---|
| File | `assets/bananaid_resnet50.tflite` (~90.6 MB) |
| Input | 224 × 224 RGB, values 0–255; the graph rescales internally (input tensor `rgb_0_to_255`) |
| Output | 6 scores: Cavendish, Pisang Mas, Pisang Raja Udang, Pisang Shaba, Pisang Tanduk, non-banana |
| Runtime | `tflite_flutter` via an isolate interpreter, so inference does not block the UI |

Class order is fixed in `banana_classifier_tflite.dart` and must match the
training order used for the export; changing one without the other silently
mislabels every result.

Dataset used for training: 6 classes, **1,237 train / 353 validation / 176 test**
images (per-class counts are listed in the app's Model performance screen).

## Running the app

Requirements: Flutter with Dart SDK `^3.7.2`, an Android device or emulator.

```bash
flutter pub get

# Firebase: add your own android/app/google-services.json (not committed)

# Optional Gemini key — copy the example file and fill it in
cp .env.local.example.json .env.local.json

flutter run --dart-define-from-file=.env.local.json
```

Without a key the Gemini card simply reports that it is not configured; nothing
else in the app depends on it. The web build starts, but photo identification is
reported as available only in the mobile app.

## Checks

```bash
flutter analyze   # currently reports no issues
flutter test      # 4 files, 9 tests: preferences, Gemini parsing, result-screen states
flutter build apk --release
```

## Results

Measured on the **shipped** `.tflite` file — not the Keras checkpoint — over the
176-image test split, using the same preprocessing the app performs:

| Metric | Value |
|---|---|
| Accuracy | **91.48%** (161/176), 95% CI 86.4–94.8% |
| Macro F1 | 91.40% |
| Top-3 accuracy | 100% |
| ECE (15 bins) | 0.0568 (mild over-confidence) |
| Latency, desktop CPU, 4 threads | 76.9 ms mean |

For reference, the Keras **validation** results that selected the architecture were
MobileNetV3Small 84.99%, MobileNetV2 89.80%, ResNet50 92.07%. Those are validation
numbers and are not comparable to the test figures above; the one Keras test run
(ResNet50) recorded 91.48% / 91.40% macro F1, which the exported `.tflite` matches
exactly.

Artifacts, per-class tables and the confusion matrix live in `reports/`;
`docs/model_card.md` is the polished summary. Reproduce with:

```bash
python tools/prepare_dataset.py --zip "<Roboflow export>" --strict
python tools/eval_tflite.py --data "<same zip>" --split test --tag test_nearest
```

Three caveats matter as much as the headline number, and all three are argued in
`docs/limitations.md`:

1. Test images were inspected during earlier experiments, so 91.48% is an
   optimistic bound rather than a blind hold-out.
2. The test images are already 224×224; a phone photo is not. Simulating the
   app's downscale costs 0.57 pp (90.91%).
3. The 14 real phone photos available classify correctly, but 14 images across two
   classes is indicative only.

## Limitations

- No server component: inference runs on the device and no FastAPI backend is
  used. An early FastAPI prototype is kept outside this repository as an
  abandoned experiment; it returned mock predictions and is excluded from the
  evaluation.
- The app does not estimate ripeness from the image; Gemini's ripeness note is a
  visual suggestion, not a measurement.
- 90 MB of model weights dominate install size; quantising and comparing against
  the smaller MobileNet variants is future work.
- English interface only.
- The Gemini API key is supplied at build time for this prototype. A production
  version would proxy those requests so the key never ships with the app.

## Repository layout

```
lib/        application code (screens, services, models, data, theme, widgets)
test/       widget and unit tests
assets/     model + variety images
tools/      split recorder and .tflite evaluation scripts
dataset/    split_manifest.csv + provenance note (images are not committed)
reports/    evaluation artifacts for the shipped model
training/   Colab notebook that produced the model
docs/       model card and limitations chapter
android/ ios/ web/ windows/ macos/ linux/   platform shells
CODE_GUIDE.md   how the pieces fit together
```

Start with `docs/model_card.md` for the model, `docs/limitations.md` before
quoting any number, and `CODE_GUIDE.md` before changing code.
