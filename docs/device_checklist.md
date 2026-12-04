# On-device checklist

Everything here is verified by hand, once, on a real phone. The automated tests
cover the widgets and the rules behind them; they cannot cover the camera, SQLite,
Firebase or Gemini. Tick each row only when you saw the expected result yourself.

Device: CPH2531 (Android 15) · Build: `app-arm64-v8a-release.apk` · Date: ____

## 0. Before you start

- [ ] `flutter build apk --release --split-per-abi --dart-define-from-file=.env.local.json`
- [ ] `adb install -r "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"`
- [ ] Signed in with the account you will use for the study (not a throwaway, so
      the cloud checks in section F are meaningful)
- [ ] Turn on Do Not Disturb
- [ ] Have the Firebase console open at **Firestore → users** in a browser

## A. Consent gate

| # | Do this | Expected | Result |
|---|---|---|---|
| A1 | Fresh install or Settings → Withdraw first, then tap the scan button | The "Before you scan" notice appears **before** the camera or gallery opens | ☐ |
| A2 | Tap "Not now" | Returns to the scan screen; no photo is captured | ☐ |
| A3 | Tap scan again, scroll to the end, tap "I understand and agree" | Camera opens | ☐ |
| A4 | Finish a scan, then tap scan again | No notice; it is asked once | ☐ |
| A5 | Settings → Privacy and data | The same text, read-only, with no agree/decline buttons | ☐ |

## B. Result screen

| # | Do this | Expected | Result |
|---|---|---|---|
| B1 | Scan a banana in good light | Photo fills the card, rounded corners, variety name readable at the bottom | ☐ |
| B2 | Look at the bottom-right of the photo | Glass ring with a percentage and the word "match" | ☐ |
| B3 | Check the ring number equals the score in the card below | They agree | ☐ |
| B4 | Scroll to the Gemini card | Agreement line, both sources, and a reason sentence | ☐ |
| B5 | Look at the ripeness block | Header + stage name, four-step track with one stage highlighted, storage tip inside | ☐ |
| B6 | Read the small print under the track | "Visual estimate only. Ripeness is not measured by the app." | ☐ |
| B7 | Turn off Wi-Fi and mobile data, then scan | Result still appears; Gemini card says unavailable, not a crash | ☐ |

## C. AI Performance screen

| # | Do this | Expected | Result |
|---|---|---|---|
| C1 | Settings → AI Performance | 91.48% hero card at the top, three pills, one sentence | ☐ |
| C2 | Look between the "Your scan-review data" card and "Dataset" | A visible gap, not two boxes touching | ☐ |
| C3 | Expand "Technical detail" | Confusion matrix, per-class bars, trade-off card | ☐ |
| C4 | Read the trade-off card | "About 23× smaller costs 5.7 points", 91.48% and 85.80% | ☐ |
| C5 | Expand "How the model was chosen" | Validation chart and experiment tiles | ☐ |

## D. Bell / inbox

| # | Do this | Expected | Result |
|---|---|---|---|
| D1 | Save three scans and answer none of them | Bell shows a gold badge with **3** | ☐ |
| D2 | Tap the bell | "3 saved scans still need your answer" at the top | ☐ |
| D3 | Tap that row | Sheet closes, History opens | ☐ |
| D4 | Answer one correctness card in History, return to scan, tap bell | Badge drops to **2** | ☐ |
| D5 | Read the bottom of the sheet | "BananaID does not send push notifications." | ☐ |

## E. CSV exports

| # | Do this | Expected | Result |
|---|---|---|---|
| E1 | Settings → Export scan feedback | Share sheet appears with `bananaid_scan_feedback_<timestamp>.csv` | ☐ |
| E2 | Snackbar text | "N scan(s): x correct, y incorrect, z not sure (…% confirmed)" | ☐ |
| E3 | Open the file in Sheets or Excel | Ten columns, one row per scan, no empty first column | ☐ |
| E4 | Settings → Export feedback data (after submitting a rating) | `bananaid_feedback_<timestamp>.csv` with the nine rating columns | ☐ |
| E5 | Check the names in both files | Only names you are willing to have on screen during a presentation | ☐ |

## F. Withdrawal (the one that must not be assumed)

| # | Do this | Expected | Result |
|---|---|---|---|
| F1 | Scan twice, then note the document count in Firestore → `users/<uid>/scans` | Two documents (or a few, if older scans exist) | ☐ |
| F2 | Settings → Withdraw and delete my data → confirm | Snackbar says deleted, including N cloud record(s) | ☐ |
| F3 | Open History | Empty | ☐ |
| F4 | Refresh Firestore → `users/<uid>/scans` | No documents | ☐ |
| F5 | Tap scan | The consent notice appears again | ☐ |
| F6 | Turn on aeroplane mode, withdraw again | Message says deleted on device **but** cloud copy could not be removed — not a false success | ☐ |

If F4 still shows documents after F2, stop: the app is telling participants their
data is gone when it is not, and that must be fixed before any real participant uses
the build.

## If something fails

Send me: the step number (e.g. D2), a screenshot, and the exact text you saw. I do
not need the whole log. For F4 also say whether the cloud delete showed any error.
