"""Build candidate intro backgrounds from the app's own variety photos.

A sharp subject reads as an advert; a blurred one reads as texture behind the type.
Both are produced from `assets/images/`, cropped to 9:16 and downsized so the launch
frame does not pay for a 3 MB PNG.
"""
import os

from PIL import Image, ImageEnhance, ImageFilter

SRC_DIR = r"C:\Users\user\OneDrive\Desktop\bananaAI\banana_ai\assets\images"
OUT_DIR = r"C:\Users\user\AppData\Local\Temp\result_mock\intro_bg"
os.makedirs(OUT_DIR, exist_ok=True)

TARGET_W, TARGET_H = 1080, 1920

SOURCES = {
    "mas": "pisang_mas.png",
    "cavendish": "pisang_cavendish.png",
    "tanduk": "pisang_tanduk.png",
}


def crop_9x16(image):
    """Centre crop to 9:16 without distorting the fruit."""
    w, h = image.size
    target_ratio = TARGET_W / TARGET_H
    if w / h > target_ratio:
        new_w = int(h * target_ratio)
        left = (w - new_w) // 2
        return image.crop((left, 0, left + new_w, h))
    new_h = int(w / target_ratio)
    top = (h - new_h) // 2
    return image.crop((0, top, w, top + new_h))


def build(name, filename, blur, darken, out_name):
    src = Image.open(os.path.join(SRC_DIR, filename)).convert("RGB")
    img = crop_9x16(src).resize((TARGET_W, TARGET_H), Image.LANCZOS)
    if blur:
        img = img.filter(ImageFilter.GaussianBlur(blur))
    img = ImageEnhance.Brightness(img).enhance(darken)
    out = os.path.join(OUT_DIR, out_name)
    img.save(out, "JPEG", quality=82, optimize=True, progressive=True)
    kb = os.path.getsize(out) / 1024
    print(f"{out_name:34s} {kb:7.0f} KB   (from {filename})")


# Blurred and dimmed: texture, not subject. The type sits on top of this.
build("mas-blur", SOURCES["mas"], blur=26, darken=0.55, out_name="banana_blur_dark.jpg")

# Sharper, but heavily dimmed, for comparison.
build("mas-soft", SOURCES["mas"], blur=8, darken=0.45, out_name="banana_soft.jpg")

# A second variety, in case the composition only works with a different frame.
build("tanduk-blur", SOURCES["tanduk"], blur=24, darken=0.5, out_name="tanduk_blur.jpg")
