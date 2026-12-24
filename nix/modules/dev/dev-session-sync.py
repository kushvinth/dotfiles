#!/usr/bin/env python3
"""Project-scoped two-way session sync between the Mac and a `dev` microVM.

Syncs only sessions belonging to the current project (`--src` on Mac <->
`/workspace` in the guest) for Claude Code, OpenCode, and Codex. Credentials,
global config, memory files, and other projects' chats never cross the boundary.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shlex
import shutil
import sqlite3
import subprocess
import sys
import tempfile
from pathlib import Path

GUEST_HOST = "dev@guest"
GUEST_HOME = os.environ.get("DEVVM_GUEST_HOME", "/home/dev")
GUEST_WORKSPACE = os.environ.get("DEVVM_GUEST_WORKSPACE", "/workspace")
GUEST_PATH_PREFIX = "PATH=/run/current-system/sw/bin:$PATH"


def log(msg: str) -> None:
    print(f"dev-session-sync: {msg}", file=sys.stderr)


def run(
    cmd: list[str],
    *,
    cwd: str | None = None,
    input_data: str | None = None,
    timeout: int = 30,
    check: bool = False,
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        cwd=cwd,
        input=input_data,
        text=True,
        capture_output=True,
        timeout=timeout,
        check=check,
    )


def ssh_run(
    ssh_base: list[str],
    remote_cmd: str,
    *,
    input_data: str | None = None,
    timeout: int = 30,
) -> subprocess.CompletedProcess[str]:
    return run([*ssh_base, GUEST_HOST, remote_cmd], input_data=input_data, timeout=timeout)


def load_json(path: Path, default: object) -> object:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return default


def save_json(path: Path, data: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    os.replace(tmp, path)


# ---------------------------------------------------------------------------
# Claude Code
# ---------------------------------------------------------------------------

def sync_claude(ssh_base: list[str], src: str) -> None:
    has_rsync = ssh_run(ssh_base, f"{GUEST_PATH_PREFIX} command -v rsync >/dev/null 2>&1")
    if has_rsync.returncode != 0:
        log("guest lacks rsync; run nh darwin switch and restart the VM to sync Claude sessions")
        return

    encoded = re.sub(r"[^A-Za-z0-9]", "-", src)
    mac_dir = Path.home() / ".claude" / "projects" / encoded
    guest_dir = f"{GUEST_HOME}/.claude/projects/-workspace"
    rsh = shlex.join(ssh_base)

    common_flags = [
        "rsync",
        "-rt",
        "--update",
        "--no-links",
        "-e",
        rsh,
        "--include=/*.jsonl",
        "--include=/*-*-*-*-*/***",
        "--exclude=*",
    ]

    guest_has_dir = ssh_run(ssh_base, f"[ -d {shlex.quote(guest_dir)} ]").returncode == 0
    if guest_has_dir:
        mac_dir.mkdir(parents=True, exist_ok=True)
        res = run([*common_flags, f"{GUEST_HOST}:{guest_dir}/", f"{mac_dir}/"], timeout=60)
        if res.returncode != 0 and res.stderr.strip():
            log(f"claude pull: {res.stderr.strip()}")

    if mac_dir.is_dir() and any(mac_dir.glob("*.jsonl")):
        res = run(
            [
                *common_flags,
                f"--rsync-path=mkdir -p {shlex.quote(guest_dir)} && rsync",
                f"{mac_dir}/",
                f"{GUEST_HOST}:{guest_dir}/",
            ],
            timeout=60,
        )
        if res.returncode != 0 and res.stderr.strip():
            log(f"claude push: {res.stderr.strip()}")


# ---------------------------------------------------------------------------
# OpenCode
# ---------------------------------------------------------------------------

def find_mac_opencode() -> str | None:
    found = shutil.which("opencode")
    if found:
        return found
    fallback = Path.home() / ".opencode" / "bin" / "opencode"
    return str(fallback) if fallback.is_file() and os.access(fallback, os.X_OK) else None


def opencode_list_mac(oc_bin: str, src: str) -> tuple[dict[str, int], bool]:
    """Return ({session_id: updated_ms}, used_standalone)."""
    for standalone in (False, True):
        cmd = [oc_bin]
        if standalone:
            cmd.append("--standalone")
        cmd.extend(["session", "list", "--format", "json", "-n", "500"])
        res = run(cmd, cwd=src, timeout=30)
        if res.returncode == 0 and res.stdout.strip():
            try:
                items = json.loads(res.stdout)
                return ({i["id"]: int(i["updated"]) for i in items if "id" in i and "updated" in i}, standalone)
            except (ValueError, KeyError, TypeError):
                pass
    return ({}, False)


def opencode_list_guest(ssh_base: list[str]) -> tuple[dict[str, int], bool] | tuple[None, bool]:
    for standalone in (False, True):
        flag = "--standalone " if standalone else ""
        res = ssh_run(
            ssh_base,
            f"cd {GUEST_WORKSPACE} && {GUEST_PATH_PREFIX} opencode {flag}session list --format json -n 500 2>/dev/null",
            timeout=30,
        )
        if res.returncode == 0 and res.stdout.strip():
            try:
                items = json.loads(res.stdout)
                return ({i["id"]: int(i["updated"]) for i in items if "id" in i and "updated" in i}, standalone)
            except (ValueError, KeyError, TypeError):
                pass
    return (None, True)


def sync_opencode(ssh_base: list[str], src: str, state_dir: Path) -> None:
    oc_bin = find_mac_opencode()
    if not oc_bin:
        return
    if ssh_run(ssh_base, f"{GUEST_PATH_PREFIX} command -v opencode >/dev/null 2>&1").returncode != 0:
        return

    mac_sessions, mac_standalone = opencode_list_mac(oc_bin, src)
    guest_sessions, guest_standalone = opencode_list_guest(ssh_base)
    if guest_sessions is None:
        return
    guest_flag = "--standalone " if guest_standalone else ""

    wm_path = state_dir / "opencode-sync.json"
    wm: dict[str, dict[str, int]] = load_json(wm_path, {})  # type: ignore[assignment]
    if not isinstance(wm, dict):
        wm = {}

    to_push: list[str] = []
    to_pull: list[str] = []

    for sid in set(mac_sessions) | set(guest_sessions):
        in_mac = sid in mac_sessions
        in_guest = sid in guest_sessions
        entry = wm.get(sid)

        if in_mac and in_guest:
            if entry is not None:
                mac_changed = mac_sessions[sid] != entry.get("mac")
                guest_changed = guest_sessions[sid] != entry.get("guest")
                if not mac_changed and not guest_changed:
                    continue
                if mac_changed and not guest_changed:
                    to_push.append(sid)
                elif guest_changed and not mac_changed:
                    to_pull.append(sid)
                elif mac_sessions[sid] >= guest_sessions[sid]:
                    to_push.append(sid)
                else:
                    to_pull.append(sid)
            else:
                if mac_sessions[sid] >= guest_sessions[sid]:
                    to_push.append(sid)
                else:
                    to_pull.append(sid)
        elif in_mac:
            if entry is not None and mac_sessions[sid] == entry.get("mac"):
                continue  # deleted on guest
            to_push.append(sid)
        else:
            if entry is not None and guest_sessions[sid] == entry.get("guest"):
                continue  # deleted on Mac
            to_pull.append(sid)

    mac_prefix = [oc_bin, "--standalone"] if mac_standalone else [oc_bin]
    pushed_ids: list[str] = []
    pulled_ids: list[str] = []

    for sid in to_push:
        exp = run([*mac_prefix, "session", "export", sid], cwd=src, timeout=30)
        if exp.returncode != 0 or not exp.stdout.strip():
            log(f"opencode export {sid} failed: {exp.stderr.strip()}")
            continue
        delete_step = (
            f"{GUEST_PATH_PREFIX} opencode {guest_flag}session delete {shlex.quote(sid)} >/dev/null 2>&1; "
            if sid in guest_sessions
            else ""
        )
        remote_script = (
            "tmp=$(mktemp /tmp/oc-import.XXXXXX.json) && "
            "trap 'rm -f \"$tmp\"' EXIT && "
            "cat >\"$tmp\" && "
            f"{delete_step}"
            f"{GUEST_PATH_PREFIX} opencode {guest_flag}session import --directory {GUEST_WORKSPACE} \"$tmp\""
        )
        imp = ssh_run(ssh_base, f"sh -c {shlex.quote(remote_script)}", input_data=exp.stdout, timeout=45)
        if imp.returncode == 0:
            pushed_ids.append(sid)
        else:
            log(f"opencode guest import {sid} failed: {imp.stderr.strip() or imp.stdout.strip()}")

    with tempfile.TemporaryDirectory(prefix="devctl-oc-") as tmpd:
        for sid in to_pull:
            exp = ssh_run(
                ssh_base,
                f"cd {GUEST_WORKSPACE} && {GUEST_PATH_PREFIX} opencode {guest_flag}session export {shlex.quote(sid)}",
                timeout=30,
            )
            if exp.returncode != 0 or not exp.stdout.strip():
                log(f"opencode guest export {sid} failed: {exp.stderr.strip()}")
                continue
            tmp_file = Path(tmpd) / f"{sid}.json"
            tmp_file.write_text(exp.stdout, encoding="utf-8")
            if sid in mac_sessions:
                run([*mac_prefix, "session", "delete", sid], cwd=src, timeout=30)
            imp = run([*mac_prefix, "session", "import", "--directory", src, str(tmp_file)], cwd=src, timeout=45)
            if imp.returncode == 0:
                pulled_ids.append(sid)
            else:
                log(f"opencode mac import {sid} failed: {imp.stderr.strip() or imp.stdout.strip()}")

    if pushed_ids or pulled_ids:
        mac_after, _ = opencode_list_mac(oc_bin, src) if pulled_ids else (mac_sessions, mac_standalone)
        guest_after, _ = opencode_list_guest(ssh_base) if pushed_ids else (guest_sessions, guest_standalone)
        if guest_after is None:
            guest_after = guest_sessions
        for sid in pushed_ids + pulled_ids:
            if sid in mac_after and sid in guest_after:
                wm[sid] = {"mac": mac_after[sid], "guest": guest_after[sid]}
        save_json(wm_path, wm)


# ---------------------------------------------------------------------------
# Codex
# ---------------------------------------------------------------------------

def codex_read_mac(codex_home: Path, src: str) -> dict[str, dict]:
    db = codex_home / "state_5.sqlite"
    if not db.is_file():
        return {}
    conn = sqlite3.connect(str(db), timeout=5)
    conn.row_factory = sqlite3.Row
    try:
        rows = conn.execute("SELECT * FROM threads WHERE cwd = ?", (src,)).fetchall()
        out = {}
        for r in rows:
            d = dict(r)
            out[d["id"]] = d
        return out
    except sqlite3.Error:
        return {}
    finally:
        conn.close()


def codex_read_guest(ssh_base: list[str]) -> dict[str, dict]:
    db_path = f"{GUEST_HOME}/.codex/state_5.sqlite"
    py = (
        "import json, os, sqlite3, sys\n"
        "p, ws = sys.argv[1], sys.argv[2]\n"
        "if not os.path.isfile(p): print('{}'); raise SystemExit(0)\n"
        "c = sqlite3.connect(p, timeout=5); c.row_factory = sqlite3.Row\n"
        "try:\n"
        "  rows = [dict(r) for r in c.execute('SELECT * FROM threads WHERE cwd = ?', (ws,))]\n"
        "  print(json.dumps({r['id']: r for r in rows}))\n"
        "except sqlite3.Error:\n"
        "  print('{}')\n"
        "finally:\n"
        "  c.close()\n"
    )
    res = ssh_run(ssh_base, f"{GUEST_PATH_PREFIX} python3 -c {shlex.quote(py)} {shlex.quote(db_path)} {shlex.quote(GUEST_WORKSPACE)}", timeout=20)
    if res.returncode != 0 or not res.stdout.strip():
        return {}
    try:
        data = json.loads(res.stdout)
        return data if isinstance(data, dict) else {}
    except ValueError:
        return {}


def rewrite_codex_rollout(text: str, dst_cwd: str) -> str:
    lines = text.splitlines(keepends=True)
    if not lines:
        return text
    try:
        first = json.loads(lines[0])
    except ValueError:
        return text
    if isinstance(first, dict) and first.get("type") == "session_meta" and isinstance(first.get("payload"), dict):
        first["payload"]["cwd"] = dst_cwd
        ending = "\n" if lines[0].endswith("\n") else ""
        lines[0] = json.dumps(first, separators=(",", ":")) + ending
    return "".join(lines)


def codex_rel_rollout(rollout_path: str, codex_home: Path) -> str | None:
    p = Path(rollout_path)
    for base in (codex_home, codex_home.resolve()):
        try:
            return str(p.relative_to(base))
        except ValueError:
            pass
    parts = p.parts
    if "sessions" in parts:
        idx = parts.index("sessions")
        return str(Path(*parts[idx:]))
    return None


def codex_upsert_local(db_path: Path, row: dict) -> None:
    conn = sqlite3.connect(str(db_path), timeout=5)
    try:
        cols = [r[1] for r in conn.execute("PRAGMA table_info(threads)")]
        usable = [c for c in cols if c in row]
        if not usable:
            return
        placeholders = ", ".join("?" for _ in usable)
        updates = ", ".join(f"{c}=excluded.{c}" for c in usable if c != "id")
        sql = f"INSERT INTO threads ({', '.join(usable)}) VALUES ({placeholders}) ON CONFLICT(id) DO UPDATE SET {updates}"
        conn.execute(sql, [row[c] for c in usable])
        conn.commit()
    finally:
        conn.close()


def codex_upsert_guest(ssh_base: list[str], rows: list[dict]) -> None:
    if not rows:
        return
    db_path = f"{GUEST_HOME}/.codex/state_5.sqlite"
    py = (
        "import json, os, sqlite3, sys\n"
        "p = sys.argv[1]\n"
        "if not os.path.isfile(p): raise SystemExit(0)\n"
        "rows = json.load(sys.stdin)\n"
        "c = sqlite3.connect(p, timeout=5)\n"
        "cols = [r[1] for r in c.execute('PRAGMA table_info(threads)')]\n"
        "for row in rows:\n"
        "  usable = [col for col in cols if col in row]\n"
        "  if not usable: continue\n"
        "  ph = ', '.join('?' for _ in usable)\n"
        "  up = ', '.join(f'{col}=excluded.{col}' for col in usable if col != 'id')\n"
        "  sql = f'INSERT INTO threads ({\", \".join(usable)}) VALUES ({ph}) ON CONFLICT(id) DO UPDATE SET {up}'\n"
        "  c.execute(sql, [row[col] for col in usable])\n"
        "c.commit(); c.close()\n"
    )
    res = ssh_run(
        ssh_base,
        f"{GUEST_PATH_PREFIX} python3 -c {shlex.quote(py)} {shlex.quote(db_path)}",
        input_data=json.dumps(rows),
        timeout=30,
    )
    if res.returncode != 0 and res.stderr.strip():
        log(f"codex guest upsert failed: {res.stderr.strip()}")


def codex_thread_ts(row: dict) -> int:
    ms = row.get("updated_at_ms")
    if ms is not None:
        return int(ms)
    return int(row.get("updated_at", 0)) * 1000


def sync_codex(ssh_base: list[str], src: str) -> None:
    mac_home = Path.home() / ".codex"
    if not mac_home.exists() and ssh_run(ssh_base, "[ -d ~/.codex ]").returncode != 0:
        return

    mac_threads = codex_read_mac(mac_home, src)
    guest_threads = codex_read_guest(ssh_base)

    to_push = [
        row
        for tid, row in mac_threads.items()
        if tid not in guest_threads or codex_thread_ts(row) > codex_thread_ts(guest_threads[tid])
    ]
    to_pull = [
        row
        for tid, row in guest_threads.items()
        if tid not in mac_threads or codex_thread_ts(row) > codex_thread_ts(mac_threads[tid])
    ]

    if to_push:
        pushed_rows: list[dict] = []
        guest_has_db = (
            ssh_run(ssh_base, f"[ -f {shlex.quote(f'{GUEST_HOME}/.codex/state_5.sqlite')} ]").returncode == 0
        )
        for row in to_push:
            rel = codex_rel_rollout(row["rollout_path"], mac_home)
            if not rel:
                continue
            local_file = mac_home / rel
            if not local_file.is_file():
                continue
            rewritten = rewrite_codex_rollout(local_file.read_text(encoding="utf-8", errors="replace"), GUEST_WORKSPACE)
            guest_rollout = f"{GUEST_HOME}/.codex/{rel}"
            write_cmd = f"mkdir -p {shlex.quote(str(Path(guest_rollout).parent))} && cat > {shlex.quote(guest_rollout)}"
            w = ssh_run(ssh_base, write_cmd, input_data=rewritten, timeout=30)
            if w.returncode != 0:
                log(f"codex push {rel} failed: {w.stderr.strip()}")
                continue
            new_row = dict(row)
            new_row["cwd"] = GUEST_WORKSPACE
            new_row["rollout_path"] = guest_rollout
            pushed_rows.append(new_row)

        if pushed_rows:
            if not guest_has_db:
                # Bootstrap state_5.sqlite on first push so codex resume sees threads right away.
                init_payload = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"clientInfo":{"name":"devctl","version":"0.1"}}}\n'
                ssh_run(
                    ssh_base,
                    f"{GUEST_PATH_PREFIX} codex app-server >/dev/null 2>&1 || true",
                    input_data=init_payload,
                    timeout=20,
                )
            codex_upsert_guest(ssh_base, pushed_rows)

    if to_pull:
        mac_db = mac_home / "state_5.sqlite"
        if not mac_db.is_file() and shutil.which("codex"):
            init_payload = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"clientInfo":{"name":"devctl","version":"0.1"}}}\n'
            run(["codex", "app-server"], input_data=init_payload, timeout=20)
        for row in to_pull:
            rel = codex_rel_rollout(row["rollout_path"], Path(f"{GUEST_HOME}/.codex"))
            if not rel:
                continue
            guest_rollout = f"{GUEST_HOME}/.codex/{rel}"
            cat_res = ssh_run(ssh_base, f"cat {shlex.quote(guest_rollout)}", timeout=30)
            if cat_res.returncode != 0:
                continue
            rewritten = rewrite_codex_rollout(cat_res.stdout, src)
            dest = mac_home / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_text(rewritten, encoding="utf-8")
            if mac_db.is_file():
                new_row = dict(row)
                new_row["cwd"] = src
                new_row["rollout_path"] = str(dest.resolve())
                codex_upsert_local(mac_db, new_row)


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync project agent sessions with a dev microVM.")
    parser.add_argument("--src", required=True, help="Canonical project path on the Mac")
    parser.add_argument("--state-dir", required=True, help="VM state directory on the Mac")
    parser.add_argument("ssh_args", nargs=argparse.REMAINDER, help="ssh command and options (before dev@guest)")
    args = parser.parse_args()

    ssh_args = [a for a in args.ssh_args if a != "--"]
    if not ssh_args:
        log("missing ssh arguments")
        return 2

    state_dir = Path(args.state_dir)
    sync_claude(ssh_args, args.src)
    sync_opencode(ssh_args, args.src, state_dir)
    sync_codex(ssh_args, args.src)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
