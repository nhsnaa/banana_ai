# Evaluation tools

Two scripts, no framework: they measure the `.tflite` that ships in the app, using
the same preprocessing the app uses.

## Environment

Only needed for evaluation, not to build the app:

```bash
python -m venv .venv-eval
.venv-eval/Scripts/python -m pip install ai-edge-litert pillow numpy   # Windows
# .venv-eval/bin/python -m pip install ai-edge-litert pillow numpy     # macOS/Linux
```

`ai-edge-litert` publishes a wheel for Python 3.14, so the system interpreter can
be used in a venv without touching it.

## 1. Record the split

```bash
python tools/prepare_dataset.py \
  --zip "<path>/Banana-Species-Detection.v1-experiment-a.folder (1).zip" \
  --out dataset/split_manifest.csv --strict
```

- Verifies per-class counts against the table in `lib/src/screens/model_performance_screen.dart`.
- Writes one row per image: split, class, path inside the archive, sha256, bytes.
- Writes `dataset/README.md` with the archive hash and the leakage caveat.

`--strict` fails the run on any count mismatch, so a wrong archive cannot silently
produce a different evaluation.

## 2. Evaluate the model

```bash
# held-out split inside the archive, app-identical preprocessing
python tools/eval_tflite.py \
  --data "<same zip>" --split test --resize nearest \
  --model assets/bananaid_resnet50.tflite \
  --out reports --tag test_nearest

# a folder tree of <class>/<image> (real phone photos, ad-hoc checks)
python tools/eval_tflite.py --data "C:/path/Banana_validation_photos" \
  --out reports --tag external_nearest
```

Options worth knowing:

| Flag | Default | Why |
|---|---|---|
| `--resize` | `nearest` | `nearest` matches the app; `bilinear`/`bicubic`/`lanczos` show sampler sensitivity |
| `--threads` | 4 | interpreter threads; latency figures are only comparable at a fixed value |
| `--split` | — | required in zip mode; `train`/`valid`/`test` |
| `--tag` | derived | suffix for the four output files |

## Outputs, per tag

| File | Content |
|---|---|
| `eval_<tag>.json` | everything: model sha256, tensor contract, metrics, per-class, confusion matrix, calibration bins, predicted distribution, environment |
| `eval_<tag>.md` | the same summary as a table, ready to paste into the report |
| `per_class_<tag>.csv` | precision / recall / F1 / support / tp / fp / fn |
| `confusion_<tag>.png` | 6×6 matrix heat map, green = correct |

## What the numbers mean

- **Accuracy / macro F1** are computed over all six labels. When a sample contains
  only some classes (e.g. a 14-photo spot check), `macro_f1_present_classes` adds
  the figure over classes that actually occur — otherwise a perfect run scores
  33% because four classes have zero support.
- **ECE (15 bins)** compares stated confidence against hit rate. 0.0568 means mild
  over-confidence, so the percentage shown on screen is a score, not a calibrated
  probability.
- **Latency** is per `invoke()` on this machine's CPU, excluding decoding. It is
  not a phone measurement and should be labelled as such in the report.
- **Top-3 accuracy** is what the alternatives list in the app can deliver; it was
  100% on the test split, so the correct class is always in the top three.
