# Limitations and threats to validity

Written to be lifted into the report's Limitations chapter. Every claim below is
checkable against a file in this repository.

## 1. The evaluation set is not blind

The 176 test images were inspected during earlier experiments while choosing
augmentations and architectures. The split is recorded honestly
(`dataset/split_manifest.csv`) but it is not a pristine hold-out, so **91.48% is an
optimistic bound**, not an unbiased estimate of field accuracy.

*Fix if there is time:* collect a fresh set of photos that were never viewed
during development, classify them once, and report that number separately.

## 2. The test set does not resemble a phone camera

Every image in the export is already 224×224, while the app receives 960–4000 px
photos and downscales them with nearest-neighbour sampling. Nearest and bilinear
resizing therefore score identically on the test split (91.48% both) — the
condition the app actually faces is not represented.

Measured proxy: upscaling the test images to 1280 px before the app's downscale
costs **0.57 pp** (91.48% → 90.91%) and raises ECE from 0.0568 to 0.0638. Small,
but it shows the sampler is not free.

*Fix:* add real phone photos to the evaluation set (the 14 available are far too
few) and consider bilinear/average downscaling in `banana_classifier_tflite.dart`.

## 3. Class balance is synthetic

Training data is 203–208 images per class. A phone camera roll is not: most
photos contain one banana on a plain surface, and `non-banana` inputs are
unbounded in variety. Precision on `non-banana` (96.7%) is therefore measured
against 29 curated negatives, not against the long tail of real-world images.

## 4. Scores are uncalibrated

ECE is 0.0568, so the app's percentage is a model score whose magnitude should not
be read as a probability. The "Review suggested" threshold (<70%) is a product
decision, not a calibrated abstain boundary.

*Fix:* temperature scaling fitted on the validation split (353 images), then
report accuracy-vs-coverage curves for abstain thresholds.

## 5. Accuracy is not the same as usefulness

No field study exists: the in-app feedback (correct / not correct / unsure plus a
suggested label) is stored in SQLite and Firestore, but nothing aggregates it into
a measured figure. A "31 of 34 scans confirmed correct" table would be far more
persuasive to an examiner than a test-split number.

## 6. Latency was measured on a desktop, not the phone

76.9 ms mean, 4 threads, this Windows machine. The Android device used for manual
testing is untested here; expect different numbers, and measure before quoting any
figure in the report.

## 7. Single dataset, single architecture family

All training images come from one Roboflow export of web-style photos. ResNet50
was chosen because it scored best on this data (Keras 92.07% vs MobileNetV2
89.80% vs MobileNetV3Small 84.99%), which also means the comparison is
dataset-specific: on real phone photos the ranking of architectures is unknown.

## 8. The Gemini path is unevaluated

Gemini's suggestion is not scored anywhere in this repository and must be excluded
from every accuracy claim. It is a second opinion shown beside the on-device
result, nothing more.

## 9. Scope the report should not overclaim

- Ripeness is not measured; the app shows Gemini's visual estimate with a
  disclaimer.
- The app identifies six categories. It is not a general banana taxonomist.
- No server or cloud inference is used; the FastAPI prototype in an earlier folder
  returned mock predictions and is excluded from the architecture and from the
  evaluation.
- The interface is English-only.

## 10. Reproducibility gaps that remain

- The Colab notebook records seed 42 and the split, but not the TensorFlow/Keras
  versions that produced the export.
- Model weights are the only record of training; retraining will not reproduce the
  same file bit-for-bit.
- The dataset archive is not committed (licensing and size). `dataset/README.md`
  records its sha256 so the exact archive can be identified later.
