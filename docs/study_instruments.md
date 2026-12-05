# Study instruments: SUS and UAT for BananaID

Two instruments, two different questions. SUS asks the participant how usable the app
*feels*; UAT records whether each required task actually **worked** while you watched.

Neither is the model's accuracy. Keep all three separate in the report:

| Number | What it measures | Where it comes from |
|---|---|---|
| 91.48% | Model accuracy on 176 labelled test images | `reports/eval_test_nearest.json` |
| SUS score (0–100) | Perceived usability, self-reported | The 10 statements below |
| UAT pass counts | Task completion, observed | The task sheet below |

The four rating questions already inside the app (ease of use, result clarity,
usefulness, satisfaction) are **app-specific feedback**. They are not SUS, they must not
be averaged into a SUS score, and in the report they are named "app-specific rating
items".

---

## 1. SUS — the instrument, verbatim

Ten statements, answered 1–5, in this order. Do not reword, drop, or reorder: the score is
only comparable to published SUS results if the instrument is identical.

| # | Statement |
|---|---|
| 1 | I think that I would like to use this system frequently. |
| 2 | I found the system unnecessarily complex. |
| 3 | I thought the system was easy to use. |
| 4 | I think that I would need the support of a technical person to be able to use this system. |
| 5 | I found the various functions in this system were well integrated. |
| 6 | I thought there was too much inconsistency in this system. |
| 7 | I would imagine that most people would learn to use this system very quickly. |
| 8 | I found the system very cumbersome to use. |
| 9 | I felt very confident using the system. |
| 10 | I needed to learn a lot of things before I could get going with this system. |

Scale labels, in order: **1 = Strongly disagree · 2 = Disagree · 3 = Neutral ·
4 = Agree · 5 = Strongly agree**.

Administer it **after** the participant has scanned something and read a result. Filled in
before use, it measures expectations instead of the system.

### Scoring

- Odd items (1, 3, 5, 7, 9 — positive): `score = response − 1`
- Even items (2, 4, 6, 8, 10 — negative): `score = 5 − response`
- SUS = sum of the ten scores × **2.5** → range 0–100

Worked example (synthetic, for checking the formula only):

| | Q1 | Q2 | Q3 | Q4 | Q5 | Q6 | Q7 | Q8 | Q9 | Q10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Response | 4 | 2 | 5 | 2 | 4 | 1 | 4 | 2 | 5 | 2 |
| Contributes | 3 | 3 | 4 | 3 | 3 | 4 | 3 | 3 | 4 | 3 |

Sum = 33 → SUS = 33 × 2.5 = **82.5**. That participant scored 82.5, not "82.5%".

Google Sheets formula, assuming `participant_id` in column A and Q1–Q10 in B–K, first
response on row 2:

```
=2.5*((B2-1)+(5-C2)+(D2-1)+(5-E2)+(F2-1)+(5-G2)+(H2-1)+(5-I2)+(J2-1)+(5-K2))
```

Mean and standard deviation of the score column (say L, ten participants on rows 2–11):

```
=AVERAGE(L2:L11)
=STDEV(L2:L11)
```

The same logic in Python, for the report's analysis script:

```python
def sus_score(answers):                      # ten ints 1..5, statement order
    odd = sum(v - 1 for i, v in enumerate(answers) if i % 2 == 0)
    even = sum(5 - v for i, v in enumerate(answers) if i % 2 == 1)
    return (odd + even) * 2.5
```

---

## 2. Google Form setup (recommended home for SUS)

SUS responses belong in a form rather than inside the app, for three reasons: a reinstall
wipes the app's local database (this project lost a test session that way), participants on
their own phones never have to install anything, and the Sheet computes the score itself
with no code to trust.

**Form structure**

| Field | Type | Notes |
|---|---|---|
| Participant ID | Short answer, required | `P01` … `P10`. Match the ID on the UAT sheet |
| Q1 … Q10 | Linear scale 1–5 | One question each, statements above, labels 1 = Strongly disagree … 5 = Strongly agree |
| Anything you want to add | Paragraph, optional | Ask "what confused you most?" here rather than in a second form |

Settings: collect email addresses **off** (the ID is the key, and no participant should have
to hand over an address), limit to 1 response **off** (the ID enforces one each), and edit
after submit **on** so a typo can be fixed.

After the first response arrives, add the score formula column in the linked Sheet. Format
the Sheet as: `timestamp | participant_id | q1..q10 | sus_score`.

### Sample size and reporting

- Report **n**, the mean and the standard deviation of the per-participant scores.
- Include the per-participant table, so a marker can recompute the mean without the app.
- SUS is a **score out of 100, not a percentage**. Never write "87% of participants found
  it usable".
- Published thresholds (e.g. "above 68 is above average") come from published work — cite
  it or leave the threshold out. With n = 5–10 they are indicative, not proof.
