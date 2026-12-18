#!/usr/bin/env python3
"""
Generator aset branding Google Play Store + clean in-app Icon/Boot Splash
untuk Gasing Nusantara (id.nufat.gasingnusantara).

Menghasilkan aset 100% orisinal berbasis render 3D Sculta (tanpa kotak putih,
true Porter-Duff alpha compositing, nol missing-glyph Unicode):
  - assets/icon_512.png (512x512 RGB) & assets/boot_splash.png (1280x720 RGB)
  - playstore/icon_512.png (512x512 RGB)
  - playstore/{id,en}/feature_graphic.png (1024x500 RGB)
  - playstore/{id,en}/phone_1.png .. phone_5.png (1920x1080 RGB, 16:9 Landscape)
"""

import math
import os
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path("/data/data/com.termux/files/home/gasing-nusantara")
ASSETS = ROOT / "assets"
PREV = ASSETS / "previews"
OUT = ROOT / "playstore"

FONT_FLEX = "/system/fonts/RobotoFlex-Regular.ttf"
FONT_BOLD = "/system/fonts/SourceSansPro-Bold.ttf"
FONT_FALLBACK = "/system/fonts/DroidSans-Bold.ttf"

_FONT_CACHE = {}


def get_font(size: int, weight: int = 850) -> ImageFont.FreeTypeFont:
    key = (size, weight)
    if key in _FONT_CACHE:
        return _FONT_CACHE[key]
    if os.path.exists(FONT_FLEX):
        try:
            f = ImageFont.truetype(FONT_FLEX, size)
            try:
                axes = f.get_variation_axes()
                vals = []
                for a in axes:
                    nm = a["name"].decode("utf-8", errors="ignore").lower()
                    if "weight" in nm:
                        vals.append(min(max(weight, a["minimum"]), a["maximum"]))
                    elif "optical" in nm:
                        vals.append(min(max(size, a["minimum"]), a["maximum"]))
                    else:
                        vals.append(a["default"])
                f.set_variation_by_axes(vals)
            except Exception:
                pass
            _FONT_CACHE[key] = f
            return f
        except Exception:
            pass
    for p in (FONT_BOLD, FONT_FALLBACK):
        if os.path.exists(p):
            f = ImageFont.truetype(p, size)
            _FONT_CACHE[key] = f
            return f
    f = ImageFont.load_default()
    _FONT_CACHE[key] = f
    return f


# ---------- TRUE PORTER-DUFF PRIMITIVES ----------

def alpha_rounded_rect(img: Image.Image, box, radius: int, fill=None, outline=None, width: int = 1):
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    pad = max(4, width + 2)
    px0, py0 = x0 - pad, y0 - pad
    pw, ph = (x1 - x0) + pad * 2, (y1 - y0) + pad * 2
    if pw <= 0 or ph <= 0:
        return
    layer = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle(
        (pad, pad, pad + (x1 - x0), pad + (y1 - y0)),
        radius=radius,
        fill=fill,
        outline=outline,
        width=width,
    )
    cx0, cy0 = max(0, px0), max(0, py0)
    cx1, cy1 = min(img.width, px0 + pw), min(img.height, py0 + ph)
    if cx1 <= cx0 or cy1 <= cy0:
        return
    img.alpha_composite(layer.crop((cx0 - px0, cy0 - py0, cx1 - px0, cy1 - py0)), (cx0, cy0))


def alpha_ellipse(img: Image.Image, box, fill=None, outline=None, width: int = 1, blur: float = 0.0):
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    pad = max(6, int(blur * 2.5) + width + 4)
    px0, py0 = x0 - pad, y0 - pad
    pw, ph = (x1 - x0) + pad * 2, (y1 - y0) + pad * 2
    if pw <= 0 or ph <= 0:
        return
    layer = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.ellipse((pad, pad, pad + (x1 - x0), pad + (y1 - y0)), fill=fill, outline=outline, width=width)
    if blur > 0.1:
        layer = layer.filter(ImageFilter.GaussianBlur(blur))
    cx0, cy0 = max(0, px0), max(0, py0)
    cx1, cy1 = min(img.width, px0 + pw), min(img.height, py0 + ph)
    if cx1 <= cx0 or cy1 <= cy0:
        return
    img.alpha_composite(layer.crop((cx0 - px0, cy0 - py0, cx1 - px0, cy1 - py0)), (cx0, cy0))


