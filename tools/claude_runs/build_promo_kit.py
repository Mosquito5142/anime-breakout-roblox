"""build_promo_kit.py : Build 3 Game Icons (512x512 PNG) + 6 Thumbnails (1920x1080 JPG < 3MB) + preview sheet in assets/promo/"""
import os
from PIL import Image, ImageEnhance, ImageOps, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "promo")
os.makedirs(OUT, exist_ok=True)


def enhance_cel(im: Image.Image, sat=1.18, con=1.12, sharp=1.25) -> Image.Image:
    im = im.convert("RGB")
    im = ImageEnhance.Color(im).enhance(sat)
    im = ImageEnhance.Contrast(im).enhance(con)
    im = ImageEnhance.Sharpness(im).enhance(sharp)
    return im


def vignette(im: Image.Image, strength=0.35) -> Image.Image:
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((-w * 0.12, -h * 0.12, w * 1.12, h * 1.12), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=max(w, h) * 0.12))
    dark = ImageEnhance.Brightness(im).enhance(1.0 - strength)
    return Image.composite(im, dark, mask)


def make_thumb(src_rel: str, dst_name: str, sat=1.18, con=1.12, crop_top=0.0) -> str:
    src = os.path.join(ROOT, src_rel)
    im = Image.open(src).convert("RGB")
    if crop_top > 0:
        w, h = im.size
        im = im.crop((0, int(h * crop_top), w, h))
    # Crop to 16:9 centered slightly upward (keep bottom clear per Roblox rules)
    im = ImageOps.fit(im, (1920, 1080), method=Image.Resampling.LANCZOS, centering=(0.5, 0.45))
    im = vignette(enhance_cel(im, sat=sat, con=con, sharp=1.3), strength=0.22)
    dst = os.path.join(OUT, dst_name)
    im.save(dst, "JPEG", quality=92, optimize=True)
    return dst


def make_icon_square(src_rel: str, dst_name: str, crop_box=None, sat=1.22, con=1.15) -> str:
    src = os.path.join(ROOT, src_rel)
    im = Image.open(src).convert("RGB")
    if crop_box:
        w, h = im.size
        im = im.crop((int(w * crop_box[0]), int(h * crop_box[1]), int(w * crop_box[2]), int(h * crop_box[3])))
    im = ImageOps.fit(im, (512, 512), method=Image.Resampling.LANCZOS, centering=(0.5, 0.45))
    im = vignette(enhance_cel(im, sat=sat, con=con, sharp=1.3), strength=0.28)
    dst = os.path.join(OUT, dst_name)
    im.save(dst, "PNG", optimize=True)
    return dst


# 3 Game Icons (512x512 PNG)
icons = [
    ("ICON_A_HauntedSwordsman.png", make_icon_square("assets/store_icons/1_pass_haunted_ring_swordsman.png", "ICON_A_HauntedSwordsman.png", crop_box=(0.08, 0.06, 0.92, 0.90), sat=1.15, con=1.12)),
    ("ICON_B_SleepyThunder.png", make_icon_square("tools/claude_runs/awakening_wave4/film/v_SleepyThunder_R_A6_014.jpg", "ICON_B_SleepyThunder.png", crop_box=(0.20, 0.14, 0.80, 0.90), sat=1.25, con=1.16)),
    ("ICON_C_HeroBreaker.png", make_icon_square("tools/claude_runs/awakening_wave2/film/v_SpottedSurgeon_R_A6_030.jpg", "ICON_C_HeroBreaker.png", crop_box=(0.20, 0.08, 0.80, 0.92), sat=1.24, con=1.16)),
]

# 6 Thumbnails (1920x1080 JPG < 3MB, Roblox 16:9 spec)
thumbs = [
    ("T1_SpottedSurgeon.jpg", make_thumb("tools/claude_runs/awakening_wave2/film/v_SpottedSurgeon_R_A6_030.jpg", "T1_SpottedSurgeon.jpg")),
    ("T2_HauntedSwordsman.jpg", make_thumb("tools/claude_runs/awakening_wave1/film/v_HauntedSwordsman_R_A6_061.jpg", "T2_HauntedSwordsman.jpg")),
    ("T3_SleepyThunder.jpg", make_thumb("tools/claude_runs/awakening_wave4/film/v_SleepyThunder_R_A6_032.jpg", "T3_SleepyThunder.jpg", crop_top=0.11)),
    ("T4_ShadowSovereign.jpg", make_thumb("tools/claude_runs/awakening_wave5/film/v_ShadowSovereign_R_A6_027.jpg", "T4_ShadowSovereign.jpg", crop_top=0.11)),
    ("T5_AntiMagicBoy.jpg", make_thumb("tools/claude_runs/regression_20261225-1333/AntiMagicBoy_R2.jpg", "T5_AntiMagicBoy.jpg")),
    ("T6_HeroCollection.jpg", make_thumb("tools/claude_runs/lobby_hud_redesign/click_bag.jpg", "T6_HeroCollection.jpg", sat=1.12, con=1.08)),
]

# Build preview contact sheet (1280px wide)
sheet = Image.new("RGB", (1280, 940), (18, 13, 28))
draw = ImageDraw.Draw(sheet)

# Top row: 3 Icons (240x240 each)
for i, (name, path) in enumerate(icons):
    im = Image.open(path).resize((240, 240), Image.Resampling.LANCZOS)
    x = 120 + i * 400
    sheet.paste(im, (x, 20))
    draw.text((x, 266), name, fill=(255, 210, 70))

# Bottom 2 rows: 6 Thumbnails (400x225 each)
for i, (name, path) in enumerate(thumbs):
    im = Image.open(path).resize((400, 225), Image.Resampling.LANCZOS)
    col = i % 3
    row = i // 3
    x = 26 + col * 414
    y = 305 + row * 310
    sheet.paste(im, (x, y))
    draw.text((x, y + 232), name, fill=(235, 242, 255))

preview = os.path.join(OUT, "_PROMO_PREVIEW.jpg")
sheet.save(preview, "JPEG", quality=88)
print("CREATED PROMO KIT:")
for name, path in icons + thumbs:
    print(f"  {name}: {os.path.getsize(path)//1024} KB")
print(f"  _PROMO_PREVIEW.jpg: {os.path.getsize(preview)//1024} KB")
