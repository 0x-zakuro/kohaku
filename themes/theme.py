#!/usr/bin/env python3
"""
theme.py set <palette-name> <dark|light>   render all enabled apps
theme.py toggle <app> <on|off>              enable/disable one app
"""
import json, os, re, subprocess, sys, tomllib
from pathlib import Path
from color_expand import expand_palette

HOME = Path.home()
ROOT = Path(__file__).resolve().parent
TEMPLATES = ROOT / "templates"
APPS_FILE = ROOT / "apps.txt"
COLOR = re.compile(r"\{\{\s*colors\.([a-z_0-9]+)\.default\.(hex|hex_stripped)\s*\}\}")

def _render_color(palette, match):
    """Fills a {{colors.NAME.default.FORMAT}} placeholder.
    'hex' keeps the '#'; 'hex_stripped' is used when the template
    already writes its own '#' outside the braces (seen in Umbriel's config)."""
    name, fmt = match.group(1), match.group(2)
    value = palette[name]
    return value.lstrip("#") if fmt == "hex_stripped" else value

def flatten_terminal(mode_data):
    """Accepts a real Noctalia-style palette and flattens its nested
    terminal.normal/bright block into the flat terminal_* keys our
    templates expect. Leaves an already-flat palette unchanged."""
    flat = dict(mode_data)
    term = flat.pop("terminal", None)
    if isinstance(term, dict):
        for key in ("foreground", "background", "cursor", "cursor_text", "selection_fg", "selection_bg"):
            if key in term:
                flat[f"terminal_{key}"] = term[key]
        for group in ("normal", "bright"):
            for name, value in term.get(group, {}).items():
                flat[f"terminal_{group}_{name}"] = value
    return flat

def output_path(raw):
    xdg_cfg = os.environ.get("XDG_CONFIG_HOME") or str(HOME / ".config")
    xdg_data = os.environ.get("XDG_DATA_HOME") or str(HOME / ".local/share")
    xdg_cache = os.environ.get("XDG_CACHE_HOME") or str(HOME / ".cache")
    p = (raw
         .replace("$XDG_CONFIG_HOME", xdg_cfg)
         .replace("$XDG_DATA_HOME", xdg_data)
         .replace("$XDG_CACHE_HOME", xdg_cache))
    p = p.replace("Noctalia", "Kohaku").replace("noctalia", "kohaku")
    return Path(os.path.expanduser(p))

def resolve_outputs(entry, src):
    if "output_path" in entry:
        raw = entry["output_path"]
        paths = raw if isinstance(raw, list) else [raw]
        return [output_path(p) for p in paths if p]
    if "output_path_dynamic" in entry:
        cmd = entry["output_path_dynamic"].replace("{{ config_dir }}", str(src.parent))
        res = subprocess.run(["sh", "-c", cmd], capture_output=True, text=True, timeout=5)
        if res.returncode != 0:
            return []
        return [output_path(l.strip()) for l in res.stdout.splitlines() if l.strip()]
    return []

def run_hook(entry, key, mode):
    cmd = entry.get(key)
    if not cmd:
        return
    cmd = (cmd
           .replace("{{ mode }}", mode)
           .replace("{{mode}}", mode)
           .replace("{{ config_dir }}", str(TEMPLATES)))
    try:
        res = subprocess.run(["sh", "-c", cmd], capture_output=True, text=True, timeout=10)
        if res.returncode != 0:
            err = (res.stderr or res.stdout or "").strip()
            print(f"warn {key} failed ({res.returncode}): {err}", file=sys.stderr)
    except Exception as e:
        print(f"warn {key} error: {e}", file=sys.stderr)

def cmd_toggle(app, state):
    APPS_FILE.touch(exist_ok=True)
    apps = [l for l in APPS_FILE.read_text().splitlines() if l.strip() and l.strip() != app]
    if state == "on":
        apps.append(app)
    APPS_FILE.write_text("\n".join(apps) + ("\n" if apps else ""))
    print(f"{app}: {state}")

    catalog = tomllib.loads((TEMPLATES / "builtin.toml").read_text()).get("templates", {})
    entry = catalog.get(app)
    if not entry:
        return

    cur_file = ROOT / "current.json"
    cur = json.loads(cur_file.read_text()) if cur_file.exists() else {}
    mode = cur.get("mode", "dark")
    palette_name = cur.get("palette")

    if state == "on":
        if palette_name and "gtk_extension" not in entry:
            pal_file = ROOT / "palettes" / f"{palette_name}.json"
            if pal_file.is_file():
                data = json.loads(pal_file.read_text())
                palette = expand_palette(flatten_terminal(data[mode]), is_dark_mode=(mode == "dark"))
                rel_in = entry.get("input_path_modes", {}).get(mode) or entry.get("input_path")
                if rel_in:
                    src = (TEMPLATES / rel_in).resolve()
                    if src.is_file():
                        outputs = resolve_outputs(entry, src)
                        raw_text = src.read_text()
                        missing = {k for k, _fmt in COLOR.findall(raw_text) if k not in palette}
                        if missing:
                            print(f"skip {app}: palette[{mode}] lacks {sorted(missing)}", file=sys.stderr)
                            return
                        rendered = COLOR.sub(lambda m: _render_color(palette, m), raw_text)
                        for out in outputs:
                            out.parent.mkdir(parents=True, exist_ok=True)
                            try:
                                tmp = out.with_name(out.name + ".tmp")
                                tmp.write_text(rendered)
                                tmp.replace(out)
                            except PermissionError:
                                out.write_text(rendered)
                            print(f"wrote {out}")
        run_hook(entry, "post_hook", mode)
    else:
        run_hook(entry, "undo_hook", mode)

