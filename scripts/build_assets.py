#!/usr/bin/env python3
"""Generate ultra-detailed 2x2 quadrant ANSI portraits and Kitty wallpaper from Yoriichi image."""

from __future__ import annotations

import argparse
import math
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

BG_RGB = (13, 10, 11)  # #0D0A0B obsidian

# Bitmask order: bit 0 = top-left, bit 1 = top-right, bit 2 = bottom-left, bit 3 = bottom-right
QUADRANT_CHARS = [
    " ", "▘", "▝", "▀",
    "▖", "▌", "▞", "▛",
    "▗", "▚", "▐", "▜",
    "▄", "▙", "▟", "█",
]


def is_black_bg(r: int, g: int, b: int, threshold: int = 14) -> bool:
    return r <= threshold and g <= threshold and b <= threshold


def trim_black_border(img: Image.Image, threshold: int = 12) -> Image.Image:
    """Crop empty pure-black border into a 1:1 square so every column renders crisp detail."""
    w, h = img.size
    px = img.load()
    min_x, min_y, max_x, max_y = w, h, 0, 0
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if not is_black_bg(r, g, b, threshold):
                if x < min_x:
                    min_x = x
                if x > max_x:
                    max_x = x
                if y < min_y:
                    min_y = y
                if y > max_y:
                    max_y = y
    if min_x >= max_x or min_y >= max_y:
        return img
    side = max(max_x - min_x + 1, max_y - min_y + 1)
    pad = max(2, int(side * 0.04))
    side += pad * 2
    cx = (min_x + max_x) // 2
    cy = (min_y + max_y) // 2
    x0 = max(0, cx - side // 2)
    y0 = max(0, cy - side // 2)
    x1 = min(w, x0 + side)
    y1 = min(h, y0 + side)
    cropped = img.crop((x0, y0, x1, y1))
    if cropped.width != cropped.height:
        sq = max(cropped.width, cropped.height)
        canvas = Image.new("RGB", (sq, sq), (0, 0, 0))
        canvas.paste(cropped, ((sq - cropped.width) // 2, (sq - cropped.height) // 2))
        return canvas
    return cropped


def strip_white_bg(img: Image.Image, burgundy: bool = True) -> tuple[Image.Image, Image.Image]:
    """Convert white-background Mark art to black-bg RGB (Burgundy-tinted) and transparent RGBA."""
    rgb = img.convert("RGB")
    rgba = Image.new("RGBA", rgb.size, (0, 0, 0, 0))
    px = rgb.load()
    out_rgb = Image.new("RGB", rgb.size, (0, 0, 0))
    opx = out_rgb.load()
    apx = rgba.load()

    for y in range(rgb.height):
        for x in range(rgb.width):
            r, g, b = px[x, y]
            mn, mx = min(r, g, b), max(r, g, b)
            # Neutral light background -> transparent / pure black
            if mn > 170 and (mx - mn) < 42:
                continue
            if burgundy:
                if r > g + 18 and g > 95:
                    # Anti-aliased outer edge -> soft deep Burgundy wine
                    alpha = max(0, min(255, int((255 - g) * 2.2)))
                    cr, cg, cb = 104, 12, 34
                    opx[x, y] = (cr, cg, cb)
                    apx[x, y] = (cr, cg, cb, alpha)
                else:
                    # Preserve natural shading while shifting pure red -> rich Burgundy (#800020..#9E1938)
                    lum = max(0.28, min(1.12, r / 172.0))
                    cr = min(255, int(146 * lum))
                    cg = min(255, int(16 * lum))
                    cb = min(255, int(48 * lum))
                    opx[x, y] = (cr, cg, cb)
                    apx[x, y] = (cr, cg, cb, 255)
            else:
                if r > g + 18 and g > 95:
                    alpha = max(0, min(255, int((255 - g) * 2.2)))
                    cr, cg, cb = max(120, r - 30), max(10, g // 5), max(10, b // 5)
                    opx[x, y] = (cr, cg, cb)
                    apx[x, y] = (cr, cg, cb, alpha)
                else:
                    opx[x, y] = (r, g, b)
                    apx[x, y] = (r, g, b, 255)
    return out_rgb, rgba


def color_dist_sq(c1: tuple[int, int, int], c2: tuple[int, int, int]) -> int:
    return (c1[0] - c2[0]) ** 2 + (c1[1] - c2[1]) ** 2 + (c1[2] - c2[2]) ** 2


def best_quadrant_cell(
    p00: tuple[int, int, int],
    p10: tuple[int, int, int],
    p01: tuple[int, int, int],
    p11: tuple[int, int, int],
) -> tuple[str, tuple[int, int, int] | None, tuple[int, int, int] | None]:
    """Fit 4 RGB sub-pixels into the best 2x2 Unicode quadrant glyph + fg/bg colors."""
    pixels = [p00, p10, p01, p11]
    empty = [is_black_bg(*p) for p in pixels]

    if all(empty):
        return " ", None, None

    # When some pixels are background and some are foreground, keep bg transparent (None)
    # so the portrait melts cleanly into any terminal background.
    if any(empty):
        mask = 0
        fg_pixels = []
        for idx, (p, is_bg) in enumerate(zip(pixels, empty)):
            if not is_bg:
                mask |= 1 << idx
                fg_pixels.append(p)
        n = len(fg_pixels)
        fg = (
            sum(p[0] for p in fg_pixels) // n,
            sum(p[1] for p in fg_pixels) // n,
            sum(p[2] for p in fg_pixels) // n,
        )
        return QUADRANT_CHARS[mask], fg, None

    # Compare 1x2 half-block (exact top/bottom colors) vs best 2x2 quadrant partition.
    top_avg = ((p00[0] + p10[0]) // 2, (p00[1] + p10[1]) // 2, (p00[2] + p10[2]) // 2)
    bot_avg = ((p01[0] + p11[0]) // 2, (p01[1] + p11[1]) // 2, (p01[2] + p11[2]) // 2)
    half_err = (
        color_dist_sq(p00, top_avg)
        + color_dist_sq(p10, top_avg)
        + color_dist_sq(p01, bot_avg)
        + color_dist_sq(p11, bot_avg)
    )

    best_err = half_err
    best_mask = 3  # ▀ (top two bits)
    best_fg = top_avg
    best_bg = bot_avg

    # Evaluate all non-trivial 2-group partitions of the 4 pixels (masks 1..7 cover complements).
    for mask in range(1, 8):
        fg_group = [pixels[i] for i in range(4) if mask & (1 << i)]
        bg_group = [pixels[i] for i in range(4) if not (mask & (1 << i))]
        fg = (
            sum(p[0] for p in fg_group) // len(fg_group),
            sum(p[1] for p in fg_group) // len(fg_group),
            sum(p[2] for p in fg_group) // len(fg_group),
        )
        bg = (
            sum(p[0] for p in bg_group) // len(bg_group),
            sum(p[1] for p in bg_group) // len(bg_group),
            sum(p[2] for p in bg_group) // len(bg_group),
        )
        err = sum(color_dist_sq(p, fg) for p in fg_group) + sum(color_dist_sq(p, bg) for p in bg_group)
        if err < best_err:
            best_err = err
            best_mask = mask
            best_fg = fg
            best_bg = bg

    if best_fg == best_bg:
        return "█", best_fg, None
    return QUADRANT_CHARS[best_mask], best_fg, best_bg


def render_quadrant_ansi(img: Image.Image, cols: int) -> str:
    """Render an RGB image into high-density 2x2 sub-pixel ANSI art (cols x rows)."""
    # Each character cell is ~1:2 aspect (width:height), containing 2x2 sub-pixels.
    # So target sub-pixel grid is (cols * 2) wide x (rows * 2) tall where rows = round(cols * 0.5 * h / w).
    sub_w = cols * 2
    rows = max(4, int(round((cols * 0.5) * (img.height / img.width))))
    sub_h = rows * 2

    resized = img.resize((sub_w, sub_h), Image.Resampling.LANCZOS)
    resized = resized.filter(ImageFilter.UnsharpMask(radius=1.1, percent=135, threshold=2))
    resized = ImageEnhance.Contrast(resized).enhance(1.14)
    resized = ImageEnhance.Color(resized).enhance(1.16)
    px = resized.load()

    lines: list[str] = []
    for y in range(0, sub_h, 2):
        parts: list[str] = []
        last_fg: tuple[int, int, int] | None = None
        last_bg: tuple[int, int, int] | None = None

        for x in range(0, sub_w, 2):
            ch, fg, bg = best_quadrant_cell(
                px[x, y],
                px[x + 1, y],
                px[x, y + 1],
                px[x + 1, y + 1],
            )
            if ch == " ":
                if last_fg is not None or last_bg is not None:
                    parts.append("\033[0m")
                    last_fg = None
                    last_bg = None
                parts.append(" ")
                continue

            if fg != last_fg:
                parts.append(f"\033[38;2;{fg[0]};{fg[1]};{fg[2]}m")
                last_fg = fg

            if bg is None:
                if last_bg is not None:
                    parts.append("\033[49m")
                    last_bg = None
            elif bg != last_bg:
                parts.append(f"\033[48;2;{bg[0]};{bg[1]};{bg[2]}m")
                last_bg = bg

            parts.append(ch)

        if last_fg is not None or last_bg is not None:
            parts.append("\033[0m")
        lines.append("".join(parts))

    return "\n".join(lines) + "\n"


def build_kitty_wallpaper(img: Image.Image, out_path: Path, size: tuple[int, int] = (1920, 1080)) -> None:
    """Place Yoriichi subtly on the right side of an obsidian 1080p canvas."""
    w, h = size
    canvas = Image.new("RGB", (w, h), BG_RGB)

    target_h = int(h * 0.94)
    target_w = int(target_h * (img.width / img.height))
    portrait = img.resize((target_w, target_h), Image.Resampling.LANCZOS)
    portrait = ImageEnhance.Brightness(portrait).enhance(0.45)
    portrait = ImageEnhance.Contrast(portrait).enhance(1.10)

    mask = Image.new("L", (target_w, target_h), 0)
    mask_px = mask.load()
    fade_end = int(target_w * 0.35)
    for x in range(target_w):
        alpha = int(225 * (x / fade_end)) if x < fade_end else 225
        for y in range(target_h):
            r, g, b = portrait.getpixel((x, y))
            mask_px[x, y] = 0 if is_black_bg(r, g, b, threshold=14) else alpha

    paste_x = w - target_w - int(w * 0.02)
    paste_y = h - target_h
    canvas.paste(portrait, (paste_x, paste_y), mask)

    draw = ImageDraw.Draw(canvas)
    draw.line([(int(w * 0.55), h - 2), (w, h - 2)], fill=(140, 62, 12), width=2)
    canvas.save(out_path, format="PNG", optimize=True)


def build_strike_sound(out_path: Path) -> None:
    """Synthesize a crisp metallic Nichirin blade draw + flame whoosh WAV."""
    sr = 22050
    dur = 0.38
    n_samples = int(sr * dur)
    rng = random.Random(13)
    samples: list[int] = []
    for i in range(n_samples):
        t = i / sr
        # Metallic katana ring (harmonic partials) + decaying filtered flame whoosh
        env_blade = math.exp(-t * 14.0) * min(1.0, t / 0.008)
        blade = (
            math.sin(math.tau * 2680.0 * t) * 0.45
            + math.sin(math.tau * 4120.0 * t) * 0.30
            + math.sin(math.tau * 6240.0 * t) * 0.20
        ) * env_blade
        env_whoosh = math.sin(min(1.0, t / dur) * math.pi) * math.exp(-t * 4.5)
        whoosh = (rng.uniform(-1.0, 1.0) * 0.35 + math.sin(math.tau * (160.0 + 280.0 * t) * t) * 0.25) * env_whoosh
        val = max(-0.95, min(0.95, (blade + whoosh) * 0.55))
        samples.append(int(val * 32767))

    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))


def build_notification_icons(img: Image.Image, icons_dir: Path) -> None:
    """Create crisp 128x128 Yoriichi PNG icons for GNOME/Wayland notifications."""
    icons_dir.mkdir(parents=True, exist_ok=True)
    size = 128

    # Helper: circular Yoriichi medallion with glowing colored ring
    def make_medallion(ring_rgb: tuple[int, int, int], inner_rgb: tuple[int, int, int], out_file: Path) -> None:
        badge = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(badge)
        draw.rounded_rectangle([2, 2, size - 3, size - 3], radius=26, fill=(13, 10, 11, 255), outline=ring_rgb + (255,), width=4)

        pad = 14
        inner_sz = size - pad * 2
        portrait = img.resize((inner_sz, inner_sz), Image.Resampling.LANCZOS).convert("RGBA")
        cmask = Image.new("L", (inner_sz, inner_sz), 0)
        ImageDraw.Draw(cmask).ellipse([0, 0, inner_sz - 1, inner_sz - 1], fill=255)
        badge.paste(portrait, (pad, pad), cmask)
        draw.ellipse([pad - 2, pad - 2, size - pad + 1, size - pad + 1], outline=inner_rgb + (255,), width=3)
        badge.save(out_file, format="PNG")

    make_medallion((245, 158, 11), (251, 191, 36), icons_dir / "sun.png")
    make_medallion((220, 38, 38), (239, 68, 68), icons_dir / "mark.png")

    # Hanafuda Earring badge for Total Concentration / Rank Up
    hanafuda = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hanafuda)
    hd.rounded_rectangle([2, 2, size - 3, size - 3], radius=26, fill=(13, 10, 11, 255), outline=(245, 158, 11, 255), width=4)
    # Card frame
    cx0, cy0, cx1, cy1 = 36, 18, 92, 110
    hd.rectangle([cx0, cy0, cx1, cy1], fill=(245, 239, 230, 255), outline=(220, 38, 38, 255), width=4)
    # Red sun + rays + dark mountain base
    hd.ellipse([50, 28, 78, 56], fill=(220, 38, 38, 255))
    for rx in (40, 52, 64, 76, 88):
        hd.line([(64, 42), (rx, 84)], fill=(220, 38, 38, 255), width=3)
    hd.rectangle([cx0 + 4, 84, cx1 - 4, cy1 - 4], fill=(87, 83, 78, 255))
    hanafuda.save(icons_dir / "focus.png", format="PNG")

    # Diagonal katana slash badge for interrupted / sheathed commands
    sheathe = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheathe)
    sd.rounded_rectangle([2, 2, size - 3, size - 3], radius=26, fill=(24, 18, 20, 255), outline=(120, 113, 108, 255), width=4)
    sd.line([(24, 102), (104, 24)], fill=(220, 38, 38, 255), width=10)
    sd.line([(26, 100), (102, 26)], fill=(251, 191, 36, 255), width=4)
    sd.line([(28, 98), (100, 28)], fill=(255, 250, 235, 255), width=2)
    sheathe.save(icons_dir / "sheathe.png", format="PNG")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build high-detail Yoriichi terminal visual assets.")
    parser.add_argument("--source", required=True, type=Path, help="Source Yoriichi image path")
    parser.add_argument("--out-dir", required=True, type=Path, help="Output assets directory")
    args = parser.parse_args()

    if not args.source.is_file():
        raise FileNotFoundError(f"Source image not found: {args.source}")

    args.out_dir.mkdir(parents=True, exist_ok=True)
    raw = Image.open(args.source).convert("RGB")
    trimmed = trim_black_border(raw)

    # Keep Yoriichi face portrait preset for --face
    (args.out_dir / "yoriichi-face.ansi").write_text(render_quadrant_ansi(trimmed, cols=30), encoding="utf-8")

    # Render Demon Slayer Mark (with white background stripped) as primary sunfetch art
    mark_src = args.out_dir / "yoriichi-mark.jpg"
    if mark_src.is_file():
        mark_rgb, mark_rgba = strip_white_bg(Image.open(mark_src))
        primary = trim_black_border(mark_rgb)
        mark_rgba.save(args.out_dir / "yoriichi-mark.png", format="PNG")
    else:
        primary = trimmed

    presets = {
        "yoriichi-portrait-compact.ansi": 30,
        "yoriichi-portrait.ansi": 30,
        "yoriichi-portrait-large.ansi": 60,
        "yoriichi-portrait-ultra.ansi": 84,
    }
    for filename, cols in presets.items():
        (args.out_dir / filename).write_text(render_quadrant_ansi(primary, cols=cols), encoding="utf-8")

    build_kitty_wallpaper(trimmed, args.out_dir / "yoriichi-bg.png")
    build_strike_sound(args.out_dir / "nichirin-strike.wav")
    build_notification_icons(trimmed, args.out_dir / "icons")


if __name__ == "__main__":
    main()
