#!/usr/bin/env python3
"""Stream normalized workspace state as JSON lines across Wayland compositors.

Supports: Umbriel, Hyprland, Niri, Sway, MangoWC.
Output per event:
  {"workspaces": [{"index": 1, "name": "1", "active": true, "occupied": true, "output": "eDP-1"}, ...]}
"""

import json
import os
import shutil
import signal
import socket
import subprocess
import sys


def emit(workspaces):
    try:
        sys.stdout.write(json.dumps({"workspaces": workspaces}, separators=(",", ":")) + "\n")
        sys.stdout.flush()
    except BrokenPipeError:
        sys.exit(0)


def run_umbriel():
    cmd = ["umbriel", "subscribe", "workspaces"]
    if shutil.which("stdbuf"):
        cmd = ["stdbuf", "-oL"] + cmd
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
    try:
        for line in proc.stdout:
            line = line.strip()
            if not line:
                continue
            try:
                data = json.loads(line)
            except json.JSONDecodeError:
                continue
            out = []
            for w in data.get("data") or data.get("workspaces") or []:
                out.append({
                    "index": int(w.get("index", 0)),
                    "name": str(w.get("name", w.get("index", ""))),
                    "active": bool(w.get("focused") or w.get("active")),
                    "occupied": bool(w.get("occupied") or w.get("window_count", 0) > 0),
                    "output": str(w.get("output", "")),
                })
            emit(out)
    finally:
        proc.terminate()
        proc.wait()


def hypr_fetch():
    try:
        ws_raw = subprocess.check_output(["hyprctl", "workspaces", "-j"], text=True, stderr=subprocess.DEVNULL)
        act_raw = subprocess.check_output(["hyprctl", "activeworkspace", "-j"], text=True, stderr=subprocess.DEVNULL)
        ws_list = json.loads(ws_raw)
        act = json.loads(act_raw)
        act_id = act.get("id")
        out = []
        for w in ws_list:
            wid = int(w.get("id", 0))
            if wid < 0:
                continue  # skip special workspaces
            out.append({
                "index": wid,
                "name": str(w.get("name", wid)),
                "active": wid == act_id,
                "occupied": int(w.get("windows", 0)) > 0,
                "output": str(w.get("monitor", "")),
            })
        out.sort(key=lambda x: x["index"])
        emit(out)
    except Exception:
        pass


def run_hyprland():
    hypr_fetch()
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    runtime = os.environ.get("XDG_RUNTIME_DIR", "")
    sock_path = os.path.join(runtime, "hypr", sig, ".socket2.sock")
    if not os.path.exists(sock_path):
        sock_path = os.path.join("/tmp/hypr", sig, ".socket2.sock")
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect(sock_path)
        buf = ""
        triggers = ("workspace", "focusedmon", "createworkspace", "destroyworkspace", "movewindow", "openwindow", "closewindow")
        while True:
            chunk = sock.recv(4096)
            if not chunk:
                break
            buf += chunk.decode("utf-8", errors="ignore")
            while "\n" in buf:
                line, buf = buf.split("\n", 1)
                if line.startswith(triggers):
                    hypr_fetch()


def run_niri():
    sock_path = os.environ["NIRI_SOCKET"]
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect(sock_path)
        sock.sendall(b'"EventStream"\n')
        with sock.makefile("r", encoding="utf-8", errors="ignore") as stream:
            workspaces = {}
            for line in stream:
                line = line.strip()
                if not line:
                    continue
                try:
                    ev = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if "WorkspacesChanged" in ev:
                    workspaces = {w["id"]: w for w in ev["WorkspacesChanged"].get("workspaces", [])}
                elif "WorkspaceActivated" in ev:
                    act_id = ev["WorkspaceActivated"].get("id")
                    focused = ev["WorkspaceActivated"].get("focused", True)
                    act_out = workspaces.get(act_id, {}).get("output")
                    for wid, w in workspaces.items():
                        if w.get("output") == act_out:
                            w["is_active"] = (wid == act_id)
                        if focused:
                            w["is_focused"] = (wid == act_id)
                else:
                    continue
                out = []
                for w in sorted(workspaces.values(), key=lambda x: (x.get("output", ""), x.get("idx", 0))):
                    out.append({
                        "index": int(w.get("idx", 0)),
                        "name": str(w.get("name") or w.get("idx", "")),
                        "active": bool(w.get("is_focused") or w.get("is_active")),
                        "occupied": bool(w.get("active_window_id") is not None),
                        "output": str(w.get("output", "")),
                    })
                emit(out)


def sway_fetch():
    try:
        raw = subprocess.check_output(["swaymsg", "-t", "get_workspaces"], text=True, stderr=subprocess.DEVNULL)
        out = []
        for w in json.loads(raw):
            out.append({
                "index": int(w.get("num", 0)),
                "name": str(w.get("name", "")),
                "active": bool(w.get("focused") or w.get("visible")),
                "occupied": True,
                "output": str(w.get("output", "")),
            })
        out.sort(key=lambda x: x["index"])
        emit(out)
    except Exception:
        pass


def run_sway():
    sway_fetch()
    proc = subprocess.Popen(
        ["swaymsg", "-t", "subscribe", "-m", '["workspace"]'],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1,
    )
    try:
        for _ in proc.stdout:
            sway_fetch()
    finally:
        proc.terminate()
        proc.wait()


def _parse_mango_line(line, state):
    line = line.strip()
    if not line:
        return False
    if line.startswith("{"):
        try:
            data = json.loads(line)
        except json.JSONDecodeError:
            return False
        raw = data.get("tags") or data.get("data") or []
        if not raw and "index" in data:
            raw = [data]
        if not raw:
            return False
        for t in raw:
            out = str(t.get("monitor") or t.get("output") or "")
            idx = int(t.get("index", 0))
            state.setdefault(out, {})[idx] = {
                "index": idx,
                "name": str(t.get("name", idx)),
                "active": bool(t.get("selected") or t.get("visible") or t.get("active")),
                "occupied": int(t.get("client_count", 0)) > 0 or bool(t.get("occupied")),
                "output": out,
            }
        return True

    parts = line.split()
    if len(parts) >= 5 and parts[1] == "tag":
        out = parts[0]
        try:
            idx = int(parts[2])
            tag_state = int(parts[3])
            clients = int(parts[4])
        except ValueError:
            return False
        state.setdefault(out, {})[idx] = {
            "index": idx,
            "name": str(idx),
            "active": tag_state == 1,
            "occupied": clients > 0,
            "output": out,
        }
        return True

    if len(parts) >= 4 and parts[1] == "tags":
        out = parts[0]
        try:
            occ_mask = int(parts[2], 0)
            act_mask = int(parts[3], 0)
        except ValueError:
            return False
        tags = state.setdefault(out, {})
        for idx in range(1, 10):
            bit = 1 << (idx - 1)
            tags[idx] = {
                "index": idx,
                "name": str(idx),
                "active": bool(act_mask & bit),
                "occupied": bool(occ_mask & bit),
                "output": out,
            }
        return True

    return False


def _emit_mango(state):
    out = []
    for monitor in sorted(state.keys()):
        for idx in sorted(state[monitor].keys()):
            out.append(state[monitor][idx])
    if out:
        emit(out)


def run_mango():
    state = {}
    try:
        init_raw = subprocess.check_output(["mmsg", "-g", "-t"], text=True, stderr=subprocess.DEVNULL)
        changed = False
        for line in init_raw.splitlines():
            if _parse_mango_line(line, state):
                changed = True
        if changed:
            _emit_mango(state)
    except Exception:
        pass

    for args in (["mmsg", "-w", "-t"], ["mmsg", "-w"]):
        cmd = (["stdbuf", "-oL"] + args) if shutil.which("stdbuf") else args
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
        had_output = False
        try:
            for line in proc.stdout:
                if _parse_mango_line(line, state):
                    had_output = True
                    _emit_mango(state)
            proc.wait()
        finally:
            if proc.poll() is None:
                proc.terminate()
                proc.wait()
        if had_output or proc.returncode == 0:
            break


def main():
    # Convert SIGTERM into SystemExit so `finally:` blocks terminate child subscribers cleanly
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    desktop = os.environ.get("XDG_CURRENT_DESKTOP", "").lower()
    if desktop == "umbriel" or os.environ.get("UMBRIEL_SOCKET"):
        run_umbriel()
    elif os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        run_hyprland()
    elif os.environ.get("NIRI_SOCKET"):
        run_niri()
    elif os.environ.get("SWAYSOCK"):
        run_sway()
    elif desktop in ("mango", "mangowc", "mangowm") or os.environ.get("MANGO_INSTANCE_SIGNATURE"):
        run_mango()
    elif shutil.which("umbriel"):
        run_umbriel()
    elif shutil.which("mmsg"):
        run_mango()


if __name__ == "__main__":
    main()
