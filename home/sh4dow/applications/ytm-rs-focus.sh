#!/usr/bin/env bash
# Pause ytm-rs while any other application is producing audio, then resume it.
# hell yeah comfort level up

set -uo pipefail

PLAYER_BUS="${YTM_BUS:-org.mpris.MediaPlayer2.ytm_rs}"
MPRIS_PATH="/org/mpris/MediaPlayer2"
MPRIS_IFACE="org.mpris.MediaPlayer2.Player"

YTM_PROC="${YTM_PROC:-ytm-rs}"
YTM_NAME_REGEX="${YTM_NAME_REGEX:-ytm|yt[ _-]?music|youtube music}"
PAUSE_DELAY="${PAUSE_DELAY:-2}"
RESUME_DELAY="${RESUME_DELAY:-2}"
POLL_INTERVAL="${POLL_INTERVAL:-1}"
IGNORE_APPS="${IGNORE_APPS:-}"
DEBUG="${DEBUG:-0}"

# Parse `pw-cli info all` and print running playback streams as four
# US-separated (\037) fields:
#   pid  application.name  application.process.binary  node.name
#   sure
AWK_STREAMS=$(cat <<'AWK'
function value(line,    v) {
    v = line
    sub(/^[^"]*"/, "", v)
    sub(/".*$/, "", v)
    return v
}

function emit() {
    if (is_node && media_class == "Stream/Output/Audio" && state == "running") {
        printf "%s\037%s\037%s\037%s\n", pid, app, binary, node
    }
}

/^\tid: / {
    emit()
    type = ""
    state = ""
    media_class = ""
    app = ""
    binary = ""
    node = ""
    pid = ""
    is_node = 0
    next
}

/^\ttype: / {
    if ($2 ~ /^PipeWire:Interface:Node\//) {
        is_node = 1
    }
    next
}

is_node && /^[[:space:]]*\*?[[:space:]]*state: "/ {
    state = value($0)
    next
}

is_node && /media\.class = "/ {
    media_class = value($0)
    next
}

is_node && /application\.name = "/ {
    app = value($0)
    next
}

is_node && /application\.process\.binary = "/ {
    binary = value($0)
    next
}

is_node && /application\.process\.id = "/ {
    pid = value($0)
    next
}

is_node && /node\.name = "/ {
    node = value($0)
    next
}

END {
    emit()
}
AWK
)

log() {
  if [ "$DEBUG" = "1" ]; then
    printf '%s %s\n' "$(date +%H:%M:%S)" "$*" >&2
  fi
}

now_ms() {
  date +%s%3N
}

