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

## Step 7 — Chapter 2: the MobileNetV2 sentences

The literature stays. Only these sentences change, because they speak in the present tense about
the system rather than about the literature.

**7a. Section 2.1, last two sentences of the "computational efficiency" paragraph**

Find: *"In this project, the trained MobileNetV2 model will be convert into TensorFlow Lite format
so that it can be use in the mobile application. This allows banana fruit images to be processed
efficiently within the app while supporting faster prediction and a practical mobile user
experience."*

Paste:

> In this project, three candidate architectures — ResNet50, MobileNetV3Small and MobileNetV2 —
> were benchmarked on an identical train/validation/test split under one augmentation policy, and
> the model selected from that comparison was converted into TensorFlow Lite for on-device
> inference. ResNet50 was chosen for the shipped build while MobileNetV3Small was retained as the
> lightweight alternative, so the trade-off between accuracy and model size is measured rather than
> assumed (Chapter 4).

**7b. Add the three new citations in 2.1**, in the paragraph about deep learning architectures:

> Residual connections allow a network to grow deeper without the degradation that plain stacked
> layers suffer (He et al., 2016). For banana varieties specifically, ResNet-50 and DenseNet-121
> have both been applied to variety classification, with ResNet-50 reporting high accuracy across
> several Indonesian cultivars (Riska et al., 2025), and transfer learning over six banana varieties
> has shown that closely related cultivars remain the main source of error (Sheikh et al., 2025).

**7c. Table 2.1, the "Proposed System" row — two cells**

Find in *Approach*: *"Algorithm: Fine-tuned Convolutional Neural Network using MobileNetV2."*
Paste:

> Algorithm: fine-tuned convolutional neural network, with ResNet50 selected by benchmark and
> MobileNetV3Small measured as a lightweight alternative.

Find in *Relevance to Project*: *"Combines lightweight image classification with a local variety
knowledge base to provide users with prediction results, confidence scores, and meaningful
variety-specific information."*
Paste:

> Combines on-device image classification with a local variety knowledge base, and reports the two
> best candidates with the physical features that separate them when the evidence is weak, instead
> of presenting a single percentage as a verdict.

**7d. Section 2.3, closing paragraph**

Find: *"Therefore, this project addresses these gaps by developing an AI-powered system specifically
for banana variety identification in Malaysia. The proposed system is used a lightweight CNN model
which is MobileNetV2 for species-level classification of banana fruits."*

Paste:

> Therefore, this project addresses these gaps by developing an AI-powered system specifically for
> banana variety identification in Malaysia. The proposed system uses a fine-tuned convolutional
> neural network, selected by benchmark from three candidates, for species-level classification of
> banana fruits.

---

## Step 8 — Chapter 3: nine small swaps, one deletion, one factual upgrade

**8a. Chapter 3 introduction**

Find: *"a localized dataset featuring 665 images of five common Malaysian banana cultivars"*
Paste: *"a localized dataset of 1,766 images covering five common Malaysian banana cultivars and one non-banana class"*

**8b. Section 3.1.1(a)** — Find: *"if the MobileNetV2 model fails to meet the accuracy requirements"*
Paste: *"if the selected model fails to meet the accuracy requirements"*

**8c. Section 3.1.2(b)** — Find: *"Since this project using MobileNetV2 training, TensorFlow Lite deployment and mobile UI development"*
Paste: *"Since this project involves model training, TensorFlow Lite deployment and mobile UI development"*

**8d. Section 3.2.4(a)** — Find: *"Since the trained MobileNetV2 model is deployed inside the mobile application"*
Paste: *"Since the trained model is deployed inside the mobile application"*

**8e. Section 3.2.4(a), the internet sentence** (this is Step 6 of this document) — the paragraph currently says only that *some* features *may* require internet. Replace with the concrete limit:

> The identification itself runs on the device and needs no network, but authentication does: a user must sign in once with a connection before the app can be used, and Firebase then keeps that session on the phone, so later scans work offline. The optional second-opinion feature and cloud backup also require connectivity; both fail quietly, and a scan is never blocked by their absence.

**8f. Section 3.2.4(b)** — Find: *"for the MobileNetV2 architecture to extract and analyse critical visual features"*
Paste: *"for the model to extract and analyse critical visual features"*

**8g. Section 3.3.1, three mentions**

- *"the trained MobileNetV2 model is converted into the TensorFlow Lite format"* → *"the selected model is converted into the TensorFlow Lite format"*
- *"contains the trained MobileNetV2 model which deployed using TensorFlow Lite inside the application"* → *"contains the trained model, deployed using TensorFlow Lite inside the application"*
- *"the same format used during the process in MobileNetV2 model training"* → see 8h

**8h. Section 3.3.1, preprocessing — a factual upgrade worth making**

The paragraph currently says the layer "normalizes the images data". The shipped model does not
normalise on the app side: the graph rescales internally, and the app feeds raw 0–255 RGB. That was
verified two ways — the input tensor is named `serving_default_rgb_0_to_255:0`, and a scaling probe
over 48 images scored 87.5% at raw 0–255 against 16.7% (chance) at both 0–1 and −1..1.

Paste:

> The preprocessing layer resizes the image to 224 × 224 pixels and converts it into a float32
> tensor whose channel values are left in the original 0–255 range, in red-green-blue order. No
> mean subtraction or rescaling is applied in the application, because the exported graph performs
> its own rescaling internally; feeding normalised values instead would place the input outside the
> range the model was trained on. This was confirmed by the input tensor name and by a scaling
> comparison across three input ranges, where only the raw 0–255 range produced predictions above
> chance.

**8i. Section 3.3.2** — Find: *"where the MobileNetV2 model identifies the banana variety"*
Paste: *"where the model identifies the banana variety"*

**8j. Section 3.3.3** — Find: *"the MobileNetV2 model will start to analyze the visual features"*
Paste: *"the model begins to analyse the visual features"*

**8k. Section 3.5.1, two mentions** — Find: *"To prepare the dataset for MobileNetV2 training"* and *"because MobileNetV2 requires a consistent size"*
Paste: *"To prepare the dataset for training"* and *"because the selected architecture requires a consistent input size"*

**8l. Section 3.5.1, delete one paragraph**

Delete entirely:

> To provide a complete overview of the baseline data preparation phase, 665 images were collected
> across the five selected banana cultivars. Each class contains 100 images and more.

It contradicts the 1,766-image paragraph three paragraphs above it, and there is no way to read both
as true.

**8m. Section 3.5.2** — Find: *"resized into the required input size for MobileNetV2"*
Paste: *"resized into the required input size for the selected architecture"*

**8n. Table 3.11, TensorFlow Lite row** — Find: *"Pass the image into the TensorFlow Lite MobileNetV2 model to test whether the model can predict the correct banana variety."*
Paste: *"Pass the image into the TensorFlow Lite model to test whether it predicts the correct banana variety."*

**8o. Section 3.7.2, last paragraph** — Find: *"this project demonstrates that a lightweight deep learning model such as MobileNetV2 can be deployed in a mobile application using TensorFlow Lite."*
Paste:

> this project demonstrates that a 90.6 MB convolutional neural network can be deployed inside a
> mobile application through TensorFlow Lite and still return a result in 54–77 ms on a mid-range
> phone, with a 3.87 MB alternative measured at 85.80% accuracy for contexts where download size
> matters more than the last five points.

That single sentence is the strongest technical claim in the report, because every number in it was
measured rather than assumed.

---

## Step 9 — Table 3.12, the SUS benchmark (still outstanding)

Find: *"Objective 3: Usability and Solution Value | Feedback from real users. | Ask target users to
rate the application using a 1-5 Likert scale after testing it. | Benchmark: An average score of 4.0
or higher out of 5.0."*

Paste:

> Objective 3: Usability and Solution Value | Responses from target users completing a task sheet,
> followed by a ten-item System Usability Scale questionnaire | Participants use the app to identify
> bananas and complete set tasks without assistance, then score the ten SUS statements | Benchmark:
> a SUS score of 68 or above (the published industry average) and at least 80% of tasks completed
> without assistance. Likert ratings may be reported as supporting evidence, not as the benchmark.

---

## Then stop

Those five steps remove every contradiction between FYP1 and the built system that is visible
without reading further. Everything else in `docs/fyp1_to_fyp2_delta.md` is wording that follows
from these.

Two numbers to keep to hand while editing, so you never have to look them up again:

- Dataset: **1,766 images** — 1,237 train / 353 validation / 176 test
- Model: **ResNet50, 91.48%** on the 176-image test split; MobileNetV3Small **85.80%** at 3.87 MB
