#!/usr/bin/env python3
"""Turn the two exported CSVs into the tables Chapter 4 needs.

The app writes raw evidence: one row per scan (was this identification correct?)
and one row per participant (usability ratings). Raw rows are the audit trail but
they cannot be quoted in a report, so this script reads them and writes a summary.

It reads, it never edits: both CSVs stay exactly as exported, so a marker can
re-derive every number here from the same files.

Usage
-----
    python tools/summarise_feedback.py \
        --scans  "bananaid_scan_feedback_2026-12-05T0130.csv" \
        --ratings "bananaid_feedback_2026-12-05T0130.csv" \
        --out reports/field_summary.md

Both inputs are optional. Pass only the scan file early on, when participation
has not started, and the ratings section is skipped with a note instead of a
fabricated zero.

Standard library only: no pandas, no install step.
"""
from __future__ import annotations

import argparse
import csv
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path

SCAN_COLUMNS = [
    "scan_id",
    "user_id",
    "user_name",
    "predicted_variety",
    "model_score",
    "source",
    "feedback_status",
    "corrected_label",
    "gemini_status",
    "scanned_at",
]

RATING_COLUMNS = [
    "ease_of_use",
    "accuracy",
    "usefulness",
    "satisfaction",
]

RATING_LABELS = {
    "ease_of_use": "Ease of use",
    "accuracy": "Perceived accuracy",
    "usefulness": "Usefulness",
    "satisfaction": "Satisfaction",
}

SCORE_BUCKETS = [
    ("95-100%", 95, 100),
    ("85-94%", 85, 94),
    ("70-84%", 70, 84),
    ("below 70%", 0, 69),
]


def read_rows(path: Path) -> list[dict[str, str]]:
    """Reads a CSV exported by the app, tolerating a BOM and blank lines."""
    with path.open(encoding="utf-8-sig", newline="") as handle:
        return [row for row in csv.DictReader(handle) if any(row.values())]


def as_int(value: str | None) -> int | None:
    if value is None or value == "":
        return None
    try:
        return int(float(value))
    except ValueError:
        return None


def as_float(value: str | None) -> float | None:
    """Ratings may carry decimals ("4.5"), and truncating them would silently
    pull every mean downward."""
    if value is None or value == "":
        return None
    try:
        return float(value)
    except ValueError:
        return None


def pct(part: int, whole: int) -> str:
    if whole == 0:
        return "n/a"
    return f"{100 * part / whole:.1f}%"


