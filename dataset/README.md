# Dataset split provenance

Source archive: `Banana-Species-Detection.v1-experiment-a.folder (1).zip`

- sha256: `4ff3bcaeee2e35bcba514fdd6cae14beae6d6c9a930847f38ef57a8cc72854ca`
- images: 1766 (1237 train / 353 valid / 176 test)
- classes: `Cavendish`, `Pisang Mas`, `Pisang Raja Udang`, `Pisang Shaba`, `Pisang Tanduk`, `non-banana`

`split_manifest.csv` lists every image as it appears in the archive (`path_in_zip`), with its sha256 and byte size. The split was created in Roboflow before training; this file records it rather than re-defining it.

## Caveat that belongs in the report

Test images were inspected during earlier experiments while choosing augmentations and architectures. The split is therefore an honest bookkeeping record, not a pristine blind hold-out. Say so wherever these numbers are quoted.
