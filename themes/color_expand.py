"""
Faithful Python port of Noctalia's expandFixedPaletteMode (src/theme/fixed_palette.cpp)
and its OKLCH-based ensureContrast (src/theme/contrast.cpp), from commit eb5fdb2
(2026-12-16), which includes PR #5757 "make the shadow role black in all modes".

Given the ~15 base fields every theme author writes, this derives the full set
of Material 3 roles a real Noctalia build would generate, using the same math:
- containers: linear RGB interpolation toward surface (30% for containers,
  20%/50% for the surface_container_low/lowest ramp)
- on_*_container text colors: OKLCH binary search for >=4.5:1 WCAG contrast
- shadow/scrim: flat black in every mode (the #5757 fix)
"""
import math
import colorsys

def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def rgb_to_hex(rgb):
    r, g, b = (max(0, min(255, round(c))) for c in rgb)
    return "#{:02x}{:02x}{:02x}".format(r, g, b)

def interpolate_color(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def _linearize(c):
    n = c / 255.0
    return n / 12.92 if n <= 0.04045 else ((n + 0.055) / 1.055) ** 2.4

def _delinearize(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055

def relative_luminance(rgb):
    r, g, b = rgb
    return 0.2126 * _linearize(r) + 0.7152 * _linearize(g) + 0.0722 * _linearize(b)

def contrast_ratio(a, b):
    l1, l2 = relative_luminance(a), relative_luminance(b)
    lighter, darker = max(l1, l2), min(l1, l2)
    return (lighter + 0.05) / (darker + 0.05)

def is_dark(rgb):
    return relative_luminance(rgb) < 0.179

def _cbrt_signed(x):
    return math.copysign(abs(x) ** (1 / 3), x) if x != 0 else 0.0

def _to_oklch(rgb):
    r, g, b = (_linearize(c) for c in rgb)
    l_ = _cbrt_signed(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    m_ = _cbrt_signed(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    s_ = _cbrt_signed(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
    a = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
    b2 = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    return L, math.hypot(a, b2), math.atan2(b2, a)

def _from_oklch(L, C, h):
    a = C * math.cos(h)
    b = C * math.sin(h)
    l_ = L + 0.3963377774 * a + 0.2158037573 * b
    m_ = L - 0.1055613458 * a - 0.0638541728 * b
    s_ = L - 0.0894841775 * a - 1.2914855480 * b
    l3, m3, s3 = l_ ** 3, m_ ** 3, s_ ** 3
    r = 4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3
    g = -1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3
    b_ = -0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3
    return r, g, b_

def _in_gamut(rgb_lin, tol=1e-7):
    return all(-tol <= c <= 1.0 + tol for c in rgb_lin)

def _to_srgb_bytes(rgb_lin):
    return tuple(round(max(0.0, min(1.0, _delinearize(c))) * 255.0) for c in rgb_lin)

def _gamut_map(L, C, h):
    lin = _from_oklch(L, C, h)
    if _in_gamut(lin):
        return _to_srgb_bytes(lin)
    low, high = 0.0, C
    best = _to_srgb_bytes(_from_oklch(L, 0.0, h))
    for _ in range(20):
        mid = (low + high) / 2.0
        cand = _from_oklch(L, mid, h)
        if _in_gamut(cand):
            low = mid
            best = _to_srgb_bytes(cand)
        else:
            high = mid
    return best

def ensure_contrast(foreground, background, min_ratio=4.5, prefer_light=0):
    if contrast_ratio(foreground, background) >= min_ratio:
        return foreground
    L, C, h = _to_oklch(foreground)
    if prefer_light > 0:
        lighten = True
    elif prefer_light < 0:
        lighten = False
    else:
        lighten = is_dark(background)

    def endpoint_at(lightness):
        return _gamut_map(lightness, C, h)

    preferred = endpoint_at(1.0 if lighten else 0.0)
    preferred_ratio = contrast_ratio(preferred, background)
    if preferred_ratio < min_ratio:
        opposite = endpoint_at(0.0 if lighten else 1.0)
        return opposite if contrast_ratio(opposite, background) > preferred_ratio else preferred

    low = L if lighten else 0.0
    high = 1.0 if lighten else L
    best = preferred
    for _ in range(20):
        mid = (low + high) / 2.0
        test = _gamut_map(mid, C, h)
        if contrast_ratio(test, background) >= min_ratio:
            best = test
            if lighten:
                high = mid
            else:
                low = mid
        else:
            if lighten:
                low = mid
            else:
                high = mid
    return best

def expand_palette(p, is_dark_mode):
    """p: dict with the ~15 base hex fields (plus optionally a nested 'terminal'
    block, which is passed through unchanged). Returns a dict with every
    Material 3 role our templates might ask for, computed the same way
    Noctalia's own expandFixedPaletteMode does."""
    primary = hex_to_rgb(p["primary"])
    secondary = hex_to_rgb(p["secondary"])
    tertiary = hex_to_rgb(p["tertiary"])
    error = hex_to_rgb(p["error"])
    surface = hex_to_rgb(p["surface"])
    surface_container = hex_to_rgb(p["surface_container"])
    outline_variant = hex_to_rgb(p.get("outline_variant", p["surface_container"]))

    def make_container(accent):
        return interpolate_color(surface, accent, 0.30)

    primary_container = make_container(primary)
    secondary_container = make_container(secondary)
    tertiary_container = make_container(tertiary)
    error_container = make_container(error)

    on_primary_container = ensure_contrast(primary, primary_container, 4.5)
    on_secondary_container = ensure_contrast(secondary, secondary_container, 4.5)
    on_tertiary_container = ensure_contrast(tertiary, tertiary_container, 4.5)
    on_error_container = ensure_contrast(error, error_container, 4.5)

    surface_container_lowest = interpolate_color(surface, surface_container, 0.2)
    surface_container_low = interpolate_color(surface, surface_container, 0.5)

    r, g, b = (c / 255.0 for c in surface_container)
    hh, ll, ss = colorsys.rgb_to_hls(r, g, b)
    if is_dark_mode:
        high_l = min(ll + 0.04, 0.40)
        highest_l = min(ll + 0.08, 0.45)
    else:
        high_l = max(ll - 0.04, 0.60)
        highest_l = max(ll - 0.08, 0.55)
    surface_container_high = tuple(round(c * 255) for c in colorsys.hls_to_rgb(hh, high_l, ss))
    surface_container_highest = tuple(round(c * 255) for c in colorsys.hls_to_rgb(hh, highest_l, ss))

    outline = ensure_contrast(outline_variant, surface, 3.0)
    shadow = (0, 0, 0)
    scrim = (0, 0, 0)

    out = dict(p)
    out.update({
        "surface_variant": rgb_to_hex(surface_container),
        "primary_container": rgb_to_hex(primary_container),
        "on_primary_container": rgb_to_hex(on_primary_container),
        "secondary_container": rgb_to_hex(secondary_container),
        "on_secondary_container": rgb_to_hex(on_secondary_container),
        "tertiary_container": rgb_to_hex(tertiary_container),
        "on_tertiary_container": rgb_to_hex(on_tertiary_container),
        "error_container": rgb_to_hex(error_container),
        "on_error_container": rgb_to_hex(on_error_container),
        "surface_container_lowest": rgb_to_hex(surface_container_lowest),
        "surface_container_low": rgb_to_hex(surface_container_low),
        "surface_container_high": rgb_to_hex(surface_container_high),
        "surface_container_highest": rgb_to_hex(surface_container_highest),
        "outline": rgb_to_hex(outline),
        "shadow": rgb_to_hex(shadow),
        "scrim": rgb_to_hex(scrim),
    })
    return out
