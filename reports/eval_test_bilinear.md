# Evaluation — `bananaid_resnet50.tflite` on `test_bilinear`

- images used: **176** (skipped 0)
- preprocessing: RGB 224x224, raw 0–255, **bilinear** resize
- model sha256: `5132bec7c0e925bb…` (90.6 MB)

| metric | value |
|---|---|
| Accuracy | 91.48% |
| Macro F1 | 91.40% |
| Weighted F1 | 91.43% |
| Top-3 accuracy | 100.00% |
| ECE (15 bins) | 0.0568 |
| Latency mean / p95 | 76.6 ms / 89.9 ms |

| class | precision | recall | F1 | support |
|---|---|---|---|---|
| Cavendish | 89.7% | 89.7% | 89.7% | 29 |
| Pisang Mas | 85.2% | 79.3% | 82.1% | 29 |
| Pisang Raja Udang | 89.7% | 89.7% | 89.7% | 29 |
| Pisang Shaba | 100.0% | 96.7% | 98.3% | 30 |
| Pisang Tanduk | 87.5% | 93.3% | 90.3% | 30 |
| non-banana | 96.7% | 100.0% | 98.3% | 29 |

![confusion](confusion_test_bilinear.png)