def draw_star5(img: Image.Image, cx: float, cy: float, r_out: float, fill=(255, 208, 64, 255), outline=(120, 62, 12, 220)):
    r_in = r_out * 0.44
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    pad = int(r_out + 6)
    x0, y0 = int(cx - pad), int(cy - pad)
    layer = Image.new("RGBA", (pad * 2, pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    lpts = [(px - x0, py - y0) for px, py in pts]
    d.polygon(lpts, fill=fill, outline=outline)
    img.alpha_composite(layer, (x0, y0))


def draw_checkmark(img: Image.Image, cx: float, cy: float, size: float, color=(255, 255, 255, 255), width: int = 5):
    pad = int(size + width + 4)
    x0, y0 = int(cx - pad), int(cy - pad)
    layer = Image.new("RGBA", (pad * 2, pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    p1 = (pad - size * 0.46, pad + size * 0.02)
    p2 = (pad - size * 0.10, pad + size * 0.36)
    p3 = (pad + size * 0.48, pad - size * 0.32)
    d.line([p1, p2, p3], fill=color, width=width, joint="curve")
    img.alpha_composite(layer, (x0, y0))


def draw_text_shadow(img: Image.Image, pos, text: str, font, fill=(255, 246, 224, 255),
                     shadow=(14, 6, 2, 210), offset=(0, 3), anchor="la", stroke_width=0, stroke_fill=None):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    if shadow:
        d.text((pos[0] + offset[0], pos[1] + offset[1]), text, font=font, fill=shadow, anchor=anchor)
    d.text(pos, text, font=font, fill=fill, anchor=anchor, stroke_width=stroke_width, stroke_fill=stroke_fill)
    img.alpha_composite(layer)


def wrap_lines(text: str, font, max_w: int):
    dummy = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    words = text.split()
    lines = []
    cur = ""
    for w in words:
        cand = f"{cur} {w}".strip()
        bbox = dummy.textbbox((0, 0), cand, font=font)
        if bbox[2] - bbox[0] <= max_w or not cur:
            cur = cand
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def make_radial_bg(size, c_inner, c_mid, c_outer, center=(0.5, 0.45)):
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = w * center[0], h * center[1]
    r = np.sqrt(((xx - cx) / (w * 0.72)) ** 2 + ((yy - cy) / (h * 0.72)) ** 2)
    r = np.clip(r, 0.0, 1.0)
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    for i in range(3):
        t1 = np.clip(r * 2.0, 0.0, 1.0)
        t2 = np.clip((r - 0.5) * 2.0, 0.0, 1.0)
        v1 = c_inner[i] * (1 - t1) + c_mid[i] * t1
        rgb[:, :, i] = np.where(r < 0.5, v1, c_mid[i] * (1 - t2) + c_outer[i] * t2)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def add_sunburst(canvas: Image.Image, cx: int, cy: int, max_r: int, color=(252, 198, 76), count=20, alpha_val=20):
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for i in range(count):
        a0 = (i * 2 * math.pi) / count
        a1 = a0 + (math.pi / count) * 0.42
        pts = [
            (cx, cy),
            (cx + max_r * math.cos(a0), cy + max_r * math.sin(a0)),
            (cx + max_r * math.cos(a1), cy + max_r * math.sin(a1)),
        ]
        d.polygon(pts, fill=(*color, alpha_val))
    return Image.alpha_composite(canvas, overlay)


def add_sparks(canvas: Image.Image, cx: float, cy: float, r_min: float, r_max: float, count=36, seed=42):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = np.random.default_rng(seed)
    for _ in range(count):
        ang = rng.uniform(0, 2 * math.pi)
        r0 = rng.uniform(r_min, r_max)
        ln = rng.uniform(16, 48)
        x0, y0 = cx + math.cos(ang) * r0, cy + math.sin(ang) * r0 * 0.65
        x1, y1 = cx + math.cos(ang) * (r0 + ln), cy + math.sin(ang) * (r0 + ln) * 0.65
        col = (255, int(rng.integers(200, 245)), int(rng.integers(80, 150)), int(rng.integers(120, 235)))
        d.line((x0, y0, x1, y1), fill=col, width=int(rng.integers(2, 5)))
    layer = layer.filter(ImageFilter.GaussianBlur(0.8))
    canvas.alpha_composite(layer)


def extract_iso_clean(path: Path, bg_tol: float = 26.0) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    crop = im.crop((w // 2 + 4, h // 2 + 4, w - 2, h - 2))
    arr = np.array(crop, dtype=np.float32)
    ch, cw, _ = arr.shape
    bg_rgb = np.median(
        np.concatenate([arr[0, :, :3], arr[-1, :, :3], arr[:, 0, :3], arr[:, -1, :3]], axis=0),
        axis=0,
    )
    arr[:36, :64, :3] = bg_rgb
    dist = np.linalg.norm(arr[:, :, :3] - bg_rgb[None, None, :], axis=2)

    bg_mask = np.zeros((ch, cw), dtype=bool)
    q = deque()
    for x in range(cw):
        if dist[0, x] < bg_tol:
            bg_mask[0, x] = True
            q.append((0, x))
        if dist[ch - 1, x] < bg_tol:
            bg_mask[ch - 1, x] = True
            q.append((ch - 1, x))
    for y in range(ch):
        if dist[y, 0] < bg_tol:
            bg_mask[y, 0] = True
            q.append((y, 0))
        if dist[y, cw - 1] < bg_tol:
            bg_mask[y, cw - 1] = True
            q.append((y, cw - 1))

    while q:
        y, x = q.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < ch and 0 <= nx < cw and not bg_mask[ny, nx] and dist[ny, nx] < bg_tol:
                bg_mask[ny, nx] = True
                q.append((ny, nx))

    rgba = np.array(crop, dtype=np.uint8)
    rgba[:, :, 3] = np.where(bg_mask, 0, 255).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    bbox = out.getbbox()
    return out.crop(bbox) if bbox else out


def paste_sprite(canvas: Image.Image, sp: Image.Image, target_h: int, cx: float, cy: float,
                 tilt_deg: float = 0.0, shadow_offset=(0, 16), shadow_blur=18):
    sc = target_h / sp.height
    rs = sp.resize((int(sp.width * sc), int(sp.height * sc)), Image.Resampling.LANCZOS)
    if abs(tilt_deg) > 0.1:
        rs = rs.rotate(tilt_deg, resample=Image.Resampling.BICUBIC, expand=True)
    pad = shadow_blur * 2 + max(abs(shadow_offset[0]), abs(shadow_offset[1])) + 6
    layer = Image.new("RGBA", (rs.width + pad * 2, rs.height + pad * 2), (0, 0, 0, 0))
    alpha = rs.split()[3]
    sh = Image.new("RGBA", rs.size, (10, 4, 0, 185))
    sh.putalpha(alpha.point(lambda a: int(a * 0.72)))
    layer.paste(sh, (pad + shadow_offset[0], pad + shadow_offset[1]), sh)
    layer = layer.filter(ImageFilter.GaussianBlur(shadow_blur))
    layer.alpha_composite(rs, (pad, pad))

    x0 = int(round(cx - rs.width / 2)) - pad
    y0 = int(round(cy - rs.height / 2)) - pad
    cx0, cy0 = max(0, x0), max(0, y0)
    cx1, cy1 = min(canvas.width, x0 + layer.width), min(canvas.height, y0 + layer.height)
    if cx1 > cx0 and cy1 > cy0:
        canvas.alpha_composite(layer.crop((cx0 - x0, cy0 - y0, cx1 - x0, cy1 - y0)), (cx0, cy0))


def draw_pill(img: Image.Image, x: int, y: int, text: str, font, bg=(245, 178, 42, 48),
              border=(252, 206, 86, 175), fg=(255, 244, 214, 255), px=22, py=10, center_x=None):
    dummy = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    bb = dummy.textbbox((0, 0), text, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    w, h = tw + px * 2, th + py * 2 + 4
    if center_x is not None:
        x = int(round(center_x - w / 2))
    alpha_rounded_rect(img, (x, y, x + w, y + h), radius=h // 2, fill=bg, outline=border, width=2)
    draw_text_shadow(img, (x + w / 2, y + h / 2), text, font, fill=fg, shadow=(12, 6, 2, 160), offset=(0, 2), anchor="mm")
    return w, h


def draw_header_band(canvas: Image.Image, eyebrow: str, title: str, subtitle: str):
    w = canvas.width
    alpha_rounded_rect(canvas, (48, 34, w - 48, 214), radius=26, fill=(24, 12, 6, 165),
                       outline=(248, 194, 72, 115), width=2)
    f_eye = get_font(26, 800)
    f_tit = get_font(58, 900)
    f_sub = get_font(28, 600)
    draw_pill(canvas, 82, 54, eyebrow, f_eye, bg=(245, 168, 32, 62), border=(255, 212, 92, 195), fg=(255, 232, 152, 255), px=18, py=6)
    draw_text_shadow(canvas, (82, 108), title, f_tit, fill=(255, 244, 212, 255), offset=(0, 4),
                     stroke_width=2, stroke_fill=(44, 18, 6, 220))
    draw_text_shadow(canvas, (82, 172), subtitle, f_sub, fill=(238, 212, 168, 235), offset=(0, 2))


# ---------- LOAD CLEAN 3D SCULTA ASSETS ----------

SPR = {
    "pusaka": extract_iso_clean(PREV / "gasing_pusaka.png"),
    "panggal": extract_iso_clean(PREV / "gasing_panggal.png"),
    "jantung": extract_iso_clean(PREV / "gasing_jantung.png"),
    "piring": extract_iso_clean(PREV / "gasing_piring.png"),
    "berembang": extract_iso_clean(PREV / "gasing_berembang.png"),
    "arena": extract_iso_clean(PREV / "arena_gelanggang.png"),
    "candi": extract_iso_clean(PREV / "prop_candi_gate.png"),
}


# ---------- 1. ICON 512x512 & BOOT SPLASH 1280x720 ----------

def build_icon_and_splash():
    S = 1024
    ic = make_radial_bg((S, S), (112, 58, 26), (52, 24, 12), (22, 10, 6), center=(0.5, 0.46))
    ic = add_sunburst(ic, S // 2, S // 2, int(S * 0.72), color=(250, 198, 74), count=16, alpha_val=24)
    alpha_ellipse(ic, (180, 180, S - 180, S - 180), fill=(255, 194, 68, 60), blur=68)
    alpha_ellipse(ic, (78, 78, S - 78, S - 78), outline=(244, 188, 56, 240), width=22)
    alpha_ellipse(ic, (114, 114, S - 114, S - 114), outline=(196, 124, 34, 180), width=7)
    paste_sprite(ic, SPR["pusaka"], int(S * 0.74), S / 2, S / 2 + 8, shadow_offset=(0, 24), shadow_blur=24)
    alpha_ellipse(ic, (S // 2 - 140, S - 188, S // 2 + 140, S - 142), fill=(255, 212, 92, 95), blur=22)

    icon_512 = ic.resize((512, 512), Image.Resampling.LANCZOS).convert("RGB")
    OUT.mkdir(parents=True, exist_ok=True)
    icon_512.save(OUT / "icon_512.png", "PNG", optimize=True)
    icon_512.save(ASSETS / "icon_512.png", "PNG", optimize=True)

    # Clean 1280x720 boot splash (no white box!)
    W, H = 1280, 720
    sp = make_radial_bg((W, H), (96, 50, 22), (44, 22, 11), (20, 10, 5), center=(0.5, 0.44))
    sp = add_sunburst(sp, W // 2, int(H * 0.44), 760, color=(252, 196, 72), count=20, alpha_val=16)
    alpha_ellipse(sp, (W // 2 - 220, H // 2 - 240, W // 2 + 220, H // 2 + 200), fill=(255, 192, 64, 52), blur=64)
    alpha_ellipse(sp, (W // 2 - 196, H // 2 - 224, W // 2 + 196, H // 2 + 168), outline=(244, 188, 56, 225), width=10)
    paste_sprite(sp, SPR["pusaka"], 330, W / 2, H * 0.45, shadow_offset=(0, 18), shadow_blur=20)
    draw_text_shadow(sp, (W / 2, H * 0.80), "GASING NUSANTARA", get_font(56, 900),
                     fill=(255, 232, 152, 255), offset=(0, 4), anchor="mm", stroke_width=2, stroke_fill=(44, 18, 6, 220))
    draw_text_shadow(sp, (W / 2, H * 0.88), "ADU PANGKAH & URI 3D", get_font(24, 700),
                     fill=(228, 196, 146, 230), offset=(0, 2), anchor="mm")
    sp.convert("RGB").save(ASSETS / "boot_splash.png", "PNG", optimize=True)


# ---------- 2. FEATURE GRAPHIC 1024x500 (Supersampled 2x -> 2048x1000) ----------

def build_feature_graphic(lang: str):
    W, H = 2048, 1000
    cv = make_radial_bg((W, H), (118, 62, 26), (52, 26, 14), (20, 10, 6), center=(0.66, 0.48))
    cv = add_sunburst(cv, int(W * 0.68), int(H * 0.50), 1400, color=(255, 200, 74), count=24, alpha_val=20)
    alpha_ellipse(cv, (920, 120, 1960, 920), fill=(255, 184, 64, 62), blur=95)

    # Right side: Arena + 3 Gasing 3D clash
    paste_sprite(cv, SPR["arena"], 520, 1440, 665, shadow_offset=(0, 22), shadow_blur=28)
    alpha_ellipse(cv, (1240, 430, 1640, 630), fill=(255, 224, 114, 120), blur=42)
    paste_sprite(cv, SPR["panggal"], 320, 1160, 430, tilt_deg=14, shadow_offset=(0, 18), shadow_blur=22)
    paste_sprite(cv, SPR["berembang"], 315, 1735, 435, tilt_deg=-13, shadow_offset=(0, 18), shadow_blur=22)
    paste_sprite(cv, SPR["pusaka"], 465, 1445, 390, tilt_deg=-4, shadow_offset=(0, 24), shadow_blur=26)
    add_sparks(cv, 1445, 430, 140, 360, count=42, seed=77)

    # Left side: Branding typography + 3 feature pills
    alpha_rounded_rect(cv, (76, 86, 980, 914), radius=42, fill=(24, 11, 5, 155), outline=(248, 196, 72, 125), width=4)
    if lang == "id":
        eyebrow = "DUEL GASING 3D ORISINAL"
        title_1 = "GASING"
        title_2 = "NUSANTARA"
        sub = "Adu Pangkah & Uri Realistis di 5 Gelanggang Daerah"
        pills = ["11 Gasing 3D", "6 Gaya Jurus", "100% Offline"]
    else:
        eyebrow = "ORIGINAL 3D SPINNING TOP DUEL"
        title_1 = "GASING"
        title_2 = "NUSANTARA"
        sub = "Traditional Indonesian Top Battles Across 5 Arenas"
        pills = ["11 3D Tops", "6 Skill Arts", "100% Offline"]

    draw_pill(cv, 124, 144, eyebrow, get_font(34, 800), bg=(245, 168, 32, 65),
              border=(255, 212, 92, 200), fg=(255, 232, 152, 255), px=28, py=12)
    draw_text_shadow(cv, (124, 244), title_1, get_font(152, 900), fill=(255, 246, 218, 255),
                     offset=(0, 8), stroke_width=5, stroke_fill=(56, 22, 6, 235))
    draw_text_shadow(cv, (124, 392), title_2, get_font(126, 900), fill=(255, 204, 72, 255),
                     offset=(0, 8), stroke_width=5, stroke_fill=(56, 22, 6, 235))

    y_sub = 560
    for line in wrap_lines(sub, get_font(44, 650), 800):
        draw_text_shadow(cv, (124, y_sub), line, get_font(44, 650), fill=(242, 220, 182, 240), offset=(0, 3))
        y_sub += 56

    px = 124
    for p in pills:
        pw, _ = draw_pill(cv, px, 742, p, get_font(34, 800), bg=(46, 24, 12, 210),
                          border=(248, 194, 72, 185), fg=(255, 236, 176, 255), px=24, py=14)
        px += pw + 18

    out_dir = OUT / lang
    out_dir.mkdir(parents=True, exist_ok=True)
    cv.resize((1024, 500), Image.Resampling.LANCZOS).convert("RGB").save(out_dir / "feature_graphic.png", "PNG", optimize=True)


# ---------- 3. FIVE 1920x1080 (16:9 LANDSCAPE) SCREENSHOTS ----------

def build_phone_1(lang: str):
    """Duel Gelanggang Mangkok Kerucut 3D + HUD & Glass Controls."""
    W, H = 1920, 1080
    cv = make_radial_bg((W, H), (132, 74, 34), (62, 30, 16), (22, 11, 6), center=(0.5, 0.56))
    cv = add_sunburst(cv, W // 2, int(H * 0.54), 1180, color=(255, 202, 76), count=24, alpha_val=18)

    # Background Candi Gates flanking arena
    paste_sprite(cv, SPR["candi"], 340, 250, 520, shadow_offset=(0, 16), shadow_blur=20)
    paste_sprite(cv, SPR["candi"], 340, W - 250, 520, shadow_offset=(0, 16), shadow_blur=20)

    # Central Bowl Arena + Intense Clash
    alpha_ellipse(cv, (380, 310, W - 380, 960), fill=(255, 190, 72, 58), blur=80)
    paste_sprite(cv, SPR["arena"], 620, W / 2, 690, shadow_offset=(0, 26), shadow_blur=30)
    alpha_ellipse(cv, (W // 2 - 220, 490, W // 2 + 220, 710), fill=(255, 232, 128, 135), blur=45)
    paste_sprite(cv, SPR["pusaka"], 365, W / 2 - 175, 560, tilt_deg=11, shadow_offset=(0, 22), shadow_blur=22)
    paste_sprite(cv, SPR["jantung"], 345, W / 2 + 195, 575, tilt_deg=-12, shadow_offset=(0, 22), shadow_blur=22)
    add_sparks(cv, W / 2 + 10, 585, 40, 280, count=52, seed=101)

    if lang == "id":
        draw_header_band(cv, "DUEL MULTI-CLASH 3D", "GELANGGANG MANGKOK KERUCUT",
                         "Adu ketahanan putaran & benturan beruntun — yang berhenti duluan kalah!")
        p_lbl, ai_lbl = "KAMU · PUSAKA SURYA", "AI · GASING JANTUNG"
        rpm_lbl, jurus_lbl = "PUTARAN 3.240 RPM", "JURUS SIAP!"
        btns = [("SERANG", (232, 76, 48, 220)), ("TANGKIS!", (56, 152, 236, 220)), ("JURUS", (245, 184, 38, 235))]
        joy_lbl = "GERAK"
        callout = "TANGKIS SEMPURNA!"
    else:
        draw_header_band(cv, "3D MULTI-CLASH DUEL", "CONCAVE BOWL ARENA PHYSICS",
                         "Outlast your rival through repeated clashes — first top to stop loses!")
        p_lbl, ai_lbl = "YOU · SURYA MAJAPAHIT", "AI · RIAU HEART TOP"
        rpm_lbl, jurus_lbl = "SPIN 3,240 RPM", "SKILL READY!"
        btns = [("STRIKE", (232, 76, 48, 220)), ("PARRY!", (56, 152, 236, 220)), ("SKILL", (245, 184, 38, 235))]
        joy_lbl = "STEER"
        callout = "PERFECT PARRY!"

    # In-game HUD bars overlay
    alpha_rounded_rect(cv, (76, 246, 620, 356), radius=20, fill=(20, 12, 8, 195), outline=(252, 198, 74, 175), width=2)
    draw_text_shadow(cv, (102, 260), p_lbl, get_font(24, 850), fill=(255, 228, 146, 255))
    alpha_rounded_rect(cv, (102, 296, 592, 318), radius=10, fill=(62, 38, 24, 220))
    alpha_rounded_rect(cv, (102, 296, 512, 318), radius=10, fill=(56, 214, 134, 240))
    draw_text_shadow(cv, (102, 324), rpm_lbl, get_font(20, 750), fill=(190, 248, 216, 240))
    draw_text_shadow(cv, (592, 324), jurus_lbl, get_font(20, 850), fill=(255, 214, 86, 255), anchor="ra")

    alpha_rounded_rect(cv, (W - 620, 246, W - 76, 356), radius=20, fill=(20, 12, 8, 195), outline=(242, 92, 72, 175), width=2)
    draw_text_shadow(cv, (W - 102, 260), ai_lbl, get_font(24, 850), fill=(255, 188, 172, 255), anchor="ra")
    alpha_rounded_rect(cv, (W - 592, 296, W - 102, 318), radius=10, fill=(62, 38, 24, 220))
    alpha_rounded_rect(cv, (W - 432, 296, W - 102, 318), radius=10, fill=(238, 86, 62, 240))

    # Clash Callout Banner (centered precisely)
    draw_pill(cv, 0, 316, callout, get_font(34, 900), bg=(248, 176, 36, 230),
              border=(255, 244, 190, 240), fg=(42, 16, 4, 255), px=34, py=12, center_x=W / 2)

    # Bottom-Left Glass Joystick
    alpha_ellipse(cv, (112, 774, 342, 1004), fill=(255, 244, 224, 36), outline=(255, 214, 118, 165), width=4)
    alpha_ellipse(cv, (182, 844, 272, 934), fill=(255, 206, 84, 185), outline=(255, 246, 212, 220), width=3)
    draw_text_shadow(cv, (227, 1026), joy_lbl, get_font(26, 850), fill=(255, 234, 176, 240), anchor="mm")

    # Bottom-Right 3 Glass 3D Skill Buttons
    bx_list = [W - 470, W - 310, W - 150]
    by_list = [905, 845, 905]
    for (lbl, col), bx, by in zip(btns, bx_list, by_list):
        alpha_ellipse(cv, (bx - 74, by - 74, bx + 74, by + 74), fill=col, outline=(255, 244, 214, 220), width=4)
        alpha_ellipse(cv, (bx - 56, by - 64, bx + 56, by - 14), fill=(255, 255, 255, 62))
        draw_text_shadow(cv, (bx, by), lbl, get_font(25, 900), fill=(255, 252, 242, 255), anchor="mm")

    cv.convert("RGB").save(OUT / lang / "phone_1.png", "PNG", optimize=True)


def build_phone_2(lang: str):
    """Koleksi 11 Gasing Tradisional 3D Gratis (5 hero Sculta showcase cards)."""
    W, H = 1920, 1080
    cv = make_radial_bg((W, H), (108, 56, 24), (48, 24, 13), (20, 10, 6), center=(0.5, 0.5))
    cv = add_sunburst(cv, W // 2, int(H * 0.55), 1180, color=(252, 198, 74), count=20, alpha_val=15)

    if lang == "id":
        draw_header_band(cv, "11 MODEL 3D SCULTA · SEMUA GRATIS", "KOLEKSI GASING KHAS NUSANTARA",
                         "Dari Jawa, Sunda, Betawi, Cirebon, Riau, Natuna, Lombok hingga Pusaka Majapahit!")
        cards = [
            ("panggal", "Panggal Sunda", "Jawa Barat", "PANGKAH KILAT", 82, 84, 84, (236, 168, 56)),
            ("jantung", "Gasing Jantung", "Melayu Riau", "BANTINGAN MERBAU", 93, 76, 84, (224, 96, 62)),
            ("pusaka", "Surya Majapahit", "Pusaka Nusantara", "SURYA MAJAPAHIT", 95, 92, 93, (252, 198, 58)),
            ("piring", "Piring Leper", "Kepri & Natuna", "BADAI CAKRAM", 78, 96, 86, (238, 192, 68)),
            ("berembang", "Begasing Sasak", "Lombok NTB", "BENTENG ULIN", 85, 86, 95, (218, 78, 66)),
        ]
        stat_labels = ("Pangkah", "Adu Uri", "Stabil")
        footer = "+6 Gasing lainnya: Bambu Betawi · Maung Pajajaran · Keraton Jogja · Baja Cirebon · Bara Merapi · Zamrud Parahyangan"
    else:
        draw_header_band(cv, "11 ORIGINAL 3D TOPS · ALL FREE", "TRADITIONAL NUSANTARA ROSTER",
                         "Handcrafted regional spinning tops from Java, Sunda, Riau, Natuna, Lombok & Majapahit!")
        cards = [
            ("panggal", "Panggal Sunda", "West Java", "PANGKAH KILAT", 82, 84, 84, (236, 168, 56)),
            ("jantung", "Riau Heart Top", "Malay Riau", "BANTINGAN MERBAU", 93, 76, 84, (224, 96, 62)),
            ("pusaka", "Surya Majapahit", "Legendary Relic", "SURYA MAJAPAHIT", 95, 92, 93, (252, 198, 58)),
            ("piring", "Flat Disc Top", "Natuna Islands", "BADAI CAKRAM", 78, 96, 86, (238, 192, 68)),
            ("berembang", "Begasing Sasak", "Lombok NTB", "BENTENG ULIN", 85, 86, 95, (218, 78, 66)),
        ]
        stat_labels = ("Strike", "Endure", "Stable")
        footer = "+6 More Free Tops: Betawi Bamboo · Maung Pajajaran · Keraton Jogja · Cirebon Steel · Merapi Ember · Parahyangan Jade"

    card_w = 342
    gap = 26
    start_x = (W - (card_w * 5 + gap * 4)) // 2
    for idx, (sp_key, name, region, jurus, s1, s2, s3, acc) in enumerate(cards):
        is_mid = idx == 2
        x0 = start_x + idx * (card_w + gap)
        y0 = 248 if is_mid else 274
        y1 = 942 if is_mid else 926
        border_col = (*acc, 235) if is_mid else (*acc, 145)
        bg_col = (46, 22, 10, 220) if is_mid else (28, 14, 7, 200)
        alpha_rounded_rect(cv, (x0, y0, x0 + card_w, y1), radius=26, fill=bg_col, outline=border_col, width=4 if is_mid else 2)
        alpha_ellipse(cv, (x0 + 44, y0 + 28, x0 + card_w - 44, y0 + 290), fill=(*acc, 52), blur=36)
        paste_sprite(cv, SPR[sp_key], 250 if is_mid else 222, x0 + card_w / 2, y0 + 168, shadow_offset=(0, 14), shadow_blur=16)

        draw_text_shadow(cv, (x0 + card_w / 2, y0 + 322), name, get_font(30, 900), fill=(255, 246, 222, 255), anchor="mm")
        draw_text_shadow(cv, (x0 + card_w / 2, y0 + 358), region, get_font(22, 650), fill=(226, 198, 152, 225), anchor="mm")
        draw_pill(cv, x0 + 28, y0 + 382, jurus, get_font(19, 850), bg=(*acc, 48), border=(*acc, 180),
                  fg=(255, 240, 196, 255), px=16, py=5)

        sy = y0 + 448
        for slbl, sval in zip(stat_labels, (s1, s2, s3)):
            draw_text_shadow(cv, (x0 + 28, sy), slbl, get_font(20, 750), fill=(238, 218, 184, 235))
            draw_text_shadow(cv, (x0 + card_w - 28, sy), str(sval), get_font(20, 850), fill=(255, 224, 132, 255), anchor="ra")
            bar_x0, bar_x1 = x0 + 28, x0 + card_w - 28
            alpha_rounded_rect(cv, (bar_x0, sy + 28, bar_x1, sy + 44), radius=8, fill=(68, 42, 24, 220))
            fill_w = int((bar_x1 - bar_x0) * (sval / 100.0))
            alpha_rounded_rect(cv, (bar_x0, sy + 28, bar_x0 + fill_w, sy + 44), radius=8, fill=(*acc, 240))
            sy += 62

    alpha_rounded_rect(cv, (48, 968, W - 48, 1044), radius=20, fill=(24, 12, 6, 195), outline=(248, 194, 72, 120), width=2)
    draw_text_shadow(cv, (W / 2, 1006), footer, get_font(24, 750), fill=(255, 234, 178, 245), anchor="mm")
    cv.convert("RGB").save(OUT / lang / "phone_2.png", "PNG", optimize=True)


def build_phone_3(lang: str):
    """Adu Lempar Bareng (Zona Emas) & 6 Gaya Jurus Pamungkas."""
    W, H = 1920, 1080
    cv = make_radial_bg((W, H), (114, 58, 24), (48, 24, 12), (20, 10, 6), center=(0.35, 0.54))
    cv = add_sunburst(cv, 620, 620, 1100, color=(255, 196, 72), count=22, alpha_val=18)

    if lang == "id":
        draw_header_band(cv, "MEKANIK SERU & 6 GAYA JURUS", "ADU LEMPAR BARENG & JURUS PAMUNGKAS",
                         "Lepas Lecut tepat di Zona Emas dalam 4,5 detik untuk putaran puncak & isi bar Jurus!")
        skills = [
            ("PANGKAH KILAT", "Seimbang", "Terjang lurus berkecepatan tinggi mengoyak putaran lawan.", (244, 176, 56)),
            ("LECUT BETAWI", "Kecepatan", "Akselerasi kilat & putaran balik mengejutkan dari sisi luar.", (236, 86, 68)),
            ("CAKAR MAUNG", "Pemangkah Berat", "Hantaman brutal bertenaga ganda mengguncang keseimbangan!", (250, 134, 42)),
            ("SOKO GURU EMAS", "Benteng Tangkis", "Perisai emas anti-oleng memantulkan pangkahan keras lawan.", (74, 168, 242)),
            ("BADAI CAKRAM", "Raja Adu Uri", "Memulihkan stabilitas & menguras stamina lawan saat bersenggolan.", (46, 212, 152)),
            ("SURYA MAJAPAHIT", "Legendaris", "Gelombang kejut surya 360 derajat mendominasi pusat gelanggang!", (255, 206, 62)),
        ]
        gauge_title = "ZONA EMAS"
        gauge_sub = "LEPAS!"
        timer_txt = "ADU LEMPAR: 4.5 dtk"
    else:
        draw_header_band(cv, "SIMULTANEOUS LAUNCH & 6 SKILL ARTS", "GOLDEN ZONE WHIP & ULTIMATE SKILLS",
                         "Release your launch inside the Golden Zone in 4.5s for peak RPM and charge your Skill!")
        skills = [
            ("PANGKAH KILAT", "Balanced", "High-speed dash strike that drains rival spin momentum.", (244, 176, 56)),
            ("LECUT BETAWI", "Speed", "Lightning acceleration & sharp flanking strikes around the bowl.", (236, 86, 68)),
            ("CAKAR MAUNG", "Heavy Striker", "Ferocious double-impact slam that sends rivals reeling!", (250, 134, 42)),
            ("SOKO GURU EMAS", "Defense", "Golden anti-wobble guard that reflects heavy blows back.", (74, 168, 242)),
            ("BADAI CAKRAM", "Endurance", "Boosts spin stability while sapping rival RPM on contact.", (46, 212, 152)),
            ("SURYA MAJAPAHIT", "Legendary", "360-degree golden solar shockwave dominating center stage!", (255, 206, 62)),
        ]
        gauge_title = "GOLD ZONE"
        gauge_sub = "RELEASE!"
        timer_txt = "LAUNCH DUEL: 4.5s"

    # Left 2x3 Skill Cards Grid
    gw, gh = 610, 232
    gx0, gy0 = 56, 254
    for i, (sname, stype, sdesc, col) in enumerate(skills):
        col_i = i % 2
        row_i = i // 2
        x0 = gx0 + col_i * (gw + 28)
        y0 = gy0 + row_i * (gh + 26)
        alpha_rounded_rect(cv, (x0, y0, x0 + gw, y0 + gh), radius=24, fill=(28, 14, 8, 210), outline=(*col, 175), width=3)
        alpha_rounded_rect(cv, (x0, y0, x0 + 16, y0 + gh), radius=8, fill=(*col, 240))
        draw_pill(cv, x0 + 38, y0 + 24, stype, get_font(20, 850), bg=(*col, 50), border=(*col, 185), fg=(255, 244, 212, 255), px=16, py=5)
        draw_text_shadow(cv, (x0 + 38, y0 + 74), sname, get_font(34, 900), fill=(255, 242, 202, 255))
        yy = y0 + 128
        for ln in wrap_lines(sdesc, get_font(23, 600), gw - 74):
            draw_text_shadow(cv, (x0 + 38, yy), ln, get_font(23, 600), fill=(232, 210, 176, 235))
            yy += 32

    # Right Side: Golden Zone Full-Height Launch Gauge + Gasing Pusaka
    rx0, ry0, rx1, ry1 = 1352, 254, W - 56, 1024
    alpha_rounded_rect(cv, (rx0, ry0, rx1, ry1), radius=28, fill=(24, 12, 6, 215), outline=(252, 198, 72, 185), width=3)
    draw_pill(cv, rx0 + 36, ry0 + 28, timer_txt, get_font(24, 850), bg=(238, 88, 52, 72),
              border=(255, 146, 98, 210), fg=(255, 232, 206, 255), px=20, py=8)

    paste_sprite(cv, SPR["pusaka"], 320, rx0 + 185, ry0 + 425, tilt_deg=-8, shadow_offset=(0, 18), shadow_blur=20)
    add_sparks(cv, rx0 + 185, ry0 + 425, 110, 210, count=26, seed=55)

    # Vertical Power Bar on far right
    bx0, by0, bx1, by1 = rx1 - 122, ry0 + 106, rx1 - 48, ry1 - 54
    alpha_rounded_rect(cv, (bx0, by0, bx1, by1), radius=24, fill=(52, 28, 16, 235), outline=(255, 224, 132, 180), width=3)
    # Filled portion + Golden Zone highlight
    alpha_rounded_rect(cv, (bx0 + 8, by0 + 140, bx1 - 8, by1 - 8), radius=18, fill=(242, 142, 38, 235))
    # Golden Zone band
    gz0, gz1 = by0 + 96, by0 + 216
    alpha_rounded_rect(cv, (bx0 - 6, gz0, bx1 + 6, gz1), radius=16, fill=(255, 218, 64, 240), outline=(255, 252, 220, 255), width=4)
    draw_star5(cv, (bx0 + bx1) / 2, (gz0 + gz1) / 2, 22, fill=(92, 42, 6, 255), outline=(255, 244, 180, 255))
    draw_text_shadow(cv, (rx0 + 185, ry1 - 110), gauge_title, get_font(36, 900), fill=(255, 218, 76, 255), anchor="mm")
    draw_text_shadow(cv, (rx0 + 185, ry1 - 62), gauge_sub, get_font(28, 850), fill=(255, 248, 224, 245), anchor="mm")

    cv.convert("RGB").save(OUT / lang / "phone_3.png", "PNG", optimize=True)


def build_phone_4(lang: str):
    """Bengkel Racik Paku & Tali + Preview 3D."""
    W, H = 1920, 1080
    cv = make_radial_bg((W, H), (112, 58, 24), (48, 24, 12), (20, 10, 6), center=(0.5, 0.56))
    cv = add_sunburst(cv, W // 2, 600, 1100, color=(255, 198, 74), count=20, alpha_val=16)

    if lang == "id":
        draw_header_band(cv, "BENGKEL GASING · RACIK BEBAS", "KUSTOMISASI PAKU & TALI TRADISIONAL",
                         "Sesuaikan gaya bertarungmu — kombinasi 11 Gasing, 3 Paku & 3 Tali semuanya gratis!")
        left_title = "1. PILIH PAKU (PAKSI)"
        right_title = "2. PILIH TALI LECUT"
        pakus = [
            ("Paku Besi Tumpul", "Stabil mendarat & jendela Tangkis Sempurna +5% lebih ramah.", "+8% STABIL", (148, 188, 224)),
            ("Paku Baja Runcing", "Gesekan tanah -18% — putaran Adu Uri super awet & Jurus cepat!", "+18% URI", (64, 214, 162)),
            ("Paku Kuningan Tempa", "Cengkeraman kuat untuk hantaman Serang eksplosif & anti-oleng.", "+14% PANGKAH", (252, 196, 56)),
        ]
        talis = [
            ("Tali Rami Klasik", "Tali lilitan tradisional yang ramah dengan Zona Emas lebar.", "ZONA LEBAR", (226, 178, 104)),
            ("Tali Nilon Anyam", "Lecutan cepat (+8% RPM puncak) & akurasi bidikan lebih rapat.", "+8% RPM", (84, 178, 246)),
            ("Tali Kulit & Rotan Halus", "Tali para jawara (+14% RPM puncak) & isi bar Jurus +18%!", "+18% JURUS", (246, 134, 54)),
        ]
        mid_badge = "SEMUA TERBUKA GRATIS"
    else:
        draw_header_band(cv, "WORKSHOP · FREE CUSTOMIZATION", "TUNE SPIKES & LAUNCH CORDS",
                         "Tailor your build — mix 11 Spinning Tops, 3 Spikes & 3 Launch Cords all unlocked free!")
        left_title = "1. CHOOSE SPIKE TIP"
        right_title = "2. CHOOSE LAUNCH CORD"
        pakus = [
            ("Blunt Iron Spike", "Steady landing & +5% wider Perfect Parry timing window.", "+8% STABLE", (148, 188, 224)),
            ("Sharp Steel Spike", "-18% ground friction for long Adu Uri spins & faster Skill gain!", "+18% ENDURE", (64, 214, 162)),
            ("Forged Brass Spike", "High clay grip for explosive Strike impacts & crisp rebounds.", "+14% STRIKE", (252, 196, 56)),
        ]
        talis = [
            ("Classic Hemp Cord", "Forgiving traditional wrap with a wide Golden Zone window.", "WIDE ZONE", (226, 178, 104)),
            ("Braided Nylon Cord", "Faster whip (+8% peak RPM) with tighter launch precision.", "+8% RPM", (84, 178, 246)),
            ("Rattan & Leather Cord", "Champion cord (+14% peak RPM) & +18% faster Skill charge!", "+18% SKILL", (246, 134, 54)),
        ]
        mid_badge = "ALL UNLOCKED FREE"

    # Left Column: 3 Paku
    draw_text_shadow(cv, (68, 260), left_title, get_font(30, 900), fill=(255, 224, 128, 255))
    for i, (nm, ds, bd, col) in enumerate(pakus):
        y0 = 312 + i * 234
        alpha_rounded_rect(cv, (56, y0, 628, y0 + 210), radius=24, fill=(28, 14, 8, 215), outline=(*col, 175), width=3)
        draw_text_shadow(cv, (84, y0 + 28), nm, get_font(30, 900), fill=(255, 246, 222, 255))
        draw_pill(cv, 84, y0 + 74, bd, get_font(20, 850), bg=(*col, 50), border=(*col, 190), fg=(255, 244, 214, 255), px=16, py=5)
        yy = y0 + 126
        for ln in wrap_lines(ds, get_font(22, 600), 514):
            draw_text_shadow(cv, (84, yy), ln, get_font(22, 600), fill=(230, 208, 176, 235))
            yy += 30

    # Center Pedestal: Pusaka 3D Preview
    alpha_rounded_rect(cv, (662, 254, W - 662, 1016), radius=30, fill=(26, 12, 6, 195), outline=(252, 198, 72, 195), width=3)
    alpha_ellipse(cv, (730, 350, W - 730, 820), fill=(255, 196, 68, 66), blur=62)
    paste_sprite(cv, SPR["arena"], 240, W / 2, 745, shadow_offset=(0, 14), shadow_blur=18)
    paste_sprite(cv, SPR["pusaka"], 410, W / 2, 545, tilt_deg=-5, shadow_offset=(0, 24), shadow_blur=24)
    add_sparks(cv, W / 2, 545, 150, 250, count=24, seed=88)
    draw_pill(cv, 0, 916, mid_badge, get_font(26, 900), bg=(46, 186, 114, 220),
              border=(178, 255, 212, 240), fg=(255, 255, 255, 255), px=32, py=12, center_x=W / 2)

    # Right Column: 3 Tali
    rx0 = W - 628
    draw_text_shadow(cv, (rx0 + 12, 260), right_title, get_font(30, 900), fill=(255, 224, 128, 255))
    for i, (nm, ds, bd, col) in enumerate(talis):
        y0 = 312 + i * 234
        alpha_rounded_rect(cv, (rx0, y0, W - 56, y0 + 210), radius=24, fill=(28, 14, 8, 215), outline=(*col, 175), width=3)
        draw_text_shadow(cv, (rx0 + 28, y0 + 28), nm, get_font(30, 900), fill=(255, 246, 222, 255))
        draw_pill(cv, rx0 + 28, y0 + 74, bd, get_font(20, 850), bg=(*col, 50), border=(*col, 190), fg=(255, 244, 214, 255), px=16, py=5)
        yy = y0 + 126
        for ln in wrap_lines(ds, get_font(22, 600), 514):
            draw_text_shadow(cv, (rx0 + 28, yy), ln, get_font(22, 600), fill=(230, 208, 176, 235))
            yy += 30

    cv.convert("RGB").save(OUT / lang / "phone_4.png", "PNG", optimize=True)


def build_phone_5(lang: str):
    """5 Gelanggang Daerah Nusantara & 100% Offline / Tanpa Iklan."""
    W, H = 1920, 1080
    cv = make_radial_bg((W, H), (108, 56, 24), (48, 24, 12), (20, 10, 6), center=(0.5, 0.45))
    cv = add_sunburst(cv, W // 2, 520, 1180, color=(252, 196, 72), count=22, alpha_val=15)

    if lang == "id":
        draw_header_band(cv, "5 GELANGGANG ASRI · 100% OFFLINE", "JELAJAHI TURNAMEN GASING NUSANTARA",
                         "Tantang 5 jawara dari Jawa hingga Trowulan dengan atmosfer pagi, pesisir, hingga senja!")
        stages = [
            ("Halaman Pendopo Jawa", "Jawa Tengah", "Kang Bagas · Pemula", 1, (226, 94, 58), "panggal"),
            ("Gelanggang Pangkah Riau", "Kepulauan Riau", "Bang Iskandar · Menengah", 2, (42, 178, 196), "jantung"),
            ("Dermaga Kayu Natuna", "Natuna", "Datuk Sulaiman · Mahir", 3, (238, 168, 46), "piring"),
            ("Alun-Alun Begasing Sasak", "Lombok NTB", "Lalu Wirata · Jawara", 4, (230, 74, 62), "berembang"),
            ("Pelataran Surya Majapahit", "Trowulan", "Ki Ageng Surya · Mahaguru", 5, (248, 192, 52), "pusaka"),
        ]
        trust_items = [
            ("100% Offline", "Main kapan saja tanpa kuota internet"),
            ("Tanpa Iklan", "Bebas pop-up & banner mengganggu"),
            ("Semua Gratis", "11 Gasing, Paku, Tali & 5 Map terbuka"),
            ("Ramah Keluarga", "Tanpa login & nol pelacakan data"),
        ]
    else:
        draw_header_band(cv, "5 SCENIC ARENAS · 100% OFFLINE", "CONQUER THE NUSANTARA TOURNAMENT",
                         "Challenge 5 regional masters from Java to Majapahit with handcrafted 3D atmospheres!")
        stages = [
            ("Java Pendopo Court", "Central Java", "Kang Bagas · Beginner", 1, (226, 94, 58), "panggal"),
            ("Riau Pangkah Arena", "Riau Islands", "Bang Iskandar · Normal", 2, (42, 178, 196), "jantung"),
            ("Natuna Timber Pier", "Natuna", "Datuk Sulaiman · Skilled", 3, (238, 168, 46), "piring"),
            ("Sasak Begasing Square", "Lombok NTB", "Lalu Wirata · Champion", 4, (230, 74, 62), "berembang"),
            ("Surya Majapahit Court", "Trowulan", "Ki Ageng Surya · Master", 5, (248, 192, 52), "pusaka"),
        ]
        trust_items = [
            ("100% Offline", "Play anytime with zero Wi-Fi needed"),
            ("Ad-Free", "Zero pop-ups or interrupting banners"),
            ("100% Free Unlock", "All 11 Tops, Spikes, Cords & 5 Arenas"),
            ("Family-Safe", "No sign-in & zero personal tracking"),
        ]

    # 5 Stage Cards across middle
    cw, gap = 342, 26
    sx0 = (W - (cw * 5 + gap * 4)) // 2
    for idx, (st_name, st_reg, st_opp, stars, col, sp_key) in enumerate(stages):
        x0 = sx0 + idx * (cw + gap)
        y0, y1 = 254, 796
        alpha_rounded_rect(cv, (x0, y0, x0 + cw, y1), radius=26, fill=(28, 14, 8, 215), outline=(*col, 195), width=3)
        # Top colored accent banner
        alpha_rounded_rect(cv, (x0 + 16, y0 + 16, x0 + cw - 16, y0 + 62), radius=14, fill=(*col, 72))
        draw_text_shadow(cv, (x0 + cw / 2, y0 + 39), st_reg.upper(), get_font(21, 850), fill=(255, 244, 218, 255), anchor="mm")

        alpha_ellipse(cv, (x0 + 48, y0 + 82, x0 + cw - 48, y0 + 318), fill=(*col, 50), blur=34)
        paste_sprite(cv, SPR[sp_key], 210, x0 + cw / 2, y0 + 210, shadow_offset=(0, 14), shadow_blur=14)

        # Stage Name wrapped (max 2 lines)
        yy = y0 + 344
        for ln in wrap_lines(st_name, get_font(27, 900), cw - 36):
            draw_text_shadow(cv, (x0 + cw / 2, yy), ln, get_font(27, 900), fill=(255, 244, 214, 255), anchor="mm")
            yy += 34

        draw_text_shadow(cv, (x0 + cw / 2, y0 + 436), st_opp, get_font(21, 650), fill=(226, 200, 158, 230), anchor="mm")

        # 5 Vector Stars for difficulty
        star_start = x0 + cw / 2 - (4 * 34) / 2
        for si in range(5):
            s_fill = (255, 212, 62, 255) if si < stars else (96, 68, 46, 180)
            draw_star5(cv, star_start + si * 34, y0 + 488, 14, fill=s_fill)

    # Bottom Trust Bar (4 clean vector-checkmark cards)
    tw, tgap = 434, 28
    tx0 = (W - (tw * 4 + tgap * 3)) // 2
    for idx, (tt, td) in enumerate(trust_items):
        x0 = tx0 + idx * (tw + tgap)
        y0, y1 = 834, 1022
        alpha_rounded_rect(cv, (x0, y0, x0 + tw, y1), radius=24, fill=(24, 16, 10, 220), outline=(72, 212, 142, 165), width=2)
        alpha_ellipse(cv, (x0 + 24, y0 + 52, x0 + 96, y0 + 124), fill=(42, 182, 114, 230))
        draw_checkmark(cv, x0 + 60, y0 + 88, 28, color=(255, 255, 255, 255), width=6)
        draw_text_shadow(cv, (x0 + 116, y0 + 46), tt, get_font(30, 900), fill=(255, 246, 222, 255))
        yy = y0 + 92
        for ln in wrap_lines(td, get_font(22, 600), tw - 134):
            draw_text_shadow(cv, (x0 + 116, yy), ln, get_font(22, 600), fill=(214, 232, 218, 230))
            yy += 30

    cv.convert("RGB").save(OUT / lang / "phone_5.png", "PNG", optimize=True)


def main():
    print("Building clean Icon (512x512) & Boot Splash (1280x720)...")
    build_icon_and_splash()
    for lang in ("id", "en"):
        print(f"Building Play Store assets for [{lang}]...")
        build_feature_graphic(lang)
        build_phone_1(lang)
        build_phone_2(lang)
        build_phone_3(lang)
        build_phone_4(lang)
        build_phone_5(lang)
    print("All Gasing Nusantara Play Store assets generated successfully!")


if __name__ == "__main__":
    main()
