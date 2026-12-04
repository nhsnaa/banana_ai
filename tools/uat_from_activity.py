#!/usr/bin/env python3
"""Draft a UAT table from the app's anonymous activity log.

UAT asks, per task, whether it was completed. Most of that is visible in the log:
was the consent notice shown and accepted, did a scan finish and how long it took,
did the participant answer the correctness card, did they open History.

This script drafts the objective half of the sheet. It cannot say whether the
participant understood what they saw — that stays a human note.

Usage
-----
    python tools/uat_from_activity.py \\
        --activity "bananaid_activity_<stamp>.csv" \\
        --out reports/uat_draft.md

Several files are accepted; events are grouped per device_id, because the log
stores a random install id and never a name.
"""
from __future__ import annotations

import argparse
import csv
import statistics
import sys
from collections import defaultdict
from pathlib import Path

COLUMNS = ["device_id", "event", "detail", "occurred_at"]


def read_rows(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8-sig", newline="") as handle:
        return [row for row in csv.DictReader(handle) if row.get("event")]


def parse_detail(text: str | None) -> dict[str, str]:
    """Turns "ms=3120; confidence=94" into {"ms": "3120", ...}."""
    if not text:
        return {}
    parts: dict[str, str] = {}
    for chunk in text.split(";"):
        if "=" not in chunk:
            continue
        key, value = chunk.split("=", 1)
        parts[key.strip()] = value.strip()
    return parts


def task_rows(events: list[dict[str, str]]) -> list[tuple[str, str, str]]:
    """Returns (task, verdict, evidence) for one device."""
    by_event: dict[str, list[dict[str, str]]] = defaultdict(list)
    for row in events:
        by_event[row["event"]].append(row)

    scans = by_event.get("scan_completed", [])
    durations = [
        int(parse_detail(row.get("detail")).get("ms", "0"))
        for row in scans
        if parse_detail(row.get("detail")).get("ms", "").isdigit()
    ]

    rows: list[tuple[str, str, str]] = []

    shown = len(by_event.get("notice_shown", []))
    accepted = len(by_event.get("notice_accepted", []))
    declined = len(by_event.get("notice_declined", []))
    if shown == 0:
        rows.append(("A1 Notice appears before the camera", "Not run", "no notice_shown event"))
    elif accepted:
        detail = f"accepted after {shown} display(s)"
        if declined:
            # A decline followed by acceptance is still a pass, but the sheet
            # should not hide that the participant first said no.
            detail += f", declined {declined}× first"
        rows.append(("A1 Notice appears before the camera", "Pass", detail))
    else:
        rows.append(("A1 Notice appears before the camera", "Fail", f"declined {declined}×, never accepted"))

    if not scans:
        rows.append(("B1 Scan produces a result", "Not run", "no scan_completed event"))
    else:
        rows.append(("B1 Scan produces a result", "Pass", f"{len(scans)} completed"))

    if durations:
        slowest = max(durations)
        verdict = "Pass" if slowest <= 5000 else "Fail"
        rows.append(
            (
                "B2 Result in under 5 seconds",
                verdict,
                f"median {int(statistics.median(durations))} ms, slowest {slowest} ms",
            )
        )
    else:
        rows.append(("B2 Result in under 5 seconds", "Not run", "no timings logged"))

    failures = len(by_event.get("scan_failed", []))
    rows.append(
        (
            "B3 No scan errors",
            "Pass" if scans and failures == 0 else ("Fail" if failures else "Not run"),
            f"{failures} failed attempt(s)",
        )
    )

    answered = by_event.get("feedback_answered", [])
    if answered:
        kinds = {parse_detail(row.get("detail")).get("status", "?") for row in answered}
        rows.append(("C1 Correctness card answered", "Pass", ", ".join(sorted(kinds))))
    else:
        rows.append(("C1 Correctness card answered", "Not run", "no feedback_answered event"))

    opened = len(by_event.get("history_opened", []))
    rows.append(
        (
            "C2 History opened",
            "Pass" if opened else "Not run",
            f"opened {opened}×",
        )
    )

    exported = len(by_event.get("export_used", []))
    rows.append(
        (
            "D1 Export used (researcher)",
            "Pass" if exported else "Not run",
            f"{exported} export(s)",
        )
    )

    return rows


def main() -> int:
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    ap.add_argument("--activity", type=Path, nargs="+", required=True)
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args()

    for path in args.activity:
        if not path.exists():
            print(f"error: file not found: {path}", file=sys.stderr)
            return 2

    per_device: dict[str, list[dict[str, str]]] = defaultdict(list)
    for path in args.activity:
        print(f"reading {path}", file=sys.stderr)
        for row in read_rows(path):
            per_device[row.get("device_id") or "unknown"].append(row)

    if not per_device:
        print("error: no events found", file=sys.stderr)
        return 2

    lines = [
        "# UAT draft from the activity log",
        "",
        "Generated by `tools/uat_from_activity.py`. Each row is evidence that the",
        "device did or did not do something; the comprehension questions still need",
        "your observation notes.",
        "",
    ]

    for device, events in sorted(per_device.items()):
        rows = task_rows(events)
        passes = sum(1 for _, verdict, _ in rows if verdict == "Pass")
        lines.append(f"## Device `{device}` — {passes}/{len(rows)} passed")
        lines.append("")
        lines.append("| Task | Verdict | Evidence |")
        lines.append("|---|---|---|")
        for task, verdict, evidence in rows:
            mark = {"Pass": "PASS", "Fail": "**FAIL**", "Not run": "not run"}[verdict]
            lines.append(f"| {task} | {mark} | {evidence} |")
        lines.append("")

    lines.append("## Still needs a human")
    lines.append("")
    lines.extend(
        [
            "- Did the participant explain the score correctly (confidence for this",
            "  photo, not model accuracy)?",
            "- Did they notice the Gemini second opinion and the ripeness stage?",
            "- Where did they hesitate, and what did they ask?",
        ]
    )

    text = "\n".join(lines) + "\n"
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8")
        print(f"wrote {args.out}")
    else:
        print(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
