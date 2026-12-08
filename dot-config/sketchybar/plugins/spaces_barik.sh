#!/bin/bash
# Barik-style workspace pills for Sketchybar
# High-performance in-memory diffing and batched command dispatch

command -v sketchybar >/dev/null 2>&1 || exit 0
if ! command -v rift-cli >/dev/null 2>&1 && ! command -v yabai >/dev/null 2>&1; then exit 0; fi
command -v python3 >/dev/null 2>&1 || exit 0

export SENDER="${SENDER:-}"
export CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
export PLUGIN_DIR="${PLUGIN_DIR:-$CONFIG_DIR/plugins}"
[ -z "${WHITE:-}" ] && source "$CONFIG_DIR/colors.sh" 2>/dev/null || true
export FONT="${FONT:-SF Pro}"

# Barik dark-mode palette
export BARIK_FG="${SPACES_TEXT_COLOR:-0xE6FFFFFF}"
export BARIK_ACTIVE_BG="${SPACES_ACTIVE_COLOR:-0x66FFFFFF}"
export BARIK_INACTIVE_BG="${SPACES_INACTIVE_COLOR:-0x1AFFFFFF}"
export BARIK_SHADOW="${SPACES_SHADOW_COLOR:-0x80000000}"

export SPACES_SHOW_KEY="${SPACES_SHOW_KEY:-true}"
export SPACES_SHOW_WINDOW_TITLE="${SPACES_SHOW_WINDOW_TITLE:-true}"
export SPACES_SHOW_EMPTY="false"
export SPACES_TITLE_MAX_LENGTH="${SPACES_TITLE_MAX_LENGTH:-50}"
export SPACES_ITEM_PREFIX="${SPACES_ITEM_PREFIX:-barik.ws}"
export SPACES_MAX_APPS="${SPACES_MAX_APPS:-12}"
export SPACES_MAX_SPACES="${SPACES_MAX_SPACES:-9}"
export SPACES_FOCUS_ICON_SCALE="${SPACES_FOCUS_ICON_SCALE:-1.06}"

export CACHE_FILE="${SPACES_CACHE_FILE:-${TMPDIR:-/tmp}/sketchybar-barik-spaces}"
export STATE_FILE="${SPACES_STATE_FILE:-${CACHE_FILE}.state}"
LOCK_FILE="${SPACES_LOCK_FILE:-${TMPDIR:-/tmp}/sketchybar-barik.lock}"
POOL_READY="${SPACES_POOL_READY:-${CACHE_FILE}.pool}"
PENDING_FILE="${LOCK_FILE}.pending"

# Animation timing (sinusoidal easing for buttery smooth transitions)
export ANIM_SPACE="${SPACES_ANIM_SPACE:-4}"
export ANIM_APP="${SPACES_ANIM_APP:-4}"
export ANIM_CURVE="${SPACES_ANIM_CURVE:-sin}"

name_key()   { echo "${SPACES_ITEM_PREFIX}.$1.key"; }
name_app()   { echo "${SPACES_ITEM_PREFIX}.$1.app.$2"; }
name_title() { echo "${SPACES_ITEM_PREFIX}.$1.title"; }
name_brk()   { echo "${SPACES_ITEM_PREFIX}.$1.bracket"; }

item_exists() {
  sketchybar --query "$1" &>/dev/null
}

