# Demo recording plan

A recording removes live-demo risk (no app update, no model download, no Gemini
timeout in front of an examiner) and lets you edit for length. It introduces a new
risk instead: a recording shows whatever was on the screen, including notifications
and other people's names. This plan exists to control both.

Target length: **4–5 minutes**. Anything longer stops being watched; the panels
usually allow 10–15 minutes total, so the video is one part of the presentation,
not all of it.

## Record once, from a clean state

| # | Before you record | Why |
|---|---|---|
| 1 | Build in **release**: `flutter build apk --release --split-per-abi --dart-define-from-file=.env.local.json` | Debug is 3–5× slower and will look like a laggy app on video |
| 2 | Sign in with a **demo account** (`demo@bananaid.test`, name "Peserta Demo") | Recording shows your email and name on screen |
| 3 | Do **12–15 scans first**, across all six classes, and answer the correctness card on most of them | Otherwise "Your scan-review data" is empty and Export CSV has nothing to show |
| 4 | Make sure the **Gemini key is in the build** | The Gemini panel is the differentiator; "not configured" on video is fatal |
| 5 | Open the app once before recording to warm the model | First inference after launch is slower |
| 6 | Enable **Do Not Disturb**, set brightness high, rotate lock off | A WhatsApp message mid-recording means re-recording |
| 7 | Check the **time and date** on screen | The scan list will show "Today", which is fine, but a stray year looks careless |
| 8 | Record at 1080p, 30 fps, phone in landscape **or** portrait consistently | Mixing orientations in one video looks unedited |

## Shot list

| Time | Screen and action | What the narration should claim |
|---|---|---|
| 0:00–0:20 | App icon, then the scan screen | "BananaID identifies six Malaysian banana classes on the phone itself." |
| 0:20–0:50 | Tap scan, the **data notice** appears, accept it | "Before any photo is taken, participants see what is stored and how to withdraw." — this is the ethics answer, do not skip it |
| 0:50–1:40 | Capture a banana, wait for the result | "Inference runs on-device; the model is 90.6 MB and never calls a server." |
| 1:40–2:40 | Result screen: scroll slowly past the photo, score ring, Gemini panel, ripeness track | "The score is the model's confidence for this photo, not the model's accuracy. Gemini gives a second opinion and a ripeness estimate." — pause on the ripeness stage so it is readable |
| 2:40–3:10 | Answer the correctness card | "Every scan can be marked correct or incorrect, which is how field evidence is collected." |
| 3:10–4:00 | AI Performance screen: hero number, then expand **Technical detail** and **Measured trade-off** | "91.48% on 176 held-out images; the lighter model is 23× smaller and 5.7 points worse." |
| 4:00–4:30 | Settings → Export scan feedback, share sheet appears, then the CSV opened in a spreadsheet | "The study data leaves the phone as CSV, so the analysis is reproducible." |
| 4:30–5:00 | Optional: `reports/` in the editor with two evaluation runs | "Two independent runs produced identical numbers." |

## Things to leave out

- The **AI Performance confusion matrix** on video. It is unreadable at phone size
  and invites questions you cannot answer while a video is playing; keep it for the
  live Q&A where you can zoom.
- **Settings → App version** and any personal profile screen.
- Any **classmate's name** in the CSV or History. Rename participants to
  "Peserta 1…5" before recording, or record before real data exists.
- **Failed Gemini calls.** If it fails during recording, stop and re-record that
  shot; a visible error card suggests the feature is unreliable.

## After recording

- Trim the dead time between taps. Without trimming, a 5-minute video is really
  8 minutes of file.
- Add one caption per claim (91.48%, 23×, 176 images). Examiners read faster than
  they listen.
- Keep the raw file: if the edited version loses a segment, you can re-cut.
- Watch it once end to end **on the phone you will present from**, not just on the
  laptop.

## Backup

Record the two most important shots twice — the result screen and the AI
Performance screen. If a notification or a slow Gemini call ruins one take, you
swap in the other without re-recording the whole video.
