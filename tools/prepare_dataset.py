"""Verify the Roboflow export and write a deterministic split manifest.

The exported zip is the source of truth for the train/valid/test split that the
Keras experiments and the app's Model performance screen refer to. This script
does not invent a split: it records the one inside the archive, byte for byte
(sha256 per image), so an evaluation can be reproduced later.

Usage:
    python tools/prepare_dataset.py \
        --zip "C:/path/Banana-Species-Detection.v1-experiment-a.folder (1).zip" \
        --out dataset/split_manifest.csv

Writes the manifest plus dataset/README.md with the archive hash and counts.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import os
import zipfile
from collections import Counter, defaultdict

EXPECTED = {
    # class: (train, valid, test) — matches the table in
    # lib/src/screens/model_performance_screen.dart (_datasetCounts).
    "Cavendish": (203, 58, 29),
    "Pisang Mas": (207, 59, 29),
    "Pisang Raja Udang": (206, 59, 29),
    "Pisang Shaba": (207, 59, 30),
    "Pisang Tanduk": (208, 59, 30),
    "non-banana": (206, 59, 29),
}
IMAGE_EXT = (".jpg", ".jpeg", ".png", ".webp")
SPLITS = ("train", "valid", "test")


def file_sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--zip", required=True, help="Roboflow folder export")
    ap.add_argument("--out", default="dataset/split_manifest.csv")
    ap.add_argument("--strict", action="store_true",
                    help="fail if per-class counts differ from the app's table")
    args = ap.parse_args()

    with open(args.zip, "rb") as fh:
        zip_bytes = fh.read()
    zip_hash = file_sha256(zip_bytes)

    rows: list[tuple[str, str, str, str, str]] = []
    counts: dict[str, Counter] = defaultdict(Counter)

    with zipfile.ZipFile(io.BytesIO(zip_bytes)) as zf:
        for name in sorted(zf.namelist()):
            if not name.lower().endswith(IMAGE_EXT):
                continue
            parts = name.split("/")
            if len(parts) < 3:
                continue
            split, cls = parts[0], parts[1]
            if split not in SPLITS:
                continue
            data = zf.read(name)
            rows.append((split, cls, name, file_sha256(data), str(len(data))))
            counts[cls][split] += 1

    unknown = sorted(set(counts) - set(EXPECTED))
    if unknown:
        print(f"ERROR: unexpected class folders: {unknown}")
        return 2

    mismatches = []
    print(f"{'class':22s} {'train':>6s} {'valid':>6s} {'test':>6s}")
    for cls in EXPECTED:
        got = tuple(counts[cls][s] for s in SPLITS)
        want = EXPECTED[cls]
        flag = "" if got == want else f"   <-- expected {want}"
        if got != want:
            mismatches.append((cls, got, want))
        print(f"{cls:22s} {got[0]:6d} {got[1]:6d} {got[2]:6d}{flag}")
    totals = tuple(sum(counts[c][s] for c in EXPECTED) for s in SPLITS)
    print(f"{'TOTAL':22s} {totals[0]:6d} {totals[1]:6d} {totals[2]:6d}")

    if mismatches and args.strict:
        print(f"ERROR: {len(mismatches)} class count mismatch(es); see above.")
        return 3

    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "w", newline="", encoding="utf-8") as fh:
        writer = csv.writer(fh)
        writer.writerow(["split", "class", "path_in_zip", "sha256", "bytes"])
        writer.writerows(rows)
    print(f"\nmanifest: {args.out}  ({len(rows)} images)")
    print(f"zip sha256: {zip_hash}")

    readme = os.path.join(os.path.dirname(args.out) or ".", "README.md")
    with open(readme, "w", encoding="utf-8") as fh:
        fh.write(
            "# Dataset split provenance\n\n"
            f"Source archive: `{os.path.basename(args.zip)}`\n\n"
            f"- sha256: `{zip_hash}`\n"
            f"- images: {len(rows)} ({totals[0]} train / {totals[1]} valid / {totals[2]} test)\n"
            "- classes: " + ", ".join(f"`{c}`" for c in EXPECTED) + "\n\n"
            "`split_manifest.csv` lists every image as it appears in the archive "
            "(`path_in_zip`), with its sha256 and byte size. The split was created "
            "in Roboflow before training; this file records it rather than "
            "re-defining it.\n\n"
            "## Caveat that belongs in the report\n\n"
            "Test images were inspected during earlier experiments while choosing "
            "augmentations and architectures. The split is therefore an "
            "honest bookkeeping record, not a pristine blind hold-out. Say so "
            "wherever these numbers are quoted.\n"
        )
    print(f"provenance note: {readme}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