mpris_status() {
  local out
  out=$(busctl --user get-property "$PLAYER_BUS" "$MPRIS_PATH" \
    "$MPRIS_IFACE" PlaybackStatus 2>/dev/null) || return 1
  out=${out#s \"}
  out=${out%\"}
  printf '%s' "$out"
}

mpris_cmd() {
  busctl --user call "$PLAYER_BUS" "$MPRIS_PATH" "$MPRIS_IFACE" "$1" \
    >/dev/null 2>&1
}

running_streams() {
  pw-cli info all 2>/dev/null | awk "$AWK_STREAMS" 2>/dev/null || true
}

ytm_pids=()
ytm_pids_at=0

refresh_ytm_pids() {
  local now=$1 pids
  if [ $((now - ytm_pids_at)) -ge 30000 ]; then
    pids=$(pgrep -x "$YTM_PROC" 2>/dev/null || true)
    if [ -n "$pids" ]; then
      mapfile -t ytm_pids <<<"$pids"
    else
      ytm_pids=()
    fi
    ytm_pids_at=$now
  fi
}

# Succeeds if a stream that is not ytm-rs is currently running.
other_audio() {
  local now=$1 pid app binary node p
  refresh_ytm_pids "$now"

  while IFS=$'\037' read -r pid app binary node; do
    [ -n "$pid$app$binary$node" ] || continue

    # Some stream nodes carry a process id; match it when present.
    for p in "${ytm_pids[@]}"; do
      if [ -n "$pid" ] && [ "$pid" = "$p" ]; then
        continue 2
      fi
    done

    # Fallback in case the pid is missing or namespaced.
    if printf '%s %s %s' "$app" "$binary" "$node" |
      grep -qiE "$YTM_NAME_REGEX"; then
      continue
    fi

    if [ -n "$IGNORE_APPS" ] &&
      printf '%s %s %s' "$app" "$binary" "$node" |
      grep -qiE "$IGNORE_APPS"; then
      continue
    fi

    log "other audio: app='$app' binary='$binary' node='$node' pid='$pid'"
    return 0
  done <<<"$(running_streams)"

  return 1
}

check() {
  local status
  if status=$(mpris_status); then
    printf 'ytm-rs: %s\n' "$status"
  else
    printf 'ytm-rs: not running\n'
  fi
  if other_audio "$(now_ms)"; then
    printf 'other audio: yes\n'
  else
    printf 'other audio: no\n'
  fi
}

if [ "${1:-}" = "--check" ]; then
  check
  exit 0
fi

paused_by_us=0
override=0
other_since=0
quiet_since=0
last_pause=0
last_status=""

log "watching; pause after ${PAUSE_DELAY}s of other audio, resume after ${RESUME_DELAY}s of silence"

while true; do
  now=$(now_ms)

  if ! status=$(mpris_status); then
    if [ "$last_status" != "not-running" ]; then
      log "ytm-rs is not running"
      last_status="not-running"
    fi
    paused_by_us=0
    override=0
    other_since=0
    quiet_since=0
    sleep "$POLL_INTERVAL"
    continue
  fi

  if [ "$status" != "$last_status" ]; then
    log "ytm-rs: $status"
    last_status="$status"
  fi

  # Only inspect the audio graph when there is something we could do:
  # pause playing music, or resume music that this daemon paused.
  if [ "$status" = "Playing" ] || [ "$paused_by_us" = "1" ]; then
    if other_audio "$now"; then
      quiet_since=0

      if [ "$status" = "Playing" ]; then
        # If we paused it and it is playing again a while later, the
        # user resumed it on purpose: don't fight for this interruption.
        if [ "$paused_by_us" = "1" ] && [ "$last_pause" -gt 0 ] &&
          [ $((now - last_pause)) -gt 2000 ]; then
          log "user resumed playback; backing off until this interruption ends"
          override=1
          paused_by_us=0
        fi

        if [ "$override" = "0" ] && [ "$paused_by_us" = "0" ]; then
          if [ "$other_since" -eq 0 ]; then
            other_since=$now
          fi
          if [ $((now - other_since)) -ge $((PAUSE_DELAY * 1000)) ]; then
            log "pausing ytm-rs"
            if mpris_cmd Pause; then
              paused_by_us=1
              last_pause=$now
              override=0
            else
              log "failed to pause ytm-rs"
            fi
          fi
        fi
      fi
    else
      other_since=0
      override=0

      if [ "$status" = "Paused" ] && [ "$paused_by_us" = "1" ]; then
        if [ "$quiet_since" -eq 0 ]; then
          quiet_since=$now
        fi
        if [ $((now - quiet_since)) -ge $((RESUME_DELAY * 1000)) ]; then
          log "resuming ytm-rs"
          if mpris_cmd Play; then
            paused_by_us=0
            quiet_since=0
          else
            log "failed to resume ytm-rs"
          fi
        fi
      elif [ "$status" = "Playing" ]; then
        paused_by_us=0
        quiet_since=0
      fi
    fi
  else
    # ytm-rs is paused/stopped on its own; nothing to manage.
    other_since=0
    quiet_since=0
    override=0
  fi

  sleep "$POLL_INTERVAL"
done
