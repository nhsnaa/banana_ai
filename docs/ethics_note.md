# Participant data notice and consent

BananaID collects a name, an email, photos of fruit, per-scan correctness answers
and usability ratings, and mirrors them to a Firebase project. That makes anyone
who scans a participant in a small study, so the app now asks before it captures
anything.

## How it works

| Step | Where | Behaviour |
|---|---|---|
| First scan | `lib/src/screens/scan_screen.dart` (`_selectImage`) | If the notice has not been accepted, the notice screen opens instead of the camera |
| Accept | `DataNoticeScreen` → `AppPreferencesStore.acceptDataNotice()` | Recorded in SharedPreferences (`banana_ai_data_notice_accepted`), asked once per install |
| Decline | "Not now" | Nothing is captured; the user stays on the scan screen and can still browse varieties |
| Re-read | Settings → Privacy and data | Same text, read-only, so what was agreed and what is shown cannot drift apart |
| Withdraw | Settings → Withdraw and delete my data | Deletes scans, results, ratings on the device, then the mirrored Firestore documents; clears the acceptance so the notice is shown again |

## What the notice says

1. **What is collected** — name and email, the scanned photo and the returned
   identification, the "was this correct?" answer (plus any corrected variety),
   and app ratings if submitted.
2. **Where it goes** — a private database on the phone; a Firebase copy when signed
   in; the photo goes to Gemini when the second opinion is requested.
3. **Who can see it** — the participant and the researcher only.
4. **How long** — until examination, then the cloud copy is deleted.
5. **Their choice** — voluntary, withdrawable at any time, with no effect on marks.

## Paragraph for the report

> Before capturing any image, BananaID displays a data notice describing what is
> collected, where it is stored, who can access it, how long it is retained and how
> a participant may withdraw. Acceptance is recorded locally and the notice can be
> re-read at any time from Settings. Withdrawal deletes the participant's scans,
> correctness answers and ratings from the device and the mirrored cloud documents.
> Participation was voluntary and no participant was required to sign in with a
> real identity.

## Before submission

- Replace `dataNoticeContact` in `lib/src/screens/data_notice_screen.dart` with the
  address you actually monitor.
- Check whether your faculty requires formal ethics approval for a usability study
  with classmates; if it does, this notice supports the application but does not
  replace it.
- Withdrawal is covered by widget tests for the notice and the stored flag. The
  deletion statements themselves run against SQLite and Firestore, which the test
  suite cannot host, so verify them once by hand: sign in on the cloud account,
  scan twice, withdraw, then confirm History is empty and the
  `users/<uid>/scans` collection has no documents.
