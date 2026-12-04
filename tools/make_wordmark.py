"""Render the intro wordmark to a transparent PNG.

Kept as a script so the asset can be regenerated when the copy or palette changes.
The intro uses this image instead of a Text widget because the device under test
draws double underlines under rendered text (title and subtitle alike), which no
style in the app sets.
"""
import os

from PIL import Image, ImageDraw, ImageFont

SCALE = 3
PAD = 12

TITLE = "BananaID"
SUBTITLE = "Malaysian varieties"

TITLE_COLOR = (246, 248, 239, 255)   # AppColors.text
SUB_COLOR = (142, 245, 176, 255)     # AppColors.mint

TITLE_FONT_PATH = r"C:\Windows\Fonts\seguisb.ttf"   # Segoe UI Semibold
SUB_FONT_PATH = r"C:\Windows\Fonts\segoeui.ttf"     # Segoe UI Regular

TITLE_SIZE = 76 * SCALE
SUB_SIZE = 24 * SCALE
GAP = 12 * SCALE

title_font = ImageFont.truetype(TITLE_FONT_PATH, TITLE_SIZE)
sub_font = ImageFont.truetype(SUB_FONT_PATH, SUB_SIZE)

# getlength includes kerning and advance widths; anchor="mt" centres on the same
# measurement, so the two stay consistent (manual per-character tracking did not).
title_w = title_font.getlength(TITLE)
sub_w = sub_font.getlength(SUBTITLE)

title_box = title_font.getbbox(TITLE)
sub_box = sub_font.getbbox(SUBTITLE)
title_h = title_box[3] - title_box[1]
sub_h = sub_box[3] - sub_box[1]

canvas_w = int(max(title_w, sub_w)) + PAD * 2
canvas_h = int(PAD + title_h + GAP + sub_h + PAD)

image = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)
centre = canvas_w / 2

# anchor="mt" already aligns the ascender line to y, so no bbox offset here.
draw.text(
    (centre, PAD),
    TITLE,
    font=title_font,
    fill=TITLE_COLOR,
    anchor="mt",
)
draw.text(
    (centre, PAD + title_h + GAP),
    SUBTITLE,
    font=sub_font,
    fill=SUB_COLOR,
    anchor="mt",
)

trimmed = image.crop(image.getbbox())

out = r"C:\Users\user\OneDrive\Desktop\bananaAI\banana_ai\assets\brand\wordmark.png"
os.makedirs(os.path.dirname(out), exist_ok=True)
trimmed.save(out, "PNG", optimize=True)

print(f"wrote {out}")
print(f"size: {trimmed.size[0]}x{trimmed.size[1]} px (rendered at {SCALE}x)")
print(f"aspect: {trimmed.size[0] / trimmed.size[1]:.2f}")
