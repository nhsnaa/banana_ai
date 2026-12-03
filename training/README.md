# Training provenance

`BananaID_Clean_Training_Pipeline.ipynb` is the notebook that produced the model
shipped in `assets/bananaid_resnet50.tflite`. It was run in Google Colab; the copy
here is the source of record, not a cleaned-up rewrite.

## What the notebook does

| Stage | Cell | Purpose |
|---|---|---|
| 1–2 | setup | mount Drive, set `SEED = 42`, `IMG_SIZE = (224, 224)`, `BATCH_SIZE = 32`, `EPOCHS = 20` |
| 3–4 | data | extract the Roboflow zip, locate `train/valid/test`, assert class folders and counts |
| 5 | preprocessing | per-backbone `preprocess_input` (MobileNetV2, MobileNetV3Small, ResNet50) |
| 6–7 | model | transfer-learning head on a frozen backbone, one repeatable run, scored on validation |
| 8–9 | comparison | augmentation policies, then `MobileNetV2` / `MobileNetV3Small` / `ResNet50` on the chosen policy |
| 10 | test | the selected model is evaluated **once** on the test split |
| 11 | save | weights, `bananaid_labels.txt`, metrics to Drive |
| 12 | app-ready export | builds the inference model and verifies preprocessing parity |
| 13 | TFLite export | float TFLite export and input-contract check (`rgb_0_to_255`, `[1,224,224,3]`, float32) |
| 15 | labels | downloads `bananaid_labels.txt` for the app |

Results recorded by that run: MobileNetV3Small 84.99%, MobileNetV2 89.80%,
**ResNet50 92.07%** (test split). ResNet50 was kept because it scored highest on
this dataset — the same numbers the app's Model performance screen shows.

## Dataset

The notebook expects the archive at a Drive path ending in
`Banana-Species-Detection.v1-experiment-a.folder.zip` and refuses to train if the
class folders or counts differ from:

```
Cavendish            203 / 58 / 29
Pisang Mas           207 / 59 / 29
Pisang Raja Udang    206 / 59 / 29
Pisang Shaba         207 / 59 / 30
Pisang Tanduk        208 / 59 / 30
non-banana           206 / 59 / 29
                    1237 / 353 / 176
```

The archive itself is not committed (size and licensing). `dataset/README.md`
records its sha256, and `tools/prepare_dataset.py` re-checks these counts against
whichever archive is passed to it.

## Reproducing a retrain

1. Put the archive in Google Drive (any folder; update `DATASET_ZIP`).
2. Run the notebook top to bottom on a GPU runtime. Seed is fixed, so the split
   and augmentation are repeatable even though the floating-point result is not
   bit-identical.
3. Stage 13 writes the `.tflite`. Copy it to `assets/`, keep the same filename or
   update `_modelPath` in `lib/src/services/banana_classifier_tflite.dart`.
4. Confirm the export's label order matches `bananaid_labels.txt` **and**
   `_modelLabels` in that Dart file. A mismatch mislabels every result without
   any error.
5. Do not change preprocessing on the Dart side: the graph takes RGB 0–255 and
   rescales internally. Verify with `python tools/eval_tflite.py` — a correct
   export should land near the Keras test accuracy, a broken one collapses to
   chance.

## Numbers this run printed (verbatim)

Copy from this table, not from memory or an older draft:

| Stage | Printed output |
|---|---|
| 8 — augmentation | `Selected augmentation from validation: B_horizontal_flip` |
| 9 — architectures, validation accuracy | ResNet50 `92.067989` · MobileNetV2 `89.801700` · MobileNetV3Small `84.985836` |
| 9 — selection | `Selected final architecture from validation: ResNet50` |
| 10 — test, one pass | `Final test accuracy: 91.48%` · `Final test macro F1: 91.40%` |
| 12 — benchmark | Model · TFLite size (MB) · CPU median (ms/image): MobileNetV3Small `3.87` / `5.90`; ResNet50 `90.64` / `106.09` |

The three architecture figures are **validation** accuracy; ResNet50 was chosen on them,
and only then did the selected model make the single test pass. The app's Model performance
screen shows the same numbers under a "validation" label, and evaluating the shipped
`.tflite` locally reproduces the test figures exactly (`reports/eval_test_nearest.json`).

Note on size: `90.64` is decimal MB as printed by the notebook. The file itself is
95,045,748 bytes = 90.6 MiB, which is the figure used in the app and the README.

## Known gaps

- The notebook writes its export as `bananaid_selected_model.tflite`; the file in
  `assets/` is that export **renamed** to `bananaid_resnet50.tflite` so the backbone
  is visible in the repository. Identity is supported by the evaluation, not by a
  stored hash: the shipped file scores 91.48% on the same test split the notebook
  recorded 91.48% on.
- TensorFlow/Keras versions were not recorded by the run; pin them next time
  (`pip freeze` into `training/requirements-lock.txt`).
- The notebook has no dataset-hash check for the archive itself; only the counts
  are asserted.
- No checkpoint resume: a retrain always starts from ImageNet weights.
