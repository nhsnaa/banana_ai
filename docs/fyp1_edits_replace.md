# FYP1 report: copy-paste replacements, one step at a time

Do these in order. Each step is self-contained — finish one, save, close the file.
Numbers here are verified against the repository (model card, evaluation reports, split manifest).

---

## Step 1 — Abstract

**Find the whole abstract paragraph** (starts "In the agricultural industry, Bananas are a vital
fruit in Malaysia..." and ends "...for automated identification processing.")

**Replace with:**

> In the agricultural industry, bananas are a vital fruit in Malaysia due to their nutritional
> benefits, flavour and versatility. Yet identifying a specific variety still depends on human
> perception and expert knowledge, and many cultivars look almost identical at the point of sale,
> which leaves buyers unable to tell whether they are receiving the variety they paid for. Existing
> plant identification applications perform reasonably at genus level but lose accuracy between
> visually similar cultivars, and most are trained on global datasets that do not represent local
> varieties. This project develops a mobile-based artificial intelligence system that identifies
> five selected Malaysian banana varieties — Cavendish, Pisang Mas, Pisang Raja Udang, Pisang Shaba
> and Pisang Tanduk — and declines an image that is none of them instead of forcing a guess. A
> fine-tuned convolutional neural network is deployed on the device through TensorFlow Lite, so
> identification works without a network connection. Three architectures were benchmarked on an
> identical split of 1,766 images (1,237 training, 353 validation, 176 test); ResNet50 was selected
> for the shipped build with 91.48% accuracy on the held-out test set, and a lightweight
> MobileNetV3Small model was measured as the alternative at 85.80% for a download 23 times smaller.
> Because two varieties can be visually close, the system reports its two best candidates with the
> physical features that separate them when its evidence is weak, rather than presenting a
> percentage as a verdict. The system is evaluated on classification accuracy and on application
> usability with target users.

**Note on offline operation:** keep the sentence as written. An abstract states scope and results;
the sign-in caveat is a constraint and belongs in 3.2.4 (Step 6). Do not add "once a user is signed
in" here — it is true, but it turns a summary into a warranty and invites a question the body
should be answering.

**Why these changes:**

| Old wording | Problem |
|---|---|
| "MobileNetV2 deep learning architecture" | Not the shipped model |
| "five selected banana varieties including ... Pisang Awak" | Awak is not in the system; Shaba is |
| "dataset of 665 images" | Final dataset is 1,766 |
| "results indicate that the model achieves an accuracy of 80%" | No model had been trained at FYP1; that was the target. The abstract now reports the measured figure, or the target if you prefer — but not a result that did not exist |

---

## Step 2 — Section 1.4 Scope, third paragraph

**Find:** "This study excludes the identification of non-banana plant species, the use of advanced
hardware such as LiDAR sensors, and genetic or laboratory-based identification methods such as DNA
analysis."

**Replace with:**

> This study does not identify plants outside the five target varieties. A sixth output class allows
> the system to decline: an image that is none of the five is reported as "not a recognised banana
> variety" instead of being assigned to the nearest class. The study also excludes the use of
> advanced hardware such as LiDAR sensors, and genetic or laboratory-based identification methods
> such as DNA analysis.

**Why:** the old sentence promised the system would have no way to handle a non-banana image, which
is no longer true — and the new version states the same intent more strictly.

**Also in 1.4, first paragraph:** the variety list reads "Cavendish, Pisang Awak, Pisang Mas, Pisang
Raja Udang, and Pisang Tanduk" — change **Pisang Awak** to **Pisang Shaba**.

**Also in 1.4, second paragraph:** "This project employs MobileNetV2 as a pre-trained model" →
"This project employs a fine-tuned convolutional neural network, with ResNet50 selected after
benchmarking against two lighter architectures (Chapter 4)."

---

## Step 3 — Section 3.5.1 and 3.5.2, the dataset numbers

**Find in 3.5.1:** "As of the current development phase, a total of 665 raw images has been
compiled, covering all five target Malaysian banana cultivars: Pisang Tanduk, Pisang Raja Udang,
Pisang Mas, Cavendish, and Pisang Awak."

**Replace with:**

> The final dataset contains 1,766 images across five target varieties and one non-banana class,
> drawn from a public Roboflow export together with self-captured photographs. It was divided once,
> before training, into 1,237 training images (203–208 per class), 353 validation images and 176
> test images, and every reported metric comes from that single test split. The public source
> contained Pisang Shaba rather than Pisang Awak, so Shaba was adopted as the fifth variety; the
> substitution is reflected wherever the variety list appears in this report.

**Find at the end of 3.5.2:** "each of varieties contains 205 images for Pisang Tanduk, 101 images
for Pisang Mas, 100 images for Pisang Raja Udang, 108 images for Cavendish, and 151 images for
Pisang Awak. This gives a total of 665 raw images..."

**Replace with:**

> In the final split the training set holds between 203 and 208 images per class, the validation set
> 353 images and the test set 176 images, 1,766 in total. The earlier count of 665 raw images
> recorded the state of collection at FYP1; the dataset was expanded and reorganised before training
> in FYP2.

**Why:** the old text reads as the final dataset. Keeping both numbers *and* saying which came
first is honest and answers "why did the count change?" before it is asked.

---

## Step 4 — Table 3.12, third row (Objective 3)

**Find:** "Objective 3: Usability and Solution Value | Feedback from real users. | Ask target users
to rate the application using a 1-5 Likert scale after testing it. | Benchmark: An average score of
4.0 or higher out of 5.0."

**Replace with:**

> Objective 3: Usability and Solution Value | Responses from target users completing a task sheet,
> followed by a ten-item System Usability Scale questionnaire | Participants use the app to identify
> bananas and are asked to complete set tasks without assistance, then score the ten SUS statements |
> Benchmark: a SUS score of 68 or above (the published industry average) and at least 80% of tasks
> completed without assistance. Likert ratings may be reported as supporting evidence, not as the
> benchmark.

**Why:** your supervisor asked for SUS and user acceptance testing. SUS is scored 0–100, so a
"4.0 out of 5" benchmark cannot measure it — and Chapter 4 will be judged against whatever this
table says.

---

## Step 5 — Table 2.1, "Proposed System" row

**Find:** "Algorithm: Fine-tuned Convolutional Neural Network using MobileNetV2."

**Replace with:**

> Algorithm: fine-tuned convolutional neural network, with ResNet50 selected by benchmark and
> MobileNetV3Small measured as a lightweight alternative.

**Why:** the comparison table's whole purpose is to state what *this* project does; it should
describe the system that exists.

---

## Step 6 — Section 3.2.4(a), Project Constraints: state the offline limit

**Find:** the constraints paragraph beginning "The proposed mobile application is built with
specific technical requirements..." and its sentence about internet, which currently reads
"Although the AI identification process does not rely on the remote cloud server, some features such
as authentication, cloud synchronization or future Firebase integration may require an internet
connection."

**Replace that sentence with:**

> The identification itself runs on the device and needs no network, but authentication does: a user
> must sign in once with a connection before the app can be used, and Firebase then keeps that
> session on the phone, so later scans work offline. The optional second-opinion feature and cloud
> backup also require connectivity; both fail quietly, and a scan is never blocked by their absence.

**Why:** this is the honest version of the abstract's offline claim, and it pre-empts the one
question a panel asks about any offline app — "what happens at the market with no signal?" The
answer is: nothing, provided you have signed in once. A first-time user at a stall with no signal
cannot start the app; say so here rather than leave it to be discovered.

---

## Then stop

Those five steps remove every contradiction between FYP1 and the built system that is visible
without reading further. Everything else in `docs/fyp1_to_fyp2_delta.md` is wording that follows
from these.

Two numbers to keep to hand while editing, so you never have to look them up again:

- Dataset: **1,766 images** — 1,237 train / 353 validation / 176 test
- Model: **ResNet50, 91.48%** on the 176-image test split; MobileNetV3Small **85.80%** at 3.87 MB
