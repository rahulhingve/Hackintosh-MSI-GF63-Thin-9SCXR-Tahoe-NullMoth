#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
UVC_BIN="${DIR}/uvc-util"
# SunplusIT Inc HD Webcam (MSI GF63 Thin 9SCXR): 0x5986:0x211b
# Enables dynamic frame rate for low-light auto-exposure (0 = locked 30fps / very dark indoors)
for _ in 1 2 3 4 5; do
  if "${UVC_BIN}" -V 0x5986:0x211b -s auto-exposure-priority=1 >/dev/null 2>&1; then
    exit 0
  fi
  sleep 2
done
exit 0
