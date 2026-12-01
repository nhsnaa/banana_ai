# Evaluation — `bananaid_resnet50.tflite` on `camera_sim`

- images used: **176** (skipped 0)
- preprocessing: RGB 224x224, raw 0–255, **nearest** resize
- model sha256: `5132bec7c0e925bb…` (90.6 MB)

| metric | value |
|---|---|
| Accuracy | 90.91% |
| Macro F1 | 90.92% |
| Weighted F1 | 90.93% |
| Top-3 accuracy | 100.00% |
| ECE (15 bins) | 0.0638 |
| Latency mean / p95 | 60.3 ms / 86.8 ms |

| class | precision | recall | F1 | support |
|---|---|---|---|---|
| Cavendish | 92.6% | 86.2% | 89.3% | 29 |
| Pisang Mas | 85.7% | 82.8% | 84.2% | 29 |
| Pisang Raja Udang | 89.7% | 89.7% | 89.7% | 29 |
| Pisang Shaba | 100.0% | 93.3% | 96.6% | 30 |
| Pisang Tanduk | 82.4% | 93.3% | 87.5% | 30 |
| non-banana | 96.7% | 100.0% | 98.3% | 29 |

![confusion](confusion_camera_sim.png)
