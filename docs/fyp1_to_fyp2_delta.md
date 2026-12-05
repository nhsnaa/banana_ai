# FYP1 report → as-built system: the change list

Compares `Final Report FYP1 (S23A0174).pdf` (18 Sep 2026, 708 lines) against this repository.
Written because the final report must not describe a system you did not build — the examiners
read FYP1 and FYP2 together.

Three changes are substantive. Everything else is smaller than it looks.

## A. The three decisions that changed

### A1. The model is ResNet50, not MobileNetV2

| | |
|---|---|
| FYP1 says | MobileNetV2, in the Abstract, 1.4, 2.1, 2.2, 2.3, 3.3.1, 3.5.1, 3.6.1, 3.7.2 |
| As built | `bananaid_resnet50.tflite`, 90.6 MB, **91.48%** test accuracy; plus `bananaid_mobilenetv3small_benchmark.tflite`, 3.87 MB, **85.80%**, measured on the same 176 images |
| Evidence | `reports/eval_test_nearest.json`, `reports/eval_mobilenetv3small_test.json`, `docs/model_card.md` |

Do **not** rewrite FYP1 as though ResNet50 was always the plan — that would erase the work
that justifies it. Write the sequence instead, in 1.4 and 3.3.1:

> MobileNetV2 was the planned architecture. Three candidates were benchmarked on an identical
> train/validation/test split; ResNet50 was selected for accuracy (91.48%) and a MobileNetV3Small
> build was measured as the lightweight alternative (85.80%, 23× smaller, ~30× faster). The
> comparison and its cost are reported in Chapter 4.