def cmd_set(name, mode):
    if mode not in ("dark", "light"):
        sys.exit("mode must be dark or light")

    data = json.loads((ROOT / "palettes" / f"{name}.json").read_text())
    palette = expand_palette(flatten_terminal(data[mode]), is_dark_mode=(mode == "dark"))
    catalog = tomllib.loads((TEMPLATES / "builtin.toml").read_text()).get("templates", {})
    apps = [l.strip() for l in APPS_FILE.read_text().splitlines()
            if l.strip() and not l.strip().startswith("#")] if APPS_FILE.exists() else []
    ok = True

    # Pre-render any enabled gtk_extension snippets (e.g. thunar -> gtk3)
    gtk_exts = {}
    for app in apps:
        entry = catalog.get(app)
        if not entry or "gtk_extension" not in entry or "input_path" not in entry:
            continue
        ext_src = (TEMPLATES / entry["input_path"]).resolve()
        if not ext_src.is_file():
            continue
        ext_txt = ext_src.read_text()
        missing = {k for k, _fmt in COLOR.findall(ext_txt) if k not in palette}
        if missing:
            print(f"skip {app}: palette[{mode}] lacks {sorted(missing)}", file=sys.stderr)
            ok = False
            continue
        target = entry["gtk_extension"]
        gtk_exts.setdefault(target, []).append(COLOR.sub(lambda m: _render_color(palette, m), ext_txt))

    for app in apps:
        entry = catalog.get(app)
        if not entry:
            print(f"skip {app}: no usable entry in builtin.toml", file=sys.stderr)
            ok = False
            continue
        if "gtk_extension" in entry:
            continue
        rel_in = entry.get("input_path_modes", {}).get(mode) or entry.get("input_path")
        if not rel_in:
            print(f"skip {app}: no input_path for mode {mode}", file=sys.stderr)
            ok = False
            continue
        src = (TEMPLATES / rel_in).resolve()
        if not src.is_file():
            print(f"skip {app}: missing template {src}", file=sys.stderr)
            ok = False
            continue
        outputs = resolve_outputs(entry, src)
        if not outputs:
            print(f"skip {app}: no output_path resolved", file=sys.stderr)
            ok = False
            continue
        text = src.read_text()
        missing = {name for name, _fmt in COLOR.findall(text) if name not in palette}
        if missing:
            print(f"skip {app}: palette[{mode}] lacks {sorted(missing)}", file=sys.stderr)
            ok = False
            continue

        rendered = COLOR.sub(lambda m: _render_color(palette, m), text)
        if app in gtk_exts:
            rendered = rendered.rstrip() + "\n\n" + "\n\n".join(gtk_exts[app]) + "\n"
        for out in outputs:
            out.parent.mkdir(parents=True, exist_ok=True)
            try:
                tmp = out.with_name(out.name + ".tmp")
                tmp.write_text(rendered)
                tmp.replace(out)                    # atomic: apps never see half a file
            except PermissionError:
                # Some targets (e.g. /etc/chromium/policies/managed/*.json) own the file, not the parent dir
                out.write_text(rendered)
            print(f"wrote {out}")
        run_hook(entry, "post_hook", mode)

    (ROOT / "current.json").write_text(json.dumps({"palette": name, "mode": mode}) + "\n")
    sys.exit(0 if ok else 1)

def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    action = sys.argv[1]
    if action == "set" and len(sys.argv) == 4:
        cmd_set(sys.argv[2], sys.argv[3])
    elif action == "toggle" and len(sys.argv) == 4 and sys.argv[3] in ("on", "off"):
        cmd_toggle(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)

if __name__ == "__main__":
    main()
