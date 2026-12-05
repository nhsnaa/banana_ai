# FYP1 fix walkthrough — top of the report to the bottom

Work straight down. Every item is **where → find → paste**. Nothing here needs a decision.
Numbers used throughout: **1,766 images** (1,237 train / 353 validation / 176 test),
**ResNet50 91.48%** test accuracy, **MobileNetV3Small 85.80%** at 3.87 MB.

---

# Front matter

## F1. Abstract — three typos

The abstract text is already correct in substance. Three typing errors remain.

| Find | Paste |
|---|---|
| `local varieties.mThis project` | `local varieties. This project` |
| `that is none of them instead forcing a guess` | `that is none of them instead of forcing a guess` |
| `whether they receiving the variety they paid for` | `whether they are receiving the variety they paid for` |

**Leave alone:** the sentence *"so identification works without a network connection"*. It is
true — the model runs on the phone. The sign-in requirement is a constraint, and it belongs in
3.2.4(a), not here.

## F2. Table of Contents and List of Tables — no change

Section numbers do not move, because nothing is being added or deleted at heading level.

---

# Chapter 1 — verification only

Chapter 1 was updated already. Read these four spots and confirm they say the right thing; if they
do, Chapter 1 is finished.

| Section | Should now say |
|---|---|
| 1.4, first paragraph | variety list reads **Cavendish, Pisang Shaba, Pisang Mas, Pisang Raja Udang, Pisang Tanduk** (no Pisang Awak anywhere) |
| 1.4, second paragraph | *"a fine-tuned convolutional neural network, with ResNet50 selected after benchmarking"* |
| 1.4, third paragraph | the refusal clause about the sixth output class, and LiDAR/DNA still excluded |
| 1.5 | no change — the significance argument is unaffected |

**One leftover to delete in 1.4, second paragraph.** After the new model sentence, the old one
still sits there:

> The trained model will be converted into TensorFlow Lite format so that it can be integrated into
> the mobile application.

Delete it — it repeats the sentence immediately before it, which already says the model is
converted to TensorFlow Lite so it runs on the device.

---

# Chapter 2 — four edits

## C2.1 — Section 2.1, end of the "computational efficiency" paragraph

**Find** (the last two sentences of that paragraph):

> In this project, the trained MobileNetV2 model will be convert into TensorFlow Lite format so that
> it can be use in the mobile application. This allows banana fruit images to be processed
> efficiently within the app while supporting faster prediction and a practical mobile user
> experience.

**Paste:**

> In this project, three candidate architectures — ResNet50, MobileNetV3Small and MobileNetV2 —
> were benchmarked on an identical train/validation/test split under one augmentation policy, and
> the model selected from that comparison was converted into TensorFlow Lite for on-device
> inference. ResNet50 was chosen for the shipped build while MobileNetV3Small was retained as the
> lightweight alternative, so the trade-off between accuracy and model size is measured rather than
> assumed (Chapter 4).

Everything before those two sentences stays: the literature on MobileNetV2 being suited to mobile
deployment is still true and still supports the plan that was benchmarked.

## C2.2 — Section 2.1, add three citations

**Where:** in the paragraph that discusses deep learning architectures (the one citing Mishra et al.
(2025)), after the sentence about CNN extracting detailed features.

**Paste:**

> Residual connections allow a network to grow deeper without the degradation that plain stacked
> layers suffer (He et al., 2016). For banana varieties specifically, ResNet-50 and DenseNet-121
> have both been applied to variety classification, with ResNet-50 reporting high accuracy across
> several Indonesian cultivars (Riska et al., 2025), and transfer learning across six banana
> varieties has shown that closely related cultivars remain the main source of error
> (Sheikh et al., 2025).

**Then add to the References list**, in alphabetical order, APA 7:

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

## C2.3 — Table 2.1, the "Proposed System" row

Two cells change; the Title, Key Focus and framework text stay.

**Approach cell — find:**

> Algorithm: Fine-tuned Convolutional Neural Network using MobileNetV2.

**Paste:**

> Algorithm: fine-tuned convolutional neural network, with ResNet50 selected by benchmark and
> MobileNetV3Small measured as a lightweight alternative.

**Relevance to Project cell — find:**

> Combines lightweight image classification with a local variety knowledge base to provide users
> with prediction results, confidence scores, and meaningful variety-specific information.

**Paste:**

> Combines on-device image classification with a local variety knowledge base, and reports the two
> best candidates with the physical features that separate them when the evidence is weak, instead
> of presenting a single percentage as a verdict.

## C2.4 — Section 2.3, closing paragraph

**Find:**

> Therefore, this project addresses these gaps by developing an AI-powered system specifically for
> banana variety identification in Malaysia. The proposed system is used a lightweight CNN model
> which is MobileNetV2 for species-level classification of banana fruits.

**Paste:**

> Therefore, this project addresses these gaps by developing an AI-powered system specifically for
> banana variety identification in Malaysia. The proposed system uses a fine-tuned convolutional
> neural network, selected by benchmark from three candidates, for species-level classification of
> banana fruits.

**Chapter 2 ends here.** At this point no sentence in Chapter 2 promises MobileNetV2 as the engine;
the literature still explains why lightweight CNNs were the starting point, which is what happened.

---

# Chapter 3 — fifteen items, in page order

## C3.1 — Chapter 3 introduction

**Find:** `a localized dataset featuring 665 images of five common Malaysian banana cultivars`

**Paste:** `a localized dataset of 1,766 images covering five common Malaysian banana cultivars and one non-banana class`

## C3.2 — Section 3.1.1(a)

**Find:** `if the MobileNetV2 model fails to meet the accuracy requirements`

**Paste:** `if the selected model fails to meet the accuracy requirements`

## C3.3 — Section 3.1.2(b)

**Find:** `Since this project using MobileNetV2 training, TensorFlow Lite deployment and mobile UI development`

**Paste:** `Since this project involves model training, TensorFlow Lite deployment and mobile UI development`

## C3.4 — Section 3.2.4(a), first sentence

**Find:** `Since the trained MobileNetV2 model is deployed inside the mobile application`

**Paste:** `Since the trained model is deployed inside the mobile application`

## C3.5 — Section 3.2.4(a), the internet sentence

**Find:**

> Although the AI identification process does not rely on the remote cloud server, some features
> such as authentication, cloud synchronization or future Firebase integration may require an
> internet connection.

**Paste:**

> The identification itself runs on the device and needs no network, but authentication does: a
> user must sign in once with a connection before the app can be used, and Firebase then keeps that
> session on the phone, so later scans work offline. The optional second-opinion feature and cloud
> backup also require connectivity; both fail quietly, and a scan is never blocked by their
> absence.

## C3.6 — Section 3.2.4(b)

**Find:** `for the MobileNetV2 architecture to extract and analyse critical visual features`

**Paste:** `for the model to extract and analyse critical visual features`

## C3.7 — Section 3.3.1, first paragraph

**Find:** `the trained MobileNetV2 model is converted into the TensorFlow Lite format`

**Paste:** `the selected model is converted into the TensorFlow Lite format`

## C3.8 — Section 3.3.1, the preprocessing paragraph

**Find:**

> Secondly, the preprocessing layer prepares the selected banana image before it gets passed into
> the AI model. Besides, this layer resize the image into the required input size, normalizes the
> images data (Yamin et al., 2026). Also convert the data into a suitable format for TensorFlow Lite
> inferences. This step is really important to ensure that the input image is following the same
> format used during the process in MobileNetV2 model training.

**Paste:**

> Secondly, the preprocessing layer prepares the selected banana image before it is passed into the
> model. It resizes the image to 224 × 224 pixels and converts it into a float32 tensor whose
> channel values remain in the original 0–255 range, in red-green-blue order. No mean subtraction or
> rescaling is applied in the application, because the exported graph performs its own rescaling
> internally; supplying normalised values instead would place the input outside the range the model
> was trained on. This was confirmed by the input tensor name (`serving_default_rgb_0_to_255:0`) and
> by a comparison across three input ranges, in which only the raw 0–255 range produced predictions
> above chance.

**Why this matters:** the old text promises normalisation that the app does not perform, and the
(2026) citation would then be attached to something untrue of this system. The replacement is
stronger because it reports a check you actually ran.

## C3.9 — Section 3.3.1, third paragraph

**Find:** `contains the trained MobileNetV2 model which deployed using TensorFlow Lite inside the application`

**Paste:** `contains the trained model, deployed using TensorFlow Lite inside the application`

## C3.10 — Section 3.3.2

**Find:** `where the MobileNetV2 model identifies the banana variety`

**Paste:** `where the model identifies the banana variety`

## C3.11 — Section 3.3.3

**Find:** `the MobileNetV2 model will start to analyze the visual features`

**Paste:** `the model begins to analyse the visual features`

## C3.12 — Section 3.5.1, two sentences

**Find:** `To prepare the dataset for MobileNetV2 training`
**Paste:** `To prepare the dataset for training`

**Find:** `because MobileNetV2 requires a consistent size`
**Paste:** `because the selected architecture requires a consistent input size`

## C3.13 — Section 3.5.1, delete one paragraph

**Delete entirely:**

> To provide a complete overview of the baseline data preparation phase, 665 images were collected
> across the five selected banana cultivars. Each class contains 100 images and more.

This is the one place in the report where two statements cannot both be true: the section opens by
stating 1,766 images and this paragraph, three paragraphs later, states 665. Delete it.

## C3.14 — Section 3.5.2

**Find:** `resized into the required input size for MobileNetV2`

**Paste:** `resized into the required input size for the selected architecture`

## C3.15 — Table 3.11, TensorFlow Lite row

**Find:** `Pass the image into the TensorFlow Lite MobileNetV2 model to test whether the model can predict the correct banana variety.`

**Paste:** `Pass the image into the TensorFlow Lite model to test whether it predicts the correct banana variety.`

## C3.16 — Table 3.12, Objective 3 row

**Find:**

> Objective 3: Usability and Solution Value | Feedback from real users. | Ask target users to rate
> the application using a 1-5 Likert scale after testing it. | Benchmark: An average score of 4.0 or
> higher out of 5.0.

**Paste:**

> Objective 3: Usability and Solution Value | Responses from target users completing a task sheet,
> followed by a ten-item System Usability Scale questionnaire | Participants use the app to identify
> bananas and complete set tasks without assistance, then score the ten SUS statements | Benchmark:
> a SUS score of 68 or above (the published industry average) and at least 80% of tasks completed
> without assistance. Likert ratings may be reported as supporting evidence, not as the benchmark.

**Leave Objective 2 alone:** "At least 80% accuracy" is still the right target, and 91.48% is
reported against it.

## C3.17 — Section 3.7.2, last paragraph

**Find:**

> On the technical level, this project demonstrates that a lightweight deep learning model such as
> MobileNetV2 can be deployed in a mobile application using TensorFlow Lite.

**Paste:**

> On the technical level, this project demonstrates that a 90.6 MB convolutional neural network can
> be deployed inside a mobile application through TensorFlow Lite and still return a result in
> 54–77 ms on a mid-range phone, with a 3.87 MB alternative measured at 85.80% accuracy for contexts
> where download size matters more than the last five points.

---

# When you finish

Three checks, in this order:

1. **Search the document for `MobileNetV2`.** Remaining hits should all be in Chapter 2's literature
   review, describing other people's work. Any hit that says "this project" or "our model" is missed.
2. **Search for `665`.** One hit should remain: the sentence in 3.5.2 explaining that the earlier
   count recorded the state at FYP1. Anything else is missed.
3. **Search for `4.0 or higher`.** Zero hits. The SUS row replaced it.

Then Chapters 1–3 describe the system that exists, and Chapter 4 can be written without
contradicting them.
