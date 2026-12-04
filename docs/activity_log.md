# Anonymous activity log

The app records what it did, so a usability session leaves evidence rather than a
recollection. It is deliberately narrow.

## What is stored

Table `activity_log` in the local database:

| Column | Content |
|---|---|
| `device_id` | Random 16-hex id created once per install. **Not** derived from the account, the phone or the participant |
| `event` | One of the constants in `ActivityEvent` |
| `detail` | Flat `key=value; key=value` text, event-specific |
| `occurred_at` | UTC ISO-8601 timestamp |

No user id, no email, no image bytes, nothing from the scan itself except a
duration, a score and a variety name.

## Events

| Event | Detail | Why it exists |
|---|---|---|
| `notice_shown` | — | Proves the consent notice was displayed |
| `notice_accepted` / `notice_declined` | — | Proves the participant's choice |
| `scan_started` | `source` | Start of the measured task |
| `scan_completed` | `ms`, `confidence`, `variety`, `gemini`, `source` | Task completion and duration |
| `scan_failed` | `error` | Distinguishes "slow" from "broken" |
| `feedback_answered` | `status`, `has_correction` | Proves the correctness card was used |
| `history_opened` | — | Proves the participant found saved scans |
| `export_used` | `kind` | Researcher action, for the record |
| `withdrawal_used` | — | Proves the withdrawal path was exercised |

`record()` swallows its own errors: an instrumentation bug costs evidence, it must
never break a scan.

## From log to UAT

```bash
python tools/uat_from_activity.py \
  --activity "bananaid_activity_<stamp>.csv" \
  --out reports/uat_draft.md
```

One file per device, or several at once. The output is a draft: each row is
evidence, not a judgement.

Try it without a phone:

```bash
python tools/uat_from_activity.py --activity tools/fixtures/synthetic_activity.csv
```

## The honest limit

The log can prove a task was **completed**. It cannot prove it was **understood**:
whether the participant knows the on-screen percentage is per-photo confidence,
whether they noticed the Gemini second opinion, or why they paused for eight
seconds. Those questions stay in the observation sheet, which is why
`tools/uat_from_activity.py` ends by listing them.

Never present the generated draft as observed user acceptance. Present it as
machine evidence alongside your notes.

## Privacy note for the report

The log stores a random per-install identifier, contains no name, account or image,
and its existence is stated in the consent notice.

Withdrawal clears the **whole** local log, not just one participant's rows. Because
events carry no user id — that is what keeps them anonymous — it is impossible to
say which events belong to the person withdrawing. Deleting everything is the only
honest option, and it is what `DataWithdrawalService` does.