create_space_items() {
  local sid=$1 safe=$2
  local key app title brk
  key=$(name_key "$safe")
  title=$(name_title "$safe")
  brk=$(name_brk "$safe")

  if item_exists "$brk"; then
    return
  fi

  local -a members=()

  sketchybar --add item "$key" left \
    --set "$key" \
      icon.drawing=off \
      label.drawing=on \
      label.font="$FONT:Semibold:13.0" \
      label.color="$BARIK_FG" \
      padding_left=10 \
      padding_right=5 \
      background.drawing=off \
      click_script="$PLUGIN_DIR/space_click.sh $sid"

  members+=("$key")

  local j
  for j in $(seq 1 "$SPACES_MAX_APPS"); do
    app=$(name_app "$safe" "$j")
    sketchybar --add item "$app" left \
      --set "$app" \
        drawing=off \
        label.drawing=off \
        background.drawing=off \
        icon.drawing=on \
        icon.padding_left=0 \
        icon.padding_right=0 \
        icon.background.height=21 \
        icon.background.corner_radius=0 \
        icon.background.border_width=0 \
        icon.background.drawing=off \
        icon.background.image.scale=1.0 \
        padding_left=2 \
        padding_right=2 \
        click_script="$PLUGIN_DIR/space_click.sh $sid"
    members+=("$app")
  done

  sketchybar --add item "$title" left \
    --set "$title" \
      icon.drawing=off \
      label.drawing=off \
      label.font="$FONT:Semibold:13.0" \
      label.color="$BARIK_FG" \
      padding_left=5 \
      padding_right=10 \
      background.drawing=off \
      click_script="$PLUGIN_DIR/space_click.sh $sid"

  members+=("$title")

  sketchybar --add bracket "$brk" "${members[@]}" \
    --set "$brk" \
      background.height=30 \
      background.corner_radius=8 \
      background.drawing=on \
      background.shadow.drawing=off \
      padding_left=0 \
      padding_right=8 \
      click_script="$PLUGIN_DIR/space_click.sh $sid"
}

ensure_space_pool() {
  if [ -f "$POOL_READY" ] && item_exists "$(name_brk 1)"; then
    return
  fi
  local sid
  for sid in $(seq 1 "$SPACES_MAX_SPACES"); do
    create_space_items "$sid" "$sid"
  done
  touch "$POOL_READY"
}

acquire_lock() {
  local lockdir="${LOCK_FILE}.d" i=0
  while ! mkdir "$lockdir" 2>/dev/null; do
    i=$((i + 1))
    [ "$i" -gt 30 ] && return 1
    sleep 0.001
  done
  return 0
}

release_lock() {
  rmdir "${LOCK_FILE}.d" 2>/dev/null || true
}

mark_pending_update() {
  : >"$PENDING_FILE"
}

