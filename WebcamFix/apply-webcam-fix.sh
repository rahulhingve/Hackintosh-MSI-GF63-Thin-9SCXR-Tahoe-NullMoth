#!/usr/bin/env bash
set -uo pipefail
UVC_BIN="$HOME/.local/bin/uvc-util"
LOG_FILE="$HOME/Library/Logs/webcamfix.log"
VID_PID="0x5986:0x211b"

# Keep log small (last 200 lines)
if [[ -f "$LOG_FILE" ]] && [[ $(wc -l < "$LOG_FILE") -gt 200 ]]; then
  tail -n 100 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
fi

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG_FILE"; }

# Fast check: if already set to 1, do nothing (zero flicker / zero write)
cur="$("$UVC_BIN" -V "$VID_PID" -o auto-exposure-priority 2>/dev/null || true)"
if [[ "$cur" == "1" ]]; then
  exit 0
fi

# Retry up to 90s (30 x 3s) for cold boot / USB enumeration / wake
for i in $(seq 1 30); do
  if "$UVC_BIN" -V "$VID_PID" -s auto-exposure-priority=1 >/dev/null 2>&1; then
    after="$("$UVC_BIN" -V "$VID_PID" -o auto-exposure-priority 2>/dev/null || true)"
    if [[ "$after" == "1" ]]; then
      log "OK: auto-exposure-priority set to 1 (attempt $i, was '${cur:-unset}')"
      exit 0
    fi
  fi
  sleep 3
done

log "FAIL: could not set auto-exposure-priority=1 after 30 attempts"
exit 1