- A translation is a different instrument unless a validated translation is cited. If the
  form is in Malay, say that the wording was translated for comprehension and that scores
  are therefore not directly comparable to published SUS figures.

---

## 3. UAT — the task sheet

UAT is a sheet **you** fill in while watching, one row per required function. It is not an
in-app button: an "I accept" control inside the app collects an opinion, not a task result.

Keep one sheet per participant per session. `participant_id` ties it to the SUS response.

| # | Task | Acceptance criterion | P / F | Notes |
|---|---|---|---|---|
| U1 | Open the app | Login or home screen appears within 3 s | | |
| U2 | Sign in | Reaches the home screen | | |
| U3 | Start the first scan | Data notice appears **before** the camera | | |
| U4 | Decline the notice, then scan again | Nothing captured on decline; notice returns and can be accepted | | |
| U5 | Scan a banana in normal light | Result appears within 5 s with a variety name and a score | | |
| U6 | Ask them what the number means | They say it is confidence for *this photo*, not the model's accuracy | | |
| U7 | Read the Gemini block | They point out the second opinion and the ripeness stage | | |
| U8 | Save the scan, then open History | Same variety, score, photo and date | | |
| U9 | Answer "was this correct?" | Answer survives closing and reopening the app | | |
| U10 | Open a variety from the library | Variety page opens with its details | | |
| U11 | Export the study data (you) | CSV opens with one row per scan | | |
| U12 | Withdraw and delete my data | History empty **and** `users/<uid>/scans` empty in the console | | |

U1–U2 and U11–U12 are yours to observe and operate; U5–U9 are the participant's. Rows U6
and U7 are the ones most FYP UATs omit — they check comprehension, which is what the
honesty work on the score and the second opinion was for.

### Notes worth capturing as they go

- Where they hesitated, and for how long.
- What they said out loud before tapping (this is the raw material for Chapter 4 quotes).
- Any error message they saw, verbatim.
- Whether they read the result screen or left it in under two seconds.

### Traceability

Each row maps to a functional requirement in the report. In Chapter 4 present it as
`requirement → task → participant results → pass count`, so the sheet closes the loop rather
than sitting beside the requirement table as decoration.

---

## 4. The activity log drafts half of this sheet

The app records anonymous events (see `docs/activity_log.md`). After each session:

```bash
python tools/uat_from_activity.py \
  --activity "bananaid_activity_<stamp>.csv" \
  --out reports/uat_draft_<participant>.md
```

It produces PASS / FAIL / not-run rows for U3, U5, U9, U11 and the export, using the logged
durations for the "under 5 s" criterion. It **cannot** answer U6 or U7 — whether the
participant understood the score — and it cannot see hesitation. Those stay your notes.

Present the draft as *machine evidence beside* the observation sheet. Never present it as
observed acceptance, and never quote it as usability.

---

## 5. What goes into Chapter 4

1. **Instruments.** One paragraph: SUS (10 items, 5-point scale, score = sum × 2.5), UAT
   (task sheet, observer-recorded), and the app's own four rating items reported separately
   as app-specific.
2. **Participants.** n, who they were (classmates, not domain experts), and the session
   format — moderated on one device, or independent, whichever your SV chooses.
3. **SUS results.** Per-participant table, mean ± SD, and one sentence interpreting it
   without a claimed threshold.
4. **UAT results.** Pass count per task (e.g. "U5: 8/8 pass, median 3.4 s"), with failure
   notes kept in.
5. **The separating sentence.** "SUS measured perceived usability, UAT measured task
   completion, and the 91.48% model accuracy is neither; the three are reported separately
   because they answer different questions."

---

## 6. Decisions still open

| Decision | Why it matters | Default if unanswered |
|---|---|---|
| Moderated (your phone) or independent (their phones) | Decides whether any sync code is needed, and whether hesitation gets observed at all | Moderated: everything stays on one device you can export from, and nothing new has to be built |
| Form or in-app for SUS | A form survives a rebuild and needs no code; in-app needs sync plus security rules | Form |

Ask the supervisor once, in these words: *"Should participants test face-to-face with me on
one device, or independently on their own phones? And is a Google Form acceptable for SUS
and UAT, or must the data be recorded inside the application?"*

## Pitfalls

- **Calling the four in-app items "SUS".** They are not; an examiner who knows the
  instrument will say so in one sentence.
- **Reporting the SUS score as a percentage**, or averaging Likert items across
  participants and calling the result SUS.
- **Storing only the total.** Ten stored answers make the score auditable; a lone number
  invites "how did you get this?".
- **Filling SUS before use**, which measures expectations rather than the system.
- **More than one submission per participant** with no rule for which one counts.
- **Presenting the activity-log draft as observed user acceptance.** It shows what
  happened; it does not show what was understood.