run_python_updater() {
  python3 - << 'PY'
import json, os, subprocess, sys

state_file = os.environ.get("STATE_FILE", "/tmp/sketchybar-barik-spaces.state")
show_empty = os.environ.get("SPACES_SHOW_EMPTY", "false").lower() == "true"
show_key = os.environ.get("SPACES_SHOW_KEY", "true").lower() == "true"
show_title = os.environ.get("SPACES_SHOW_WINDOW_TITLE", "true").lower() == "true"
max_len = int(os.environ.get("SPACES_TITLE_MAX_LENGTH", "50"))
max_apps = int(os.environ.get("SPACES_MAX_APPS", "12"))
max_spaces = int(os.environ.get("SPACES_MAX_SPACES", "9"))
prefix = os.environ.get("SPACES_ITEM_PREFIX", "barik.ws")
barik_fg = os.environ.get("BARIK_FG", "0xE6FFFFFF")
active_bg = os.environ.get("BARIK_ACTIVE_BG", "0x66FFFFFF")
inactive_bg = os.environ.get("BARIK_INACTIVE_BG", "0x1AFFFFFF")
focus_icon_scale = os.environ.get("SPACES_FOCUS_ICON_SCALE", "1.06")
anim_space = int(os.environ.get("ANIM_SPACE", "6"))
anim_app = int(os.environ.get("ANIM_APP", "6"))
anim_curve = os.environ.get("ANIM_CURVE", "sin")
sender = os.environ.get("SENDER", "")
always_display = [x.strip() for x in os.environ.get("SPACES_ALWAYS_SHOW_APP_FOR", "").split(",") if x.strip()]

do_anim = sender not in ("forced", "", "windows_on_spaces", "rift_windows_changed", "system_woke")

# Try rift-cli first, fallback to yabai
using_rift = False
space_map = {}

def try_rift():
    global using_rift, space_map
    try:
        ws_out = subprocess.check_output(["rift-cli", "query", "workspaces"], stderr=subprocess.DEVNULL).decode()
        ws_data = json.loads(ws_out)
        using_rift = True

        ws_list = ws_data if isinstance(ws_data, list) else ws_data.get("workspaces", [])
        for w in ws_list:
            idx = w.get("index", 0)
            if isinstance(idx, int):
                sid = str(idx + 1 if idx < max_spaces else idx)
            else:
                sid = str(idx)

            is_focused = bool(w.get("is_active", False) or w.get("is_focused", False) or w.get("focused", False))
            layout_mode = w.get("layout_mode", "bsp")

            wins = []
            for win in w.get("windows", []):
                if win.get("is_floating", False):
                    continue
                app_name = win.get("app_name", win.get("app", ""))
                if not app_name:
                    continue
                title = win.get("title", "")
                win_focused = bool(win.get("is_focused", False) or win.get("focused", False))
                win_id = win.get("id", 0)
                if isinstance(win_id, dict):
                    win_id = win_id.get("idx", 0)
                wins.append({
                    "id": win_id,
                    "app": app_name,
                    "title": title,
                    "focused": win_focused,
                    "stack_index": 0
                })

            space_map[sid] = {
                "id": sid,
                "focused": is_focused,
                "layout_mode": layout_mode,
                "windows": wins
            }
        return True
    except Exception:
        return False

def try_yabai():
    global space_map
    try:
        spaces_raw = subprocess.check_output(["yabai", "-m", "query", "--spaces"], stderr=subprocess.DEVNULL).decode()
        windows_raw = subprocess.check_output(["yabai", "-m", "query", "--windows"], stderr=subprocess.DEVNULL).decode()
        spaces = json.loads(spaces_raw)
        windows = json.loads(windows_raw)

        space_map = {
            str(s["index"]): {
                "id": str(s["index"]),
                "focused": s.get("has-focus", False),
                "windows": [],
            }
            for s in spaces
        }

        for w in windows:
            if w.get("is-hidden") or w.get("is-floating") or w.get("is-sticky"):
                continue
            sid = str(w.get("space"))
            if sid in space_map:
                space_map[sid]["windows"].append({
                    "id": w.get("id"),
                    "app": w.get("app") or "",
                    "title": w.get("title") or "",
                    "focused": w.get("has-focus", False),
                    "stack_index": w.get("stack-index", 0),
                })
        return True
    except Exception:
        return False

if not try_rift() and not try_yabai():
    sys.exit(0)

prev_state = {}
if os.path.isfile(state_file):
    try:
        with open(state_file, "r") as f:
            prev_state = json.load(f)
    except Exception:
        pass

prev_focused_safe = str(prev_state.get("focused_safe") or "")
prev_spaces = prev_state.get("spaces", {})

new_state = {"focused_safe": "", "spaces": {}}
cmd_args = []

for sid_int in range(1, max_spaces + 1):
    sid = str(sid_int)
    safe = sid
    brk = f"{prefix}.{safe}.bracket"
    key = f"{prefix}.{safe}.key"
    title_item = f"{prefix}.{safe}.title"

    space = space_map.get(sid)
    if not space:
        continue

    is_focused = space.get("focused", False)
    if is_focused:
        new_state["focused_safe"] = safe

    wins = space["windows"]
    wins.sort(key=lambda w: w.get("stack_index", 0))

    if not show_empty and not wins and not is_focused:
        cmd_args.extend(["--set", brk, "drawing=off", "background.drawing=off"])
        cmd_args.extend(["--set", key, "drawing=off", "label.drawing=off"])
        cmd_args.extend(["--set", title_item, "drawing=off", "label.drawing=off"])
        for j in range(1, max_apps + 1):
            cmd_args.extend([
                "--set", f"{prefix}.{safe}.app.{j}",
                "drawing=off", "background.drawing=off",
                "icon.background.drawing=off", "icon.background.image=",
                "icon.background.image.scale=1.0"
            ])
        continue

    prev_space = prev_spaces.get(sid, {})
    prev_apps = prev_space.get("apps_json", [])
    prev_title = prev_space.get("title", "")
    prev_slot = prev_space.get("focused_slot", 0)

    # Key label
    if show_key:
        cmd_args.extend(["--set", key, "drawing=on", "label.drawing=on", f"label={sid}"])
    else:
        cmd_args.extend(["--set", key, "drawing=off", "label.drawing=off"])

    # Space window title
    focused_win = next((w for w in wins if w.get("focused")), None)
    title = ""
    if focused_win and show_title and is_focused:
        app = focused_win.get("app") or ""
        win_title = focused_win.get("title") or ""
        same = sum(1 for w in wins if w.get("app") == app)
        if app and (same <= 1 or app in always_display):
            title = app
        else:
            title = win_title or app
        if len(title) > max_len:
            title = title[:max_len] + "..."

    # Keep windows in stable order by ID
    wins_ordered = sorted(wins, key=lambda w: w.get("id", 0))
    apps = []
    focused_slot = 0
    for w in wins_ordered:
        app = w.get("app") or ""
        if not app:
            continue
        is_win_focused = w.get("focused", False)
        apps.append({"id": w.get("id"), "app": app, "focused": is_win_focused})
        if len(apps) >= max_apps:
            break

    # Apps slots
    for j in range(1, max_apps + 1):
        app_item = f"{prefix}.{safe}.app.{j}"
        idx = j - 1
        if idx < len(apps):
            app_info = apps[idx]
            app = app_info["app"]
            is_win_focused = app_info["focused"]
            if is_win_focused:
                focused_slot = j

            scale = 0.85
            if is_focused and is_win_focused:
                scale = float(focus_icon_scale)
            elif not is_focused:
                scale = 1.0

            prev_app_info = prev_apps[idx] if idx < len(prev_apps) else None
            prev_app = prev_app_info.get("app") if prev_app_info else None
            app_changed = (prev_app != app) or (prev_slot != j and is_win_focused)

            prev_scale = 1.0
            if prev_app_info:
                if prev_space.get("focused_slot") == j and prev_focused_safe == safe:
                    prev_scale = float(focus_icon_scale)
                elif prev_focused_safe == safe:
                    prev_scale = 0.85
                else:
                    prev_scale = 1.0
            else:
                app_changed = True

            if app_changed or abs(scale - prev_scale) > 0.01:
                cmd_args.extend([
                    "--set", app_item,
                    f"icon.background.image=app.{app}",
                    "icon.background.drawing=on",
                    "background.drawing=off",
                    "drawing=on"
                ])
                if do_anim and anim_app > 0:
                    cmd_args.extend([
                        "--animate", anim_curve, str(anim_app),
                        "--set", app_item,
                        "drawing=on", "background.drawing=off",
                        "icon.background.drawing=on",
                        f"icon.background.image.scale={scale}"
                    ])
                else:
                    cmd_args.extend([
                        "--set", app_item,
                        "drawing=on", "background.drawing=off",
                        "icon.background.drawing=on",
                        f"icon.background.image.scale={scale}"
                    ])
        else:
            if idx < len(prev_apps):
                cmd_args.extend([
                    "--set", app_item,
                    "drawing=off", "background.drawing=off",
                    "icon.background.drawing=off", "icon.background.image=",
                    "icon.background.image.scale=1.0"
                ])

    # Title label
    if title != prev_title or (sid not in prev_spaces):
        if is_focused and title:
            cmd_args.extend(["--set", title_item, "drawing=on", "label.drawing=on", f"label={title}", f"label.color={barik_fg}"])
        else:
            cmd_args.extend(["--set", title_item, "drawing=off", "label.drawing=off"])

    # Bracket background & animation
    bracket_focus_changed = (is_focused and safe != prev_focused_safe) or (not is_focused and safe == prev_focused_safe)
    color = active_bg if is_focused else inactive_bg
    prev_color = prev_space.get("color")
    if bracket_focus_changed or sid not in prev_spaces or prev_color != color:
        if do_anim and anim_space > 0 and bracket_focus_changed:
            cmd_args.extend(["--animate", anim_curve, str(anim_space), "--set", brk, "drawing=on", "background.drawing=on", f"background.color={color}", "background.border_width=0"])
        else:
            cmd_args.extend(["--set", brk, "drawing=on", "background.drawing=on", f"background.color={color}", "background.border_width=0"])

    new_state["spaces"][sid] = {
        "focused_slot": focused_slot,
        "title": title,
        "color": color,
        "apps_json": apps
    }

# Execute batched sketchybar command in one transaction
if cmd_args:
    subprocess.run(["sketchybar"] + cmd_args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

# Save state
tmp_state = state_file + ".next"
with open(tmp_state, "w") as f:
    json.dump(new_state, f)
os.replace(tmp_state, state_file)
PY
}

update_all() {
  if ! acquire_lock; then
    mark_pending_update
    return
  fi

  ensure_space_pool
  run_python_updater

  while [ -f "$PENDING_FILE" ]; do
    rm -f "$PENDING_FILE"
    run_python_updater
  done

  release_lock
}

case "$SENDER" in
  ""|forced|space_change|window_focus|windows_on_spaces|system_woke|rift_*)
    update_all
    ;;
esac
