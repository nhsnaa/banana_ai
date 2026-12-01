# Evaluation — `bananaid_resnet50.tflite` on `external_bilinear`

- images used: **14** (skipped 0)
- preprocessing: RGB 224x224, raw 0–255, **bilinear** resize
- model sha256: `5132bec7c0e925bb…` (90.6 MB)

| metric | value |
|---|---|
| Accuracy | 100.00% |
| Macro F1 | 33.33% |
| Macro F1 (classes present: 2/6) | 100.00% |
| Weighted F1 | 100.00% |
| Top-3 accuracy | 100.00% |
| ECE (15 bins) | 0.0825 |
| Latency mean / p95 | 51.5 ms / 54.2 ms |

| class | precision | recall | F1 | support |
|---|---|---|---|---|
| Cavendish | 100.0% | 100.0% | 100.0% | 1 |
| Pisang Mas | 0.0% | 0.0% | 0.0% | 0 |
| Pisang Raja Udang | 0.0% | 0.0% | 0.0% | 0 |
| Pisang Shaba | 0.0% | 0.0% | 0.0% | 0 |
| Pisang Tanduk | 100.0% | 100.0% | 100.0% | 13 |
| non-banana | 0.0% | 0.0% | 0.0% | 0 |

![confusion](confusion_external_bilinear.png)
