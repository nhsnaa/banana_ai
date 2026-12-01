"""Evaluate the *shipped* .tflite model — not the Keras checkpoint.

Runs the exact preprocessing the Flutter app uses (RGB, 224x224, nearest-neighbour
resize, raw 0-255 values), because the export bakes the rescale into the graph
(input tensor `rgb_0_to_255`). A bilinear variant is available for comparison, so
any preprocessing mismatch shows up as a measurable difference instead of a guess.

Usage (held-out split inside the Roboflow archive):
    python tools/eval_tflite.py \
        --data "C:/path/Banana-Species-Detection.v1-experiment-a.folder (1).zip" \
        --manifest dataset/split_manifest.csv --split test \
        --model assets/bananaid_resnet50.tflite \
        --out reports --tag test

Usage (external photos in a folder tree of <class>/<image>):
    python tools/eval_tflite.py --data "C:/path/Banana_validation_photos" \
        --model assets/bananaid_resnet50.tflite --out reports --tag external

Outputs (per tag): eval_<tag>.json, eval_<tag>.md, per_class_<tag>.csv,
confusion_<tag>.png.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import os
import platform
import sys
import time
import zipfile
from collections import defaultdict
from datetime import datetime, timezone

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from ai_edge_litert.interpreter import Interpreter

LABELS = [
    "Cavendish",
    "Pisang Mas",
    "Pisang Raja Udang",
    "Pisang Shaba",
    "Pisang Tanduk",
    "non-banana",
]
IMAGE_EXT = (".jpg", ".jpeg", ".png", ".webp")
RESAMPLE = {"nearest": Image.NEAREST, "bilinear": Image.BILINEAR,
            "bicubic": Image.BICUBIC, "lanczos": Image.LANCZOS}


def sha256_path(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def canon_label(name: str) -> str | None:
    """Map a folder name to the model's label spelling."""
    low = name.strip().lower()
    for label in LABELS:
        if label.lower() == low:
            return label
    if low in ("mas pisang",):
        return "Pisang Mas"
    return None


