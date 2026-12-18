#!/usr/bin/env python3
"""Generate themes/palettes/Wallpaper.json from an image (ffmpeg + OKLCH).

Usage: wallpaper-palette.py <image> [--style soft|normal|vivid] [--pick N] [--out FILE]
"""
import argparse, json, math, os, subprocess, sys, tempfile
from pathlib import Path

PALETTES_DIR = Path(__file__).resolve().parent.parent / "themes/palettes"
OUT = PALETTES_DIR / "Wallpaper.json"
STYLES = {"soft": 0.65, "normal": 1.0, "vivid": 1.3}
MATUGEN_ROLES = [
    "primary", "on_primary", "secondary", "on_secondary", "tertiary", "on_tertiary",
    "error", "on_error", "surface", "on_surface", "surface_container",
    "on_surface_variant", "outline_variant",
]


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def gam(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def rgb_to_oklch(r, g, b):
    r, g, b = lin(r / 255), lin(g / 255), lin(b / 255)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(a, bb), math.degrees(math.atan2(bb, a)) % 360


def oklch(L, C, H):
    """OKLCH to hex. Reduces chroma until the colour fits in sRGB."""
    while True:
        a, b = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
        l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
        m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
        s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
        rgb = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
               -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
               -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
        if C <= 0 or all(-0.0005 <= v <= 1.0005 for v in rgb):
            return "#" + "".join(f"{round(gam(min(1, max(0, v))) * 255):02x}" for v in rgb)
        C = max(0, C - 0.004)


def read_pixels(path):
    cmd = ["ffmpeg", "-v", "error", "-i", path, "-frames:v", "1",
           "-vf", "scale=96:96:flags=area", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    raw = subprocess.check_output(cmd, timeout=15)
    return [rgb_to_oklch(*raw[i:i + 3]) for i in range(0, len(raw) - 2, 3)]


def seeds(pixels):
    """Rank hues by area covered and colourfulness. Returns [(hue, chroma)]."""
    bins = [[] for _ in range(36)]
    for L, C, H in pixels:
        if C > 0.04 and 0.2 < L < 0.95:
            bins[int(H // 10) % 36].append((C, H))
    total = len(pixels)
    scored = []
    for i in range(36):
        near = bins[i - 1] + bins[i] + bins[(i + 1) % 36]
        if len(near) < total * 0.01:
            continue
        chroma = sum(c for c, _ in near) / len(near)
        x = sum(c * math.cos(math.radians(h)) for c, h in near)
        y = sum(c * math.sin(math.radians(h)) for c, h in near)
        score = 0.7 * len(near) / total + 1.5 * chroma
        scored.append((score, math.degrees(math.atan2(y, x)) % 360, chroma))
    picked = []
    for _, h, c in sorted(scored, reverse=True):
        if all(abs((h - p + 180) % 360 - 180) >= 40 for p, _ in picked):
            picked.append((h, c))
    return picked or [(255.0, 0.03)]  # grey image: quiet blue


def build(found, pick, style, dark):
    h, c = found[pick % len(found)]
    grey = c <= 0.04
    k = STYLES[style]
    acc = (0.03 if grey else min(0.14, max(0.08, c))) * k
    others = [x for x, _ in found if abs((x - h + 180) % 360 - 180) >= 40]
    h2 = others[0] if others else (h + 60) % 360
    h3 = others[1] if len(others) > 1 else (h - 60) % 360
    tint = 0.004 if grey else 0.018 * k

    n = lambda L, m=1.0: oklch(L, tint * m, h)
    AL = 0.80 if dark else 0.50
    bg = n(0.17 if dark else 0.975, 1 if dark else 0.5)
    fg = n(0.93 if dark else 0.24, 0.6)
    surf = n(0.22 if dark else 0.940)
    hover = n(0.28 if dark else 0.905, 1.5)
    muted = n(0.77 if dark else 0.43)
    outline = n(0.45 if dark else 0.70)
    pri = oklch(AL, acc, h)
    sec = oklch(AL, acc * 0.75, h2)
    ter = oklch(AL, acc * 0.85, h3)
    err = oklch(0.72 if dark else 0.52, 0.17, 25)
    on = bg if dark else "#ffffff"

    def harmonize(base):
        # Nudge a terminal hue at most 12 degrees towards the wallpaper.
        diff = (h - base + 180) % 360 - 180
        return base if grey else (base + max(-12, min(12, diff * 0.3))) % 360

    hues = {"red": 25, "green": 145, "yellow": 90, "blue": 255, "magenta": 330, "cyan": 200}

    def ansi(L, black, white):
        row = {name: oklch(L, 0.12 * k, harmonize(v)) for name, v in hues.items()}
        return {"black": black, **row, "white": white}

    return {
        "primary": pri, "on_primary": on,
        "secondary": sec, "on_secondary": on,
        "tertiary": ter, "on_tertiary": on,
        "error": err, "on_error": on,
        "surface": bg, "on_surface": fg,
        "surface_container": surf, "on_surface_variant": muted,
        "outline_variant": outline,
        "hover": hover, "on_hover": fg,
        "terminal": {
            "normal": ansi(0.74 if dark else 0.50, surf if dark else fg, muted if dark else outline),
            "bright": ansi(0.82 if dark else 0.56, n(0.60) if dark else muted, fg if dark else n(0.55)),
            "foreground": fg, "background": bg,
            "selection_fg": fg, "selection_bg": hover,
            "cursor_text": bg, "cursor": pri,
        },
    }


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=path.parent, suffix=".tmp")
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(data, f, indent=2)
        os.chmod(tmp, 0o644)
        os.replace(tmp, path)
    finally:
        Path(tmp).unlink(missing_ok=True)


def run_matugen(image, scheme, pick, contrast=0.0):
    with tempfile.NamedTemporaryFile("w", suffix=".toml") as cfg:
        cfg.write("[config]\n[templates]\n")
        cfg.flush()
        cmd = ["matugen", "-c", cfg.name, "image", image, "-t", scheme,
               "--contrast", str(contrast), "--json", "hex", "--dry-run", "-q",
               "--source-color-index", str(pick)]
        res = subprocess.run(cmd, capture_output=True, text=True,
                             stdin=subprocess.DEVNULL, timeout=60)
    if res.returncode:
        raise RuntimeError(res.stderr.strip())
    return json.loads(res.stdout)["colors"]


def matugen_get(colors, role, mode):
    bucket = colors.get(mode) if mode in colors else colors.get(role)
    if not isinstance(bucket, dict):
        return "#888888"
    value = bucket.get(role if mode in colors else mode)
    if value is None:
        return "#888888"
    if isinstance(value, dict):
        value = value.get("color") or value.get("hex") or "#888888"
    return "#" + str(value).lstrip("#")


def boost_accent(hex_color, min_chroma, target_lightness=None):
    rgb = bytes.fromhex(hex_color[1:])
    L, C, H = rgb_to_oklch(*rgb)
    return oklch(target_lightness if target_lightness is not None else L, max(C, min_chroma), H)


def build_matugen(colors, mode, oled=False):
    p = {role: matugen_get(colors, role, mode) for role in MATUGEN_ROLES}
    rgb = bytes.fromhex(p["primary"][1:])
    _, chroma, hue = rgb_to_oklch(*rgb)
    term = build([(hue, chroma)], 0, "normal", mode == "dark")["terminal"]
    hover = matugen_get(colors, "surface_container_high", mode)
    if oled:
        min_c = 0.24
        tgt_l = 0.72 if mode == "dark" else 0.48
        for role in ("primary", "secondary", "tertiary"):
            p[role] = boost_accent(p[role], min_c, tgt_l)
        if mode == "dark":
            p["surface"] = "#000000"
            p["surface_container"] = "#111114"
            hover = "#1a1a1f"
            p["on_primary"] = "#000000"
            p["on_secondary"] = "#000000"
            p["on_tertiary"] = "#000000"
        else:
            p["surface"] = "#ffffff"
            p["surface_container"] = "#f2f2f5"
            hover = "#e6e6eb"
            p["on_primary"] = "#ffffff"
            p["on_secondary"] = "#ffffff"
            p["on_tertiary"] = "#ffffff"
    term.update(foreground=p["on_surface"], background=p["surface"], cursor=p["primary"],
                cursor_text=p["surface"], selection_fg=p["on_surface"], selection_bg=hover)
    return {**p, "hover": hover, "on_hover": p["on_surface"], "terminal": term}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image")
    ap.add_argument("--style", choices=STYLES, default="normal")
    ap.add_argument("--pick", type=int, default=0, help="use the Nth best wallpaper colour")
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args()
    if not Path(args.image).is_file():
        sys.exit(f"Not a file: {args.image}")

    found = seeds(read_pixels(args.image))
    data = {"version": 2,
            "dark": build(found, args.pick, args.style, True),
            "light": build(found, args.pick, args.style, False)}
    write_json(args.out or OUT, data)

    if args.out is None:
        try:
            tonal = run_matugen(args.image, "scheme-tonal-spot", args.pick)
            write_json(PALETTES_DIR / "Wallpaper Material You.json", {
                "version": 2,
                "dark": build_matugen(tonal, "dark", False),
                "light": build_matugen(tonal, "light", False),
            })
            vibrant = run_matugen(args.image, "scheme-vibrant", args.pick, contrast=0.5)
            write_json(PALETTES_DIR / "Wallpaper OLED.json", {
                "version": 2,
                "dark": build_matugen(vibrant, "dark", True),
                "light": build_matugen(vibrant, "light", True),
            })
        except (FileNotFoundError, RuntimeError, subprocess.TimeoutExpired, json.JSONDecodeError, KeyError) as exc:
            print(f"matugen skipped: {exc}", file=sys.stderr)


if __name__ == "__main__":
    main()