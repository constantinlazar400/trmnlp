#!/usr/bin/env bash
# Catch the Espressif USB (e-ink tablet) when it appears and try to keep the
# connection open: disable USB autosuspend and hold the serial port open.
# Run in a terminal or in the background (e.g. nohup ./hold-espressif-connection.sh &).
# Optional: SEND_KEEPALIVE=5 sends a newline to the serial port every 5 seconds;
#   some devices stay connected when they see traffic (may interfere with the device).

set -e
ESPRESSIF_VID=303a
ESPRESSIF_PID=1001
POLL_SEC=${POLL_SEC:-1}
TTY_POLL_SEC=0.5
TTY_WAIT_MAX=30
# Number of polls (TTY_POLL_SEC each) before giving up; integer for (( )) arithmetic
TTY_WAIT_ITERS=60

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }

find_usb_sysfs() {
  for d in /sys/bus/usb/devices/*; do
    [[ -d "$d" ]] || continue
    [[ "$d" = *:* ]] && continue
    [[ -f "$d/idVendor" && -f "$d/idProduct" ]] || continue
    vid=$(cat "$d/idVendor" 2>/dev/null)
    pid=$(cat "$d/idProduct" 2>/dev/null)
    [[ "$vid" == "$ESPRESSIF_VID" && "$pid" == "$ESPRESSIF_PID" ]] && echo "$d" && return
  done
  return 1
}

disable_autosuspend() {
  local dev="$1"
  local ctrl="$dev/power/control"
  if [[ -f "$ctrl" ]]; then
    if ( echo -n on > "$ctrl" ) 2>/dev/null; then
      log "Disabled USB autosuspend for device."
    else
      log "Could not disable autosuspend (run with: sudo $0)."
    fi
  fi
}

wait_for_tty() {
  local i=0
  local max=60
  while (( i < max )); do
    TTY=$(ls /dev/ttyACM* /dev/ttyUSB* 2>/dev/null | head -1)
    [[ -n "$TTY" ]] && return 0
    sleep 0.5
    (( i++ )) || true
  done
  return 1
}

device_present() {
  lsusb -d "${ESPRESSIF_VID}:${ESPRESSIF_PID}" &>/dev/null
}

log "Watching for Espressif USB (${ESPRESSIF_VID}:${ESPRESSIF_PID}). When connected, will hold port open."

while true; do
  if ! device_present; then
    sleep "$POLL_SEC"
    continue
  fi

  SYSFS=$(find_usb_sysfs) || { sleep "$POLL_SEC"; continue; }
  log "Device seen. Disabling autosuspend and waiting for serial port..."
  disable_autosuspend "$SYSFS"

  if ! wait_for_tty; then
    log "No /dev/ttyACM* after ${TTY_WAIT_MAX}s; will retry."
    sleep "$POLL_SEC"
    continue
  fi

  log "Holding connection open: $TTY (fd held open; Ctrl+C to release and re-poll)"
  exec 3<>"$TTY"
  ka_sec=0
  while device_present && [[ -e "$TTY" ]]; do
    sleep 1
    if [[ -n "${SEND_KEEPALIVE}" && "${SEND_KEEPALIVE}" -gt 0 ]] 2>/dev/null; then
      (( ka_sec++ )) || true
      if (( ka_sec >= SEND_KEEPALIVE )); then
        printf '\n' >&3 2>/dev/null || true
        ka_sec=0
      fi
    fi
  done
  exec 3>&-
  log "Connection lost. Re-polling..."
done
