#!/usr/bin/env bash
# Watch for Espressif USB JTAG/serial debug unit (303a:1001) - e.g. e-ink tablet.
# Run when the tablet connection is intermittent; logs when device appears/disappears.

set -e
ESPRESSIF_VID=303a
ESPRESSIF_PID=1001
POLL_SEC=${POLL_SEC:-2}
SEEN=
LAST_DEV=

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }

while true; do
  DEV=$(lsusb -d "${ESPRESSIF_VID}:${ESPRESSIF_PID}" 2>/dev/null || true)
  TTY=$(ls /dev/ttyACM* 2>/dev/null | head -1 || true)

  if [[ -n "$DEV" ]]; then
    if [[ -z "$SEEN" ]]; then
      SEEN=1
      log "CONNECTED: $DEV"
      [[ -n "$TTY" ]] && log "  Serial port: $TTY"
    fi
    LAST_DEV=$DEV
  else
    if [[ -n "$SEEN" ]]; then
      log "DISCONNECTED (was: $LAST_DEV)"
      SEEN=
      LAST_DEV=
    fi
  fi

  sleep "$POLL_SEC"
done