Keep the MobileNetV2 literature in Chapter 2 — it is the starting point the review justified.
Change every *promise* ("the model will be MobileNetV2") into a *decision* ("a fine-tuned CNN,
selected by benchmark").

### A2. Pisang Awak is not in the system; Pisang Shaba is

| | |
|---|---|
| FYP1 says | Five varieties: Cavendish, Pisang Tanduk, **Pisang Awak**, Pisang Mas, Pisang Raja Udang (1.4, 3.2.2 FR 2.5, 3.2.4c, 3.5.1) |
| As built | Five varieties: Cavendish, **Pisang Shaba**, Pisang Mas, Pisang Raja Udang, Pisang Tanduk |
| Evidence | `docs/model_card.md:11` label order; `lib/src/services/banana_classifier_tflite.dart:36` |

The dataset that was actually collected contains Pisang Shaba, not Pisang Awak. Say so plainly
in 3.5.1: the local source returned Shaba images, so Shaba replaced Awak in the final class set.
An examiner who notices the substitution explained is satisfied; a substitution discovered is a
credibility problem.

### A3. The system has a sixth class: non-banana

| | |
|---|---|
| FYP1 says | "This study excludes the identification of non-banana plant species" (1.4) and the system "will completely fail if presented with ... non-banana fruit species" (3.2.4c) |
| As built | Sixth output `non-banana`; the result screen refuses to name a variety for it |
| Evidence | `docs/model_card.md:11`; `banana_classifier_tflite.dart:75,98` |

This is the one change that reads as a contradiction, so fix the wording rather than the code:
the system still does not *identify* non-bananas — it *refuses* them. That is the same intent
stated more strictly. Rewrite 1.4 and 3.2.4c as:

> The system does not identify plants outside the five target varieties. A sixth output class
> allows it to decline: an image that is not one of the five is reported as "not a recognised
> banana variety" instead of being forced into the nearest class.

## B. Line-by-line edits

| FYP1 location | Currently | Change to |
|---|---|---|
| Abstract | "dataset of 665 images", "MobileNetV2", "results indicate that the model achieves an accuracy of 80%" | 1,766 images (1,237/353/176); "a fine-tuned CNN (ResNet50 selected by benchmark)"; the 80% figure is a *target*, not a reached result — see C1 |
| 1.4 Scope | 5 varieties incl. Pisang Awak; MobileNetV2; excludes non-banana | Shaba not Awak; "a fine-tuned CNN, selected by benchmark (Chapter 4)"; refusal clause from A3 |
| 2.1 / 2.2 table / 2.3 | MobileNetV2 as the chosen architecture | Keep the review; change the concluding sentence from "this project will use MobileNetV2" to "this review motivated a lightweight CNN, benchmarked in Chapter 4" |
| 3.2.2 FR 2.5 | "identify from 5 banana varieties" | Six outputs: five varieties + refusal, and add FR 2.7 for the ambiguity path (see D) |
| 3.2.4c | "will completely fail if presented with ... non-banana" | Refusal clause from A3 |
| 3.3.1 Architecture | Four layers, MobileNetV2 in the intelligence layer | Same four layers; intelligence layer holds the selected CNN, and add the second-opinion call as an *optional* path with its own arrow |
| 3.3.3 / 3.3.4 | Flow ends at "Result Screen displays variety and confidence" | Add the abstain branch: low score or narrow lead → comparison screen |
| 3.4.1 ERD, 3.4.2 tables | 6 entities | 7 entities: add `activity_log`; add `alternatives_json`, `feedback_status`, `corrected_label`, `cloud_mirror_id` to `scan_results` |
| Table 3.7 Scan | `location` column, "GPS tag" | Nothing writes it. Either populate it or delete the row and the sentence — a schema column the app never fills is a defect an examiner can find in the ERD |
| Table 3.10 Model_performance | "per-variety metrics logged in the database" | The table exists, but the numbers on the AI Performance screen come from the evaluation reports. Say that, or write the rows at evaluation time |
| 3.5.1 | 665 images; "each class contains 100 images and more" | 1,766 images; classes 203–208 train each in the final split; sources incl. the Roboflow export |
| 3.5.2 | class distribution 205/101/100/108/151 | Replace with the final split counts; keep the preprocessing figure, it is still true |
| 3.6.1 matrix | "TensorFlow Lite MobileNetV2 model" | "the shipped TFLite model"; add a row for the ambiguity path and one for the consent gate |
| 3.7.2 | "demonstrates that MobileNetV2 can be deployed" | "demonstrates that a 90.6 MB CNN can run offline on a mid-range phone at ~54–77 ms per image" — a stronger claim, and measured |

## C. Two problems to fix regardless of the changes

**C1. The abstract reports a result that did not exist yet.** It says *"results indicate that the
model achieves an accuracy of 80%"* — at FYP1 no model had been trained. That is a target being
worded as a finding, and it is the first sentence an examiner reads. Rewrite as
"targets an accuracy of at least 80%" (or, if you resubmit, give the measured 91.48% with the
caveat that the test images were seen during development).

**C2. Table 3.12's third benchmark no longer matches the instrument.** It scores usability as
"an average score of 4.0 or higher out of 5.0" on a Likert scale, but the study now uses **SUS**
(10 items, 0–100) plus a UAT task sheet — which your supervisor asked for. Update the row:

> Objective 3 — SUS score of 68 or above (the published industry average) and at least 80% of
> UAT tasks completed without assistance. Likert means may be reported as supporting evidence,
> not as the benchmark.

## D. Capabilities in the build that FYP1 never mentions

These are not corrections — they are additions, and they belong in Chapter 1 (a sentence), 3.2.2
(new FRs), and Chapter 4 (as built). One row each, no essay:

| Capability | FR to add in 3.2.2 | Chapter 4 section |
|---|---|---|
| Ambiguity handling: abstain below 70% or when the top two are within 8 points, show both candidates with reference photos | FR 2.7 | 4.3.3 |
| Second opinion + ripeness guidance (Gemini, optional, key-gated) | FR 2.8 | 4.3.4 |
| Consent notice before the first scan, with withdrawal that deletes local and cloud rows | FR 9 | 4.3.8 |
| Anonymous activity log, exported as CSV | FR 6.4 | 4.5.4 |
| In-app inbox (unanswered scans, failed second opinions) | FR 5.4 | 4.3.8 |
| Cloud sync of scans to the signed-in account | FR 4.4 | 4.3.6 |
| Three CSV exports: usability ratings, per-scan feedback, activity log | FR 6.5 | 4.5.4 |
| AI Performance screen: measured accuracy, cost comparison, per-class table | FR 5.5 | 4.4 |

Adding eight FRs is not scope creep in the document — every one of them already exists in the
build. What would be dishonest is a final report whose requirement list omits half the app.

## E. Already correct — do not touch

- The problem statement and its "taxonomic impediment" framing (1.2) — the whole project still
  rests on it, and the abstain path finally makes it true in the product
- Objectives (1.3): the three-part structure still maps onto Chapter 4 and 5 exactly
- The NFR set (3.2.3): the 3-second result and 300 ms transition targets are met
- Agile and the four phases (3.1): the sprints match what happened
- The design chapters' figures and wireframes — mockups may differ from the final UI, which is
  normal and already stated in 3.3.4 ("the design might be changed from time to time")

## F. Order of work

1. **Abstract** (C1) — one paragraph, highest exposure per minute spent
2. **1.4 Scope** + **3.2.4c** — the two places where the report contradicts the system's purpose
3. **3.5.1 / 3.5.2** — the dataset numbers, which Chapter 4 will quote
4. **Table 3.12** (C2) — one row, and it decides how Chapter 4 reports usability
5. **3.2.2 FR list** — add the eight rows from D; they become the traceability table in 4.2
6. **3.4 ERD + data dictionary** — the new columns and the activity log entity
7. Everything else in B — wording that follows from the above

Do 1–4 before writing any of Chapter 4: they are the facts Chapter 4 has to agree with.

## G. References for the architecture change

The existing MobileNetV2 citations stay — they justify benchmarking a lightweight CNN, which is
what happened. Three additions justify ResNet50 itself. All three were confirmed against Crossref
(DOI resolves, venue and pages checked), so they can be cited directly; read at least each abstract
before writing the sentence that cites it.

> He, K., Zhang, X., Ren, S., & Sun, J. (2016). Deep residual learning for image recognition. In
> *2016 IEEE Conference on Computer Vision and Pattern Recognition (CVPR)* (pp. 770–778). IEEE.
> https://doi.org/10.1109/CVPR.2016.90

> Riska, S. Y., Sulistyo, D. A., & Siti Maharani, F. S. (2025). High-accuracy classification of
> banana varieties using ResNet-50 and DenseNet-121 architectures. *Indonesian Journal of
> Electrical Engineering and Computer Science, 39*(1), 322–335.
> https://doi.org/10.11591/ijeecs.v39.i1.pp322-335

> Sheikh, M. R., Islam, M. M., & Himel, G. M. S. (2025). Enhancing precision in banana variety
> classification using deep learning model. *Data Science and Informetrics, 5*(1), 18–32.
> https://doi.org/10.1016/j.dsim.2025.05.002

| Citation | Where it goes | What it supports |
|---|---|---|
| He et al. (2016) | 2.1, the architecture paragraph | Residual connections allow depth without degradation — the mechanism, not a result |
| Riska et al. (2025) | 2.1 and 2.2 (a new comparison row) | Banana varieties classified with ResNet-50 against DenseNet-121: direct precedent for the chosen backbone and for comparing two |
| Sheikh et al. (2025) | 2.1 and 4.6 | Six banana varieties with transfer learning; supports the discussion of why visually similar varieties confuse the model |

**Do not let these three do more work than they can.** None of them shows that ResNet50 is better
for Malaysian varieties — that claim is yours, and its evidence is the Chapter 4 benchmark table
(91.48% vs 85.80% on the same 176 images), not a citation. Citing them as if they proved the
choice is the kind of overreach an examiner enjoys catching.