def scan_section(rows: list[dict[str, str]]) -> list[str]:
    out: list[str] = []
    total = len(rows)
    statuses = Counter((row.get("feedback_status") or "unanswered").strip() for row in rows)

    correct = statuses.get("correct", 0)
    incorrect = statuses.get("incorrect", 0)
    unsure = statuses.get("unsure", 0)
    unanswered = statuses.get("unanswered", 0)
    judged = correct + incorrect

    participants = {row.get("user_name") or row.get("user_id") for row in rows}
    participants.discard(None)

    out.append("## Field evidence (per-scan feedback)\n")
    out.append(
        f"- Scans recorded: **{total}** across **{len(participants)}** participant(s)\n"
        f"- Answers: {correct} correct, {incorrect} incorrect, {unsure} not sure, "
        f"{unanswered} unanswered\n"
        f"- **User-judged accuracy: {pct(correct, judged)}** ({correct} of {judged} judged)\n"
        f"- \"Not sure\" rate: {pct(unsure, total)} of all scans\n"
    )
    if judged < 20:
        out.append(
            f"\n> Only {judged} judged scan(s). Treat every figure below as indicative "
            "until that number is larger.\n"
        )

    # Where the model and the user disagree
    confusions = Counter(
        (
            (row.get("predicted_variety") or "unknown").strip(),
            (row.get("corrected_label") or "unspecified").strip(),
        )
        for row in rows
        if (row.get("feedback_status") or "").strip() == "incorrect"
    )
    if confusions:
        out.append("\n### Confusions reported by users\n")
        out.append("| Model said | User said | Scans |")
        out.append("|---|---|---|")
        for (predicted, corrected), count in confusions.most_common(10):
            out.append(f"| {predicted} | {corrected} | {count} |")

    # Per predicted class
    per_class: dict[str, Counter[str]] = defaultdict(Counter)
    for row in rows:
        label = (row.get("predicted_variety") or "unknown").strip()
        per_class[label][(row.get("feedback_status") or "unanswered").strip()] += 1

    if per_class:
        out.append("\n### By predicted variety\n")
        out.append("| Predicted | Scans | Correct | Incorrect | Not sure | Accuracy |")
        out.append("|---|---|---|---|---|---|")
        for label, counts in sorted(
            per_class.items(), key=lambda item: -sum(item[1].values())
        ):
            judged_here = counts.get("correct", 0) + counts.get("incorrect", 0)
            out.append(
                f"| {label} | {sum(counts.values())} | {counts.get('correct', 0)} | "
                f"{counts.get('incorrect', 0)} | {counts.get('unsure', 0)} | "
                f"{pct(counts.get('correct', 0), judged_here)} |"
            )

    # Score band vs reality: the calibration question, on real photos
    buckets: dict[str, Counter[str]] = {name: Counter() for name, _, _ in SCORE_BUCKETS}
    for row in rows:
        score = as_int(row.get("model_score"))
        status = (row.get("feedback_status") or "").strip()
        if score is None or status not in {"correct", "incorrect"}:
            continue
        for name, low, high in SCORE_BUCKETS:
            if low <= score <= high:
                buckets[name][status] += 1
                break

    if any(sum(counts.values()) for counts in buckets.values()):
        out.append("\n### Model score vs what users saw\n")
        out.append("| Score band | Judged scans | Correct | Accuracy |")
        out.append("|---|---|---|---|")
        for name, _, _ in SCORE_BUCKETS:
            counts = buckets[name]
            judged_here = sum(counts.values())
            if judged_here == 0:
                continue
            out.append(
                f"| {name} | {judged_here} | {counts.get('correct', 0)} | "
                f"{pct(counts.get('correct', 0), judged_here)} |"
            )
        out.append(
            "\nA band whose accuracy sits well below its score is the clearest "
            "sign that a high score is not a guarantee."
        )

    sources = Counter((row.get("source") or "unknown").strip() for row in rows)
    gemini = Counter((row.get("gemini_status") or "unknown").strip() for row in rows)
    out.append("\n### Capture conditions\n")
    out.append(
        "- Source: "
        + ", ".join(f"{name} {count}" for name, count in sources.most_common())
    )
    out.append(
        "- Gemini status: "
        + ", ".join(f"{name} {count}" for name, count in gemini.most_common())
    )
    return out


def rating_section(rows: list[dict[str, str]]) -> list[str]:
    out: list[str] = ["\n## Usability (participant ratings)\n"]
    out.append(f"- Responses: **{len(rows)}**\n")
    out.append("| Question | n | Mean | SD |")
    out.append("|---|---|---|---|")

    any_rating = False
    for column in RATING_COLUMNS:
        values = [v for v in (as_float(row.get(column)) for row in rows) if v is not None]
        if not values:
            out.append(f"| {RATING_LABELS[column]} | 0 | n/a | n/a |")
            continue
        any_rating = True
        spread = statistics.stdev(values) if len(values) > 1 else 0.0
        out.append(
            f"| {RATING_LABELS[column]} | {len(values)} | "
            f"{statistics.mean(values):.2f} | {spread:.2f} |"
        )

    averages = [v for v in (as_float(row.get("average")) for row in rows) if v is not None]
    if not averages:
        derived = []
        for row in rows:
            row_values = [
                v for v in (as_float(row.get(c)) for c in RATING_COLUMNS) if v is not None
            ]
            if row_values:
                derived.append(sum(row_values) / len(row_values))
        averages = derived

    if averages:
        out.append(
            f"\n- Overall mean: **{statistics.mean(averages):.2f} / 5** "
            f"(n={len(averages)} response(s))"
        )
    if not any_rating:
        out.append("\n> No ratings recorded yet.")

    comments = [
        (row.get("comment") or "").strip()
        for row in rows
        if (row.get("comment") or "").strip()
    ]
    if comments:
        out.append(f"\n### Comments ({len(comments)})\n")
        for comment in comments:
            out.append(f"- \"{comment}\"")

    return out


