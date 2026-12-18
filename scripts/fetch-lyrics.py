#!/usr/bin/env python3
"""Fetch and cache synced LRC lyrics from LRCLIB for the active MPRIS track."""

import hashlib
import json
import os
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path


def clean_query(title: str, artist: str):
    t = re.sub(r"\s*-\s*YouTube\s*$", "", title, flags=re.IGNORECASE).strip()
    t = re.sub(
        r"[\(\[][^\)\]]*(?:lyrics?|official|music\s*video|audio|hd|4k|visualizer|mv|bass\s*boosted|slowed|reverb|sped\s*up|nightcore|8d|lofi)[^\)\]]*[\)\]]",
        "",
        t,
        flags=re.IGNORECASE,
    )
    t = re.sub(r"\b(?:bass\s*boosted|slowed\s*\+?\s*reverb|slowed|sped\s*up|nightcore)\b", "", t, flags=re.IGNORECASE)
    t = re.sub(r"\s{2,}", " ", t).strip(" -|")

    a = artist.strip()
    if " - " in t:
        parts = t.split(" - ", 1)
        if not a or a.lower() in parts[0].lower():
            a, t = parts[0].strip(), parts[1].strip()

    t = re.sub(r"\b(?:ft\.?|feat\.?)\s+.*$", "", t, flags=re.IGNORECASE).strip()
    a = re.sub(r"\b(?:ft\.?|feat\.?)\s+.*$", "", a, flags=re.IGNORECASE).strip()
    return t, a


def parse_lrc(lrc_text: str):
    lines = []
    tag_re = re.compile(r"\[(\d+):(\d+(?:\.\d+)?)\]")
    for raw in lrc_text.splitlines():
        matches = tag_re.findall(raw)
        text = tag_re.sub("", raw).strip()
        if not matches or not text:
            continue
        for m, s in matches:
            lines.append({"t": int(m) * 60 + float(s), "text": text})
    lines.sort(key=lambda x: x["t"])
    return lines


def fetch_json(url: str):
    req = urllib.request.Request(url, headers={"User-Agent": "Quickshell-Island/1.0"})
    with urllib.request.urlopen(req, timeout=6) as resp:
        return json.loads(resp.read().decode("utf-8", errors="replace"))


def main():
    if len(sys.argv) < 2 or not sys.argv[1].strip():
        print(json.dumps({"synced": False, "lines": []}))
        return

    raw_title = sys.argv[1]
    raw_artist = sys.argv[2] if len(sys.argv) > 2 else ""
    duration = float(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3] else 0.0

    title, artist = clean_query(raw_title, raw_artist)
    if not title:
        print(json.dumps({"synced": False, "lines": []}))
        return

    cache_dir = Path(os.path.expanduser("~/.cache/quickshell/lyrics"))
    cache_dir.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha1(f"{artist.lower()}|{title.lower()}|{int(round(duration))}".encode("utf-8")).hexdigest()
    cache_file = cache_dir / f"{key}.json"

    if cache_file.exists():
        try:
            cached = cache_file.read_text(encoding="utf-8")
            json.loads(cached)
            print(cached)
            return
        except (OSError, json.JSONDecodeError):
            cache_file.unlink(missing_ok=True)

    data = None
    try:
        params = {"track_name": title}
        if artist:
            params["artist_name"] = artist
        if duration > 0:
            params["duration"] = str(int(round(duration)))
        url = "https://lrclib.net/api/get?" + urllib.parse.urlencode(params)
        data = fetch_json(url)
    except Exception:
        data = None

    if not data or (not data.get("syncedLyrics") and not data.get("plainLyrics")):
        try:
            q = f"{artist} {title}".strip()
            results = fetch_json("https://lrclib.net/api/search?" + urllib.parse.urlencode({"q": q}))
            if isinstance(results, list) and results:
                for item in results:
                    if item.get("syncedLyrics"):
                        data = item
                        break
                if not data:
                    data = results[0]
        except Exception:
            data = None

    out = {"synced": False, "lines": []}
    if data:
        if data.get("syncedLyrics"):
            parsed = parse_lrc(data["syncedLyrics"])
            orig_dur = float(data.get("duration") or 0)
            # Rescale timestamps when playing a slowed or sped-up version whose duration differs
            if parsed and duration > 0 and orig_dur > 0 and abs(duration - orig_dur) / orig_dur > 0.04:
                scale = duration / orig_dur
                parsed = [{"t": round(ln["t"] * scale, 2), "text": ln["text"]} for ln in parsed]
            if parsed:
                out = {"synced": True, "lines": parsed}
        elif data.get("plainLyrics"):
            plain = [{"t": -1, "text": ln.strip()} for ln in data["plainLyrics"].splitlines() if ln.strip()]
            out = {"synced": False, "lines": plain}

    payload = json.dumps(out)
    if out["lines"]:
        tmp = cache_file.with_suffix(".json.tmp")
        tmp.write_text(payload, encoding="utf-8")
        tmp.replace(cache_file)
    print(payload)


if __name__ == "__main__":
    main()