def collect_from_zip(zip_path: str, manifest: str, split: str):
    rows = []
    with open(manifest, newline="", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            if row["split"] == split:
                rows.append((canon_label(row["class"]), row["path_in_zip"]))
    rows = [(c, p) for c, p in rows if c]
    with zipfile.ZipFile(zip_path) as zf:
        items = [(c, p, zf.read(p)) for c, p in rows]
    return items


def collect_from_dir(root: str):
    items = []
    for cls_dir in sorted(os.listdir(root)):
        full = os.path.join(root, cls_dir)
        if not os.path.isdir(full):
            continue
        label = canon_label(cls_dir)
        if not label:
            print(f"skip folder with unknown class: {cls_dir}")
            continue
        for name in sorted(os.listdir(full)):
            if name.lower().endswith(IMAGE_EXT):
                with open(os.path.join(full, name), "rb") as fh:
                    items.append((label, name, fh.read()))
    return items


def preprocess(data: bytes, resize: str) -> np.ndarray | None:
    try:
        im = Image.open(io.BytesIO(data)).convert("RGB")
    except Exception:
        return None
    im = im.resize((224, 224), RESAMPLE[resize])
    return np.asarray(im, dtype=np.float32)[None, ...]  # raw 0-255, like the app


def softmax(z: np.ndarray) -> np.ndarray:
    if abs(float(z.sum()) - 1.0) < 1e-3 and z.min() >= 0:
        return z.astype(np.float64)
    e = np.exp(z - z.max())
    return e / e.sum()


def per_class_stats(y_true, y_pred_idx, n_classes):
    stats = []
    for i in range(n_classes):
        tp = sum(1 for t, p in zip(y_true, y_pred_idx) if t == i and p == i)
        fp = sum(1 for t, p in zip(y_true, y_pred_idx) if t != i and p == i)
        fn = sum(1 for t, p in zip(y_true, y_pred_idx) if t == i and p != i)
        support = sum(1 for t in y_true if t == i)
        prec = tp / (tp + fp) if tp + fp else 0.0
        rec = tp / (tp + fn) if tp + fn else 0.0
        f1 = 2 * prec * rec / (prec + rec) if prec + rec else 0.0
        stats.append(dict(label=LABELS[i], precision=prec, recall=rec, f1=f1,
                          support=support, tp=tp, fp=fp, fn=fn))
    return stats


def expected_calibration_error(confs, correct, bins=15):
    confs = np.asarray(confs, dtype=np.float64)
    correct = np.asarray(correct, dtype=np.float64)
    edges = np.linspace(0.0, 1.0, bins + 1)
    ece = 0.0
    table = []
    n = len(confs)
    for lo, hi in zip(edges[:-1], edges[1:]):
        mask = (confs > lo) & (confs <= hi)
        if not mask.any():
            table.append({"bin": f"{lo:.2f}-{hi:.2f}", "n": 0,
                          "accuracy": None, "confidence": None})
            continue
        acc = float(correct[mask].mean())
        conf = float(confs[mask].mean())
        ece += abs(acc - conf) * mask.sum() / n
        table.append({"bin": f"{lo:.2f}-{hi:.2f}", "n": int(mask.sum()),
                      "accuracy": acc, "confidence": conf})
    return float(ece), table


def draw_confusion(matrix, path, resize_tag):
    n = len(LABELS)
    cell, left, top = 62, 168, 132
    width, height = left + cell * n + 24, top + cell * n + 84
    img = Image.new("RGB", (width, height), (7, 20, 12))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("arial.ttf", 12)
        small = ImageFont.truetype("arial.ttf", 10)
        head = ImageFont.truetype("arialbd.ttf", 13)
    except Exception:
        font = small = head = ImageFont.load_default()

    d.text((16, 14), f"Confusion matrix — {n} classes ({resize_tag} resize)",
           font=head, fill=(246, 248, 239))
    total = sum(sum(r) for r in matrix)
    d.text((16, 36), f"n = {total} images, rows = true class, columns = predicted",
           font=small, fill=(167, 181, 165))

    peak = max(max(r) for r in matrix) or 1
    for i, label in enumerate(LABELS):
        d.text((16, top + i * cell + 22), label[:22], font=font, fill=(246, 248, 239))
    for j, label in enumerate(LABELS):
        x = left + j * cell + cell // 2
        d.text((x - 30, top - 18), label.split(" ")[-1][:9], font=small,
               fill=(167, 181, 165))

    for i in range(n):
        for j in range(n):
            value = matrix[i][j]
            ratio = value / peak
            if value == 0:
                fill = (18, 45, 24)
            elif i == j:
                fill = (56, 224, 122)
            else:
                fill = (255, int(197 * (1 - ratio * 0.55)), 51)
            x0, y0 = left + j * cell, top + i * cell
            d.rectangle([x0 + 2, y0 + 2, x0 + cell - 3, y0 + cell - 3], fill=fill)
            txt = str(value)
            tw = d.textlength(txt, font=font)
            colour = (7, 20, 12) if value else (120, 140, 120)
            d.text((x0 + (cell - tw) / 2, y0 + cell / 2 - 7), txt, font=font,
                   fill=colour)
    d.text((16, height - 40), "green = correct, amber = misclassified",
           font=small, fill=(167, 181, 165))
    img.save(path)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", required=True, help="zip export or folder of <class>/<image>")
    ap.add_argument("--manifest", default="dataset/split_manifest.csv")
    ap.add_argument("--split", default=None, help="split name for zip mode (e.g. test)")
    ap.add_argument("--model", default="assets/bananaid_resnet50.tflite")
    ap.add_argument("--resize", default="nearest", choices=sorted(RESAMPLE))
    ap.add_argument("--threads", type=int, default=4)
    ap.add_argument("--out", default="reports")
    ap.add_argument("--tag", default=None, help="output name suffix")
    args = ap.parse_args()

    tag = args.tag or args.split or os.path.basename(args.data.rstrip("\\/")).split(".")[0]
    if args.data.lower().endswith(".zip"):
        if not args.split:
            print("ERROR: --split is required with a zip archive")
            return 2
        items = collect_from_zip(args.data, args.manifest, args.split)
        source_hash = sha256_path(args.data)
    else:
        items = collect_from_dir(args.data)
        source_hash = None

    if not items:
        print("ERROR: no images found")
        return 2

    it = Interpreter(model_path=args.model, num_threads=args.threads)
    it.allocate_tensors()
    inp = it.get_input_details()[0]
    outd = it.get_output_details()[0]

    y_true, y_pred, probs, latencies, skipped = [], [], [], [], 0
    for cls, name, data in items:
        x = preprocess(data, args.resize)
        if x is None:
            skipped += 1
            continue
        it.set_tensor(inp["index"], x)
        t0 = time.perf_counter()
        it.invoke()
        latencies.append((time.perf_counter() - t0) * 1000.0)
        p = softmax(it.get_tensor(outd["index"])[0])
        probs.append(p)
        y_true.append(LABELS.index(cls))
        y_pred.append(int(p.argmax()))

    n = len(y_true)
    if n == 0:
        print("ERROR: every image failed to decode")
        return 2

    correct = [int(t == p) for t, p in zip(y_true, y_pred)]
    acc = sum(correct) / n
    stats = per_class_stats(y_true, y_pred, len(LABELS))
    macro_f1 = sum(s["f1"] for s in stats) / len(stats)
    present = [s for s in stats if s["support"] > 0]
    # Macro F1 over classes that actually occur in the sample. A partial-class
    # sample (e.g. a real-photo check with 2 of 6 classes) would otherwise score
    # 33% while every image is classified correctly.
    macro_f1_present = (sum(s["f1"] for s in present) / len(present)) if present else 0.0
    weighted_f1 = sum(s["f1"] * s["support"] for s in stats) / max(1, sum(s["support"] for s in stats))
    top3 = sum(1 for p, t in zip(probs, y_true) if t in np.argsort(-p)[:3]) / n
    confs = [float(max(p)) for p in probs]
    ece, calib = expected_calibration_error(confs, correct)
    matrix = [[0] * len(LABELS) for _ in LABELS]
    for t, p in zip(y_true, y_pred):
        matrix[t][p] += 1
    lat = np.asarray(latencies)

    report = {
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "model": {
            "path": args.model,
            "sha256": sha256_path(args.model),
            "bytes": os.path.getsize(args.model),
            "input": {"name": inp["name"], "shape": list(map(int, inp["shape"])),
                      "dtype": np.dtype(inp["dtype"]).name},
            "output": {"name": outd["name"], "shape": list(map(int, outd["shape"]))},
            "labels": LABELS,
            "runtime": "ai-edge-litert",
            "threads": args.threads,
        },
        "data": {
            "source": args.data,
            "source_sha256": source_hash,
            "split": args.split,
            "images_used": n,
            "images_skipped": skipped,
            "resize": args.resize,
            "preprocess": "RGB, 224x224, raw 0-255 (graph rescales internally)",
        },
        "metrics": {
            "accuracy": acc,
            "macro_f1": macro_f1,
            "macro_f1_present_classes": macro_f1_present,
            "weighted_f1": weighted_f1,
            "top3_accuracy": top3,
            "ece_15bin": ece,
            "latency_ms": {"mean": float(lat.mean()), "p50": float(np.percentile(lat, 50)),
                           "p95": float(np.percentile(lat, 95))},
        },
        "per_class": stats,
        "confusion_matrix": matrix,
        "calibration": calib,
        "predicted_distribution": {LABELS[i]: int(sum(1 for p in y_pred if p == i))
                                   for i in range(len(LABELS))},
        "environment": {"python": platform.python_version(), "platform": platform.platform()},
    }

    os.makedirs(args.out, exist_ok=True)
    json_path = os.path.join(args.out, f"eval_{tag}.json")
    with open(json_path, "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)

    csv_path = os.path.join(args.out, f"per_class_{tag}.csv")
    with open(csv_path, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["label", "precision", "recall", "f1", "support", "tp", "fp", "fn"])
        for s in stats:
            w.writerow([s["label"], f"{s['precision']:.4f}", f"{s['recall']:.4f}",
                        f"{s['f1']:.4f}", s["support"], s["tp"], s["fp"], s["fn"]])

    png_path = os.path.join(args.out, f"confusion_{tag}.png")
    draw_confusion(matrix, png_path, args.resize)

    md_path = os.path.join(args.out, f"eval_{tag}.md")
    with open(md_path, "w", encoding="utf-8") as fh:
        fh.write(f"# Evaluation — `{os.path.basename(args.model)}` on `{tag}`\n\n")
        fh.write(f"- images used: **{n}** (skipped {skipped})\n")
        fh.write(f"- preprocessing: RGB 224x224, raw 0–255, **{args.resize}** resize\n")
        fh.write(f"- model sha256: `{report['model']['sha256'][:16]}…` "
                 f"({report['model']['bytes']/1048576:.1f} MB)\n\n")
        fh.write("| metric | value |\n|---|---|\n")
        fh.write(f"| Accuracy | {acc*100:.2f}% |\n")
        fh.write(f"| Macro F1 | {macro_f1*100:.2f}% |\n")
        if len(present) < len(LABELS):
            fh.write(f"| Macro F1 (classes present: {len(present)}/{len(LABELS)}) "
                     f"| {macro_f1_present*100:.2f}% |\n")
        fh.write(f"| Weighted F1 | {weighted_f1*100:.2f}% |\n")
        fh.write(f"| Top-3 accuracy | {top3*100:.2f}% |\n")
        fh.write(f"| ECE (15 bins) | {ece:.4f} |\n")
        fh.write(f"| Latency mean / p95 | {lat.mean():.1f} ms / {np.percentile(lat,95):.1f} ms |\n\n")
        fh.write("| class | precision | recall | F1 | support |\n|---|---|---|---|---|\n")
        for s in stats:
            fh.write(f"| {s['label']} | {s['precision']*100:.1f}% | {s['recall']*100:.1f}% "
                     f"| {s['f1']*100:.1f}% | {s['support']} |\n")
        fh.write(f"\n![confusion](confusion_{tag}.png)\n")

    print(f"{tag}: acc {acc*100:.2f}%  macroF1 {macro_f1*100:.2f}%  "
          f"top3 {top3*100:.2f}%  ECE {ece:.4f}  "
          f"lat {lat.mean():.1f}ms  n={n}")
    print(f"wrote {json_path}\n      {csv_path}\n      {png_path}\n      {md_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
