# Model card — BananaID variety classifier

## Model details

| Field | Value |
|---|---|
| Purpose | Identify six Malaysian banana categories from one still photo |
| Architecture | ResNet50 (ImageNet weights) with a frozen-then-fine-tuned classification head, built with Keras in Google Colab |
| Artifact | `assets/bananaid_resnet50.tflite`, float32, ~90.6 MB |
| Runtime | TensorFlow Lite via `tflite_flutter` (Android), isolate interpreter |
| Labels (fixed order) | `Cavendish`, `Pisang Mas`, `Pisang Raja Udang`, `Pisang Shaba`, `Pisang Tanduk`, `non-banana` |
| Input contract | `serving_default_rgb_0_to_255:0`, float32 `[1, 224, 224, 3]`, RGB, raw 0–255 |
| Output | float32 `[1, 6]`, softmax probabilities (sums to 1.0) |
| Training pipeline | `training/BananaID_Clean_Training_Pipeline.ipynb` |
| Split record | `dataset/split_manifest.csv` (+ `dataset/README.md`) |

The input tensor name is the important detail: the graph performs its own rescale
and backbone preprocessing, so the app must hand it **RGB 0–255**. Normalising to
0–1 or −1–1 before the model would silently degrade accuracy.

## Intended use

- Classroom, demo and FYP evaluation; a consumer helper app for curious users.
- Assisting a person who already knows bananas; the score is presented as a model
  score with an explicit "Review suggested" state below 70%.

**Out of scope:** commercial grading, pricing, or export decisions; varieties not
in the six labels; ripeness as a measurement (the app only shows Gemini's visual
guess); photos with heavy occlusion, extreme lighting, or more than one variety in
frame.

## Training data

- 1,237 training images (203–208 per class), 353 validation, 176 test — Roboflow
  export `Banana-Species-Detection.v1-experiment-a.folder`.
- Classes are near-balanced by construction, which is **not** how a phone camera
  sees the world (most photos contain one banana on a plain surface).
- Augmentation for the shipped model: horizontal flip (Experiment B).
- Seed 42; 224×224 input; batch 32; 20 epochs; Colab GPU.
- Test images were inspected during earlier experiments while choosing
  augmentations and architectures, so the test split is book-keeping, not a blind
  hold-out.

## Measured performance (the shipped `.tflite`, not the checkpoint)

Evaluated with `tools/eval_tflite.py` on the 176-image test split, using the app's
exact preprocessing path:

| Metric | Value |
|---|---|
| Accuracy | **91.48%** (161/176), 95% CI 86.4–94.8% |
| Macro F1 | 91.40% |
| Weighted F1 | 91.43% |
| Top-3 accuracy | 100% |
| ECE (15 bins) | 0.0568 — mild over-confidence |
| Latency, desktop CPU, 4 threads | 76.9 ms mean (measured here, **not** on a phone) |

Per class (precision / recall / F1, support):

| Class | P | R | F1 | n |
|---|---|---|---|---|
| Cavendish | 89.7% | 89.7% | 89.7% | 29 |
| Pisang Mas | 85.2% | 79.3% | 82.1% | 29 |
| Pisang Raja Udang | 89.7% | 89.7% | 89.7% | 29 |
| Pisang Shaba | 100% | 96.7% | 98.3% | 30 |
| Pisang Tanduk | 87.5% | 93.3% | 90.3% | 30 |
| non-banana | 96.7% | 100% | 98.3% | 29 |

15 of 176 errors. Pisang Mas is the weak class (6 misses, mostly absorbed by
Cavendish, Raja Udang and Tanduk); `non-banana` is never confused, so unrelated
photos are rejected rather than forced into a variety.

Full artifacts: `reports/eval_test_nearest.{json,md}`, `reports/per_class_test_nearest.csv`,
`reports/confusion_test_nearest.png`.

### Two honest comparisons

| Condition | Accuracy | Note |
|---|---|---|
| Keras *validation* split, ResNet50 (shown in-app) | 92.07% | validation, **not** test |
| Keras *test* split, ResNet50 (notebook stage 10) | 91.48% | one pass, after model selection |
| Shipped `.tflite`, same test split, app preprocessing | 91.48% | export reproduces the Keras test result exactly |
| Shipped `.tflite`, 224 test images upscaled to 1280 then downscaled by the app sampler | 90.91% | −0.57 pp, the resize path the app actually performs |
| 14 real phone photos (960–1280 px), 2 classes only | 100% (14/14) | 95% CI 78.5–100%, indicative only |

The notebook's own parity check reported a 0.000000 maximum difference between
the Keras and TFLite outputs, and this independent evaluation agrees: 91.48% from
the `.tflite` equals the 91.48% the Keras test pass recorded. Treat 92.07% as a
validation figure — it is not comparable to the test numbers.

The test export is 224×224 already, so nearest and bilinear resizing produce
identical numbers there — the sampler only shows up once images arrive large, as
they do from a phone camera.

## Cost of the accuracy

| Model | TFLite size | CPU median per image | Test accuracy (176 images) | Macro F1 |
|---|---|---|---|---|
| MobileNetV3Small | 3.87 MB | 5.90 ms | 85.80% | 85.65% |
| ResNet50 (shipped) | 90.64 MB | 106.09 ms | 91.48% | 91.40% |

Sizes and timings are the notebook stage 12 benchmark. The accuracy columns are
measured here, by `tools/eval_tflite.py`, on the same 176 test images and the same
preprocessing as the app (`reports/eval_mobilenetv3small_test.json`).

ResNet50 buys **5.7 pp of test accuracy** over MobileNetV3Small for **23× the
download size** and ~18× the inference time. Five point seven points on 176 images
is ten photos, and it holds in both directions: MobileNetV3Small is worse on
Pisang Mas (F1 77.8 vs 82.1) and Pisang Shaba (recall 76.7 vs 96.7), while both
models keep non-banana recall at 29/29. That trade-off is a deliberate choice for
a demo app, not a free win: quantising the ResNet50 export and re-measuring is the
obvious next optimisation.

Both exports were checked for their input contract before the comparison was
trusted: each expects raw 0-255 values and collapses to chance (16.7%) under 0-1
or -1..1 scaling, so both graphs bake in their own rescaling and share one label
order.

## Caveats

1. Single dataset, likely sourced from web images rather than field photos.
2. Test split inspected during development; treat 91.48% as an optimistic bound.
3. No field evaluation with real users yet — the in-app feedback is stored but not
   analysed into an accuracy figure.
4. Raw softmax is shipped uncalibrated; ECE 0.0568 means scores above 90% are
   usually right but not to the stated probability.
5. Latency figures come from a desktop CPU, not the target phone.

## How to reproduce

```bash
python tools/prepare_dataset.py --zip "<Roboflow v1-experiment-a zip>" --strict
python tools/eval_tflite.py --data "<same zip>" --split test --tag test_nearest
```

See `tools/README.md` for the environment. The evaluation is deterministic: no
augmentation, no sampling, fixed label order, manifest pinned by sha256.
