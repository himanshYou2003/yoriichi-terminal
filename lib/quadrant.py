"""Vectorized NumPy 2x2 Unicode quadrant RGB encoder for 30+ FPS terminal visuals."""

from __future__ import annotations

import numpy as np

# Bitmask: bit 0=TL, bit 1=TR, bit 2=BL, bit 3=BR
QUADRANT_CHARS = (
    " ", "▘", "▝", "▀",
    "▖", "▌", "▞", "▛",
    "▗", "▚", "▐", "▜",
    "▄", "▙", "▟", "█",
)

RST = "\033[0m"


def encode_rgb_quadrants(rgb: np.ndarray, bg_threshold: int = 10) -> list[str]:
    """Encode an (H, W, 3) uint8 RGB array (even H, W) into ANSI quadrant lines."""
    h, w, _ = rgb.shape
    h2 = h & ~1
    w2 = w & ~1
    if h2 == 0 or w2 == 0:
        return []

    arr = rgb[:h2, :w2].astype(np.int32)
    # Reshape to (rows, 2, cols, 2, 3) -> (rows, cols, 4, 3)
    cells = arr.reshape(h2 // 2, 2, w2 // 2, 2, 3).transpose(0, 2, 1, 3, 4).reshape(h2 // 2, w2 // 2, 4, 3)
    luma = (cells[..., 0] * 30 + cells[..., 1] * 59 + cells[..., 2] * 11) // 100  # (rows, cols, 4)

    max_rgb = cells.max(axis=(2, 3))  # (rows, cols)
    luma_min = luma.min(axis=2)
    luma_max = luma.max(axis=2)
    thresh = (luma_min + luma_max) // 2

    # Determine binary mask per subpixel (4 bits)
    hi_mask = luma >= thresh[..., None]  # (rows, cols, 4)
    # Ensure at least one bit when luma_max > luma_min
    bits = (
        hi_mask[..., 0].astype(np.int32)
        | (hi_mask[..., 1].astype(np.int32) << 1)
        | (hi_mask[..., 2].astype(np.int32) << 2)
        | (hi_mask[..., 3].astype(np.int32) << 3)
    )

    hi_cnt = np.maximum(1, hi_mask.sum(axis=2, keepdims=True))
    lo_mask = ~hi_mask
    lo_cnt = np.maximum(1, lo_mask.sum(axis=2, keepdims=True))

    fg_rgb = (cells * hi_mask[..., None]).sum(axis=2) // hi_cnt  # (rows, cols, 3)
    bg_rgb = (cells * lo_mask[..., None]).sum(axis=2) // lo_cnt

    rows_n, cols_n = max_rgb.shape
    luma_span = luma_max - luma_min

    out_lines: list[str] = []
    for r in range(rows_n):
        row_max = max_rgb[r]
        if int(row_max.max()) <= bg_threshold:
            out_lines.append("")
            continue
        parts: list[str] = []
        last_fg: tuple[int, int, int] | None = None
        last_bg: tuple[int, int, int] | None = None
        r_bits = bits[r]
        r_span = luma_span[r]
        r_fg = fg_rgb[r]
        r_bg = bg_rgb[r]

        for c in range(cols_n):
            if int(row_max[c]) <= bg_threshold:
                if last_fg is not None or last_bg is not None:
                    parts.append(RST)
                    last_fg = None
                    last_bg = None
                parts.append(" ")
                continue

            span = int(r_span[c])
            fg = (int(r_fg[c, 0]), int(r_fg[c, 1]), int(r_fg[c, 2]))

            if span <= 8 or int(r_bits[c]) == 15:
                if fg != last_fg:
                    parts.append(f"\033[38;2;{fg[0]};{fg[1]};{fg[2]}m")
                    last_fg = fg
                if last_bg is not None:
                    parts.append("\033[49m")
                    last_bg = None
                parts.append("█")
                continue

            bg_c = (int(r_bg[c, 0]), int(r_bg[c, 1]), int(r_bg[c, 2]))
            has_bg = max(bg_c) > bg_threshold

            if fg != last_fg:
                parts.append(f"\033[38;2;{fg[0]};{fg[1]};{fg[2]}m")
                last_fg = fg
            if not has_bg:
                if last_bg is not None:
                    parts.append("\033[49m")
                    last_bg = None
            elif bg_c != last_bg:
                parts.append(f"\033[48;2;{bg_c[0]};{bg_c[1]};{bg_c[2]}m")
                last_bg = bg_c

            parts.append(QUADRANT_CHARS[int(r_bits[c])])

        if last_fg is not None or last_bg is not None:
            parts.append(RST)
        out_lines.append("".join(parts).rstrip())
    return out_lines
