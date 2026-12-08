#!/bin/bash
# Instant optimistic click handler for sketchybar workspace pills

TARGET_SID="$1"
[ -z "$TARGET_SID" ] && exit 0

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
[ -z "${WHITE:-}" ] && source "$CONFIG_DIR/colors.sh" 2>/dev/null || true

STATE_FILE="${SPACES_STATE_FILE:-${TMPDIR:-/tmp}/sketchybar-barik-spaces.state}"
BARIK_ACTIVE_BG="${SPACES_ACTIVE_COLOR:-0x66FFFFFF}"
BARIK_INACTIVE_BG="${SPACES_INACTIVE_COLOR:-0x1AFFFFFF}"
ANIM_CURVE="${SPACES_ANIM_CURVE:-sin}"
ANIM_SPACE="${SPACES_ANIM_SPACE:-4}"

# 1. Read previously focused space index instantly without spawning jq
PREV_FOCUS=""
if [ -f "$STATE_FILE" ]; then
  PREV_FOCUS=$(sed -n 's/.*"focused_safe": *"\([^"]*\)".*/\1/p' "$STATE_FILE" 2>/dev/null)
fi

# If already focused, nothing to do
[ "$PREV_FOCUS" = "$TARGET_SID" ] && exit 0

# 2. Instant optimistic UI update (< 2ms)
if [ -n "$PREV_FOCUS" ] && [ "$PREV_FOCUS" != "$TARGET_SID" ]; then
  sketchybar --animate "$ANIM_CURVE" "$ANIM_SPACE" \
    --set "barik.ws.${PREV_FOCUS}.bracket" background.color="$BARIK_INACTIVE_BG" \
    --set "barik.ws.${TARGET_SID}.bracket" background.color="$BARIK_ACTIVE_BG"
else
  sketchybar --animate "$ANIM_CURVE" "$ANIM_SPACE" \
    --set "barik.ws.${TARGET_SID}.bracket" background.color="$BARIK_ACTIVE_BG"
fi

# 3. Asynchronously switch workspace in rift (0-based) or yabai fallback
if command -v rift-cli >/dev/null 2>&1; then
  rift-cli execute workspace switch "$(( TARGET_SID - 1 ))" 2>/dev/null &
elif command -v yabai >/dev/null 2>&1; then
  yabai -m space --focus "$TARGET_SID" 2>/dev/null &
fi
