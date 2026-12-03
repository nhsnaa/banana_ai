# Evaluation artifacts

Everything here was produced by `tools/eval_tflite.py` against the model that ships
in `assets/` — not against a training checkpoint. Model sha256 and tensor contract
are inside each JSON, so an artifact can be matched to a file.

| Tag | Data | n | Accuracy | Purpose |
|---|---|---|---|---|
| `test_nearest` | Roboflow `test/` split | 176 | **91.48%** | headline result, app-identical preprocessing |
| `test_bilinear` | same images | 176 | 91.48% | shows the sampler is irrelevant when inputs are already 224×224 |
| `camera_sim` | test images upscaled to 1280 px, then app downscale | 176 | 90.91% | cost of the resize path a phone photo actually takes |
| `external_nearest` | `Banana_validation_photos` (real photos, 2 classes) | 14 | 100% | indicative field check, 95% CI 78.5–100% |
| `external_bilinear` | same 14 photos | 14 | 100% | calibration differs (ECE 0.083 vs 0.121); accuracy does not |

Per tag: `eval_<tag>.json` (full record), `eval_<tag>.md` (report-ready table),
`per_class_<tag>.csv`, `confusion_<tag>.png`.

## How to read these honestly

- **Reproduced independently.** A second run, in a separate virtualenv on a
  different machine (Python 3.14.0 instead of 3.14.9), returned identical
  accuracy, macro F1, top-3 accuracy, ECE and confusion matrix. Only the latency
  figure moved (54.1 ms vs 76.9 ms mean), which is why latency is reported as a
  range and never as a model property. The committed artifacts are the first run;
  re-running overwrites only the timestamp and the timing lines.

- The test split was inspected during development. **91.48% is an optimistic
  bound**, not a blind hold-out. `docs/limitations.md` §1.
- 224-native test images understate the app's real input condition; the
  `camera_sim` row exists precisely to quantify that gap (§2).
- `external_*` covers 2 of 6 classes and 14 images. It proves the pipeline handles
  non-224 photos, not that field accuracy is 100%.
- Latency is desktop CPU, 4 threads. Not a phone measurement (§6).
- Macro F1 over six labels is only meaningful when every class occurs; the
  external runs therefore also report `macro_f1_present_classes`.
