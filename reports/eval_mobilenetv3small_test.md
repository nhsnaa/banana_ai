# Evaluation — `bananaid_mobilenetv3small_benchmark.tflite` on `mobilenetv3small_test`

- images used: **176** (skipped 0)
- preprocessing: RGB 224x224, raw 0–255, **nearest** resize
- model sha256: `6cc5bc7e6e597126…` (3.9 MB)

| metric | value |
|---|---|
| Accuracy | 85.80% |
| Macro F1 | 85.65% |
| Weighted F1 | 85.64% |
| Top-3 accuracy | 97.16% |
| ECE (15 bins) | 0.0660 |
| Latency mean / p95 | 1.9 ms / 2.4 ms |

| class | precision | recall | F1 | support |
|---|---|---|---|---|
| Cavendish | 81.2% | 89.7% | 85.2% | 29 |
| Pisang Mas | 84.0% | 72.4% | 77.8% | 29 |
| Pisang Raja Udang | 79.4% | 93.1% | 85.7% | 29 |
| Pisang Shaba | 95.8% | 76.7% | 85.2% | 30 |
| Pisang Tanduk | 83.3% | 83.3% | 83.3% | 30 |
| non-banana | 93.5% | 100.0% | 96.7% | 29 |

![confusion](confusion_mobilenetv3small_test.png)
