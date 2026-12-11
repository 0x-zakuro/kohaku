#!/usr/bin/env python3
"""Self-contained wallpaper color extractor & theme generator (no matugen needed)."""

import colorsys
import json
import math
import os
import re
import subprocess
import sys
from pathlib import Path


def clamp(v, lo=0.0, hi=1.0):
    return max(lo, min(hi, v))


def hsl_hex(h, s, l):
    r, g, b = colorsys.hls_to_rgb(h % 1.0, clamp(l), clamp(s))
    return f"#{int(round(r * 255)):02x}{int(round(g * 255)):02x}{int(round(b * 255)):02x}"


def rel_luminance(hex_color: str) -> float:
    h = hex_color.lstrip("#")
    vals = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        vals.append(c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * vals[0] + 0.7152 * vals[1] + 0.0722 * vals[2]


def contrast_ratio(c1: str, c2: str) -> float:
    l1, l2 = rel_luminance(c1), rel_luminance(c2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def fit_contrast(h: float, s: float, bg_hex: str, target_ratio: float, light_fg: bool) -> str:
    """Adjust HSL lightness so the resulting color meets WCAG contrast against bg_hex."""
    lo, hi = (0.45, 0.90) if light_fg else (0.18, 0.55)
    best = hsl_hex(h, s, (lo + hi) / 2)
    for _ in range(12):
        mid = (lo + hi) / 2
        cand = hsl_hex(h, s, mid)
        if contrast_ratio(cand, bg_hex) >= target_ratio:
            best = cand
            if light_fg:
                hi = mid
            else:
                lo = mid
        else:
            if light_fg:
                lo = mid
            else:
                hi = mid
    return best


def extract_accents(wallpaper_path: str):
    """Downscale wallpaper via ffmpeg and pick dominant vibrant primary & secondary hues."""
    cmd = [
        "ffmpeg", "-v", "error", "-i", wallpaper_path,
        "-vf", "scale=64:64:flags=area", "-frames:v", "1",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
    ]
    raw = subprocess.check_output(cmd, timeout=10)
    buckets = {}
    for i in range(0, len(raw) - 2, 3):
        r, g, b = raw[i] / 255.0, raw[i + 1] / 255.0, raw[i + 2] / 255.0
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        # Skip near-black, near-white, and very desaturated pixels
        if l < 0.08 or l > 0.92 or s < 0.15:
            continue
        hue_bin = int(h * 36) % 36
        weight = s * (1.0 - abs(l - 0.52))
        ang = h * 2.0 * math.pi
        prev_w, prev_s, prev_x, prev_y = buckets.get(hue_bin, (0.0, 0.0, 0.0, 0.0))
        buckets[hue_bin] = (
            prev_w + weight,
            prev_s + s * weight,
            prev_x + math.cos(ang) * weight,
            prev_y + math.sin(ang) * weight,
        )

    if not buckets:
        return 0.58, 0.65, 0.72, 0.55  # pleasant blue/violet fallback

    def bin_hue(x, y):
        return (math.atan2(y, x) / (2.0 * math.pi)) % 1.0

    ranked = sorted(buckets.items(), key=lambda kv: kv[1][0], reverse=True)
    w1, sw1, x1, y1 = ranked[0][1]
    h1 = bin_hue(x1, y1)
    s1 = clamp(sw1 / w1, 0.45, 0.92)

    # Pick a distinct secondary hue (at least ~40 deg away), else shift +45 deg
    h2, s2 = (h1 + 0.12) % 1.0, clamp(s1 * 0.85, 0.40, 0.88)
    for _, (w, sw, x, y) in ranked[1:]:
        cand_h = bin_hue(x, y)
        dist = min(abs(cand_h - h1), 1.0 - abs(cand_h - h1))
        if dist >= 0.11:
            h2 = cand_h
            s2 = clamp(sw / w, 0.40, 0.88)
            break
    return h1, s1, h2, s2


def build_tokens(h1: float, s1: float, h2: float, s2: float):
    h3 = (h1 + 0.33) % 1.0
    dark_bg = hsl_hex(h1, 0.28, 0.08)
    light_bg = hsl_hex(h1, 0.38, 0.96)
    dark = {
        "primary": fit_contrast(h1, clamp(s1, 0.55, 0.95), dark_bg, 5.2, True),
        "on_primary": hsl_hex(h1, clamp(s1, 0.40, 0.80), 0.12),
        "primary_container": hsl_hex(h1, clamp(s1 * 0.80, 0.35, 0.75), 0.22),
        "secondary": fit_contrast(h2, clamp(s2, 0.50, 0.90), dark_bg, 4.8, True),
        "on_secondary": hsl_hex(h2, clamp(s2, 0.40, 0.80), 0.12),
        "secondary_container": hsl_hex(h2, clamp(s2 * 0.75, 0.30, 0.70), 0.20),
        "tertiary": fit_contrast(h3, 0.55, dark_bg, 4.8, True),
        "on_tertiary": hsl_hex(h3, 0.45, 0.14),
        "tertiary_container": hsl_hex(h3, 0.35, 0.24),
        "error": "#ff6b81",
        "on_error": "#2d0008",
        "error_container": "#4c2026",
        "surface": dark_bg,
        "on_surface": hsl_hex(h1, 0.24, 0.93),
        "surface_container_low": hsl_hex(h1, 0.28, 0.10),
        "surface_container": hsl_hex(h1, 0.26, 0.13),
        "surface_container_high": hsl_hex(h1, 0.26, 0.17),
        "surface_container_highest": hsl_hex(h1, 0.26, 0.22),
        "on_surface_variant": hsl_hex(h1, 0.22, 0.72),
        "outline_variant": hsl_hex(h1, 0.24, 0.25),
        "hover": hsl_hex(h1, 0.28, 0.19),
        "on_hover": hsl_hex(h1, 0.30, 0.92),
    }
    light = {
        "primary": fit_contrast(h1, clamp(s1, 0.55, 0.90), light_bg, 5.2, False),
        "on_primary": "#ffffff",
        "primary_container": hsl_hex(h1, clamp(s1 * 0.60, 0.30, 0.70), 0.88),
        "secondary": fit_contrast(h2, clamp(s2, 0.50, 0.85), light_bg, 4.8, False),
        "on_secondary": "#ffffff",
        "secondary_container": hsl_hex(h2, clamp(s2 * 0.55, 0.25, 0.65), 0.88),
        "tertiary": fit_contrast(h3, 0.45, light_bg, 4.8, False),
        "on_tertiary": "#ffffff",
        "tertiary_container": hsl_hex(h3, 0.40, 0.88),
        "error": "#be123c",
        "on_error": "#ffffff",
        "error_container": "#ffe4e8",
        "surface": light_bg,
        "on_surface": hsl_hex(h1, 0.22, 0.10),
        "surface_container_low": hsl_hex(h1, 0.24, 0.95),
        "surface_container": hsl_hex(h1, 0.24, 0.92),
        "surface_container_high": hsl_hex(h1, 0.22, 0.88),
        "surface_container_highest": hsl_hex(h1, 0.20, 0.84),
        "on_surface_variant": hsl_hex(h1, 0.18, 0.35),
        "outline_variant": hsl_hex(h1, 0.20, 0.80),
        "hover": hsl_hex(h1, 0.28, 0.89),
        "on_hover": hsl_hex(h1, 0.40, 0.22),
    }
    return dark, light


# Reference hexes from themes/oled-mint/{dark,light}
OLED_MINT_DARK = {
    "#3df5b0": "primary",
    "#002b1c": "on_primary",
    "#124934": "primary_container",
    "#22d3ee": "secondary",
    "#002a31": "on_secondary",
    "#0a3f47": "secondary_container",
    "#a7f3d0": "tertiary",
    "#06281b": "on_tertiary",
    "#32483e": "tertiary_container",
    "#ff6b81": "error",
    "#2d0008": "on_error",
    "#4c2026": "error_container",
    "#000000": "surface",
    "#e6fff5": "on_surface",
    "#070707": "surface_container_low",
    "#0f0f0f": "surface_container",
    "#191919": "surface_container_high",
    "#232323": "surface_container_highest",
    "#9dbdb0": "on_surface_variant",
    "#262626": "outline_variant",
    "#1c1c1c": "hover",
    "#c9ffe9": "on_hover",
}

OLED_MINT_LIGHT = {
    "#007a52": "primary",
    "#ffffff": "on_primary",
    "#aad7c7": "primary_container",
    "#0e7490": "secondary",
    "#afd5da": "secondary_container",
    "#2f6b55": "tertiary",
    "#b8d2c8": "tertiary_container",
    "#be123c": "error",
    "#e3b7c1": "error_container",
    "#f4fffa": "surface",
    "#0e1a15": "on_surface",
    "#ebfaf3": "surface_container_low",
    "#e3f5ec": "surface_container",
    "#d4f0e2": "surface_container_high",
    "#c5ead8": "surface_container_highest",
    "#47635a": "on_surface_variant",
    "#c3ded2": "outline_variant",
    "#d2f0e2": "hover",
    "#00432d": "on_hover",
}


def render_from_template(src_dir: Path, dst_dir: Path, mapping: dict, tokens: dict):
    pattern = re.compile("|".join(re.escape(k) for k in mapping), re.IGNORECASE)

    def repl(match):
        key = mapping[match.group(0).lower()]
        return tokens[key]

    for path in src_dir.rglob("*"):
        if not path.is_file():
            continue
        rel = path.relative_to(src_dir)
        out = dst_dir / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        try:
            text = path.read_text(encoding="utf-8")
            out.write_text(pattern.sub(repl, text), encoding="utf-8")
        except UnicodeDecodeError:
            out.write_bytes(path.read_bytes())


def main():
    if len(sys.argv) < 2 or not sys.argv[1]:
        sys.exit(0)
    wallpaper = os.path.expanduser(sys.argv[1])
    if not os.path.isfile(wallpaper):
        sys.exit(0)

    themes_root = Path.home() / ".config" / "quickshell" / "themes"
    tpl_root = themes_root / "oled-mint"
    if not tpl_root.is_dir():
        tpl_root = Path.home() / "kohaku" / "themes" / "oled-mint"
    if not tpl_root.is_dir():
        sys.exit(1)

    h1, s1, h2, s2 = extract_accents(wallpaper)
    dark, light = build_tokens(h1, s1, h2, s2)

    wall_root = themes_root / "wallpaper"
    render_from_template(tpl_root / "dark", wall_root / "dark", OLED_MINT_DARK, dark)
    render_from_template(tpl_root / "light", wall_root / "light", OLED_MINT_LIGHT, light)

    palette_json = {
        "name": "Wallpaper",
        "bg": dark["surface"],
        "fg": dark["on_surface"],
        "accent": dark["primary"],
        "accent2": dark["secondary"],
        "hover": dark["hover"],
        "light": {
            "name": "Wallpaper",
            "bg": light["surface"],
            "fg": light["on_surface"],
            "accent": light["primary"],
            "accent2": light["secondary"],
            "hover": light["hover"],
        },
    }
    wall_root.mkdir(parents=True, exist_ok=True)
    (wall_root / "palette.json").write_text(json.dumps(palette_json, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
