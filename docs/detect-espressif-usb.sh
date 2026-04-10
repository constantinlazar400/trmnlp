#!/usr/bin/env bash
# One-shot check: is the Espressif USB JTAG/serial device (e.g. e-ink tablet) connected?
# Exit 0 if present, 1 if not. Optional: print serial port.

ESPRESSIF_VID=303a
ESPRESSIF_PID=1001

if lsusb -d "${ESPRESSIF_VID}:${ESPRESSIF_PID}" &>/dev/null; then
  echo "Espressif USB JTAG/serial (303a:1001) is connected."
  TTY=$(ls /dev/ttyACM* 2>/dev/null | head -1)
  [[ -n "$TTY" ]] && echo "Serial port: $TTY"
  exit 0
else
  echo "Espressif USB JTAG/serial (303a:1001) is not connected."
  exit 1
fi