def caveats() -> list[str]:
    return [
        "\n## What these numbers are not\n",
        "- **Not model accuracy.** Accuracy here is one person's judgement of one photo,",
        "  not a labelled test set. The 91.48% figure comes from `reports/eval_test_*.json`",
        "  and measures something different.",
        "- **Not ground truth.** A participant can misidentify a banana too, so treat",
        "  disagreements as \"needs inspection\", not as proven model errors.",
        "- **Small n.** Report the scan count next to every percentage; 1 scan is 25%",
        "  when n=4.",
        "- **No inter-rater agreement.** Each scan has one opinion. If two participants",
        "  label the same photo, they are still independent samples, not a consensus.",
    ]


def main() -> int:
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    ap.add_argument(
        "--scans",
        type=Path,
        nargs="+",
        help="one or more CSVs from Settings → Export scan feedback",
    )
    ap.add_argument(
        "--ratings",
        type=Path,
        nargs="+",
        help="one or more CSVs from Settings → Export feedback data",
    )
    ap.add_argument("--out", type=Path, default=None, help="markdown file to write")
    args = ap.parse_args()

    if not args.scans and not args.ratings:
        ap.error("pass --scans and/or --ratings")

    for group in (args.scans, args.ratings):
        for supplied in group or []:
            if not supplied.exists():
                print(f"error: file not found: {supplied}", file=sys.stderr)
                print(
                    "hint: export from the app (Settings -> Export ...) and pass "
                    "the file name in quotes.",
                    file=sys.stderr,
                )
                return 2

    lines: list[str] = ["# BananaID field summary\n"]
    lines.append(
        "Generated by `tools/summarise_feedback.py` from the raw CSV exports. "
        "Re-run it after more scans; nothing here is hand-edited.\n"
    )

    if args.scans:
        scan_rows = []
        for path in args.scans:
            print(f"reading {path}", file=sys.stderr)
            scan_rows.extend(read_rows(path))
        missing = [c for c in SCAN_COLUMNS if scan_rows and c not in scan_rows[0]]
        if missing:
            print(f"warning: {args.scans} is missing columns: {', '.join(missing)}", file=sys.stderr)
        if scan_rows:
            lines.extend(scan_section(scan_rows))
        else:
            names = ", ".join(str(p) for p in args.scans)
            lines.append(f"\n> {names} contained no rows yet.\n")

    if args.ratings:
        rating_rows = []
        for path in args.ratings:
            print(f"reading {path}", file=sys.stderr)
            rating_rows.extend(read_rows(path))
        missing = [c for c in RATING_COLUMNS if rating_rows and c not in rating_rows[0]]
        if missing:
            print(f"warning: {args.ratings} is missing columns: {', '.join(missing)}", file=sys.stderr)
        if rating_rows:
            lines.extend(rating_section(rating_rows))
        else:
            lines.append(f"\n> {args.ratings} contained no rows yet.\n")

    lines.extend(caveats())
    # Each block carries its own trailing newline; add one only where it is missing
    # so paragraphs keep the blank lines markdown needs.
    text = "\n\n".join(block.strip("\n") for block in lines if block.strip()) + "\n"

    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8")
        print(f"wrote {args.out}")
    else:
        print(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
