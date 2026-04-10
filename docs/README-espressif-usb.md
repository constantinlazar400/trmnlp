# Espressif USB (e-ink tablet) detection

The tablet shows up as **Espressif USB JTAG/serial debug unit** (`303a:1001`). The connection is intermittent (< 1 minute).

## Scripts

- **`./detect-espressif-usb.sh`** — One-shot: reports if the device is connected and the serial port (e.g. `/dev/ttyACM0`).
- **`./watch-espressif-usb.sh`** — Background watcher: logs `CONNECTED` / `DISCONNECTED` every 2 seconds.  
  - Optional: `POLL_SEC=1 ./watch-espressif-usb.sh` for faster polling.
- **`./hold-espressif-connection.sh`** — **Catch and try to keep the connection open:** when the device appears it:
  1. Disables USB autosuspend for that device (so the kernel doesn’t suspend it).
  2. Opens the serial port and holds it open (so the link stays in use).
  Run in a terminal or in the background: `nohup ./hold-espressif-connection.sh &`. If writing `power/control` fails, run with `sudo`. Uses 1 s polling by default; set `POLL_SEC=2` if you prefer.

## When it’s connected

- **Serial port:** `/dev/ttyACM0` (or next free number). Use with screen, minicom, or your app:
  - `screen /dev/ttyACM0 115200`
  - `minicom -D /dev/ttyACM0 -b 115200`
- **Permissions:** You may need to be in group `dialout`, or use udev (see below).

## If the connection keeps dropping

The script already disables USB autosuspend and holds the serial port open. If the link still drops after a few seconds, the cause is almost certainly **device-side or hardware**, not the host.

**Try (in order):**

1. **Keepalive** — Some devices stay up when they see periodic traffic. Run with newline keepalive every 5 seconds:
   ```bash
   sudo SEND_KEEPALIVE=5 ./hold-espressif-connection.sh
   ```
   (May interfere if the device interprets serial data as commands; stop if the tablet misbehaves.)

2. **Cable** — Use another USB **data** cable (many are charge-only and drop the data link).

3. **Port / power** — Plug into a direct motherboard USB port or a **powered** hub. Brown-out on the tablet’s USB controller can cause short-lived connections.

4. **Firmware / settings** — Check the tablet’s docs for “USB stay on”, “keep USB connected”, or “disable USB sleep”. Some ESP32 firmware turns USB off after a timeout; only a firmware or config change on the device can fix that. **See [README-firmware-usb-keep-alive.md](README-firmware-usb-keep-alive.md)** for how to change the firmware (enable `CONFIG_USJ_NO_AUTO_LS_ON_CONNECTION` or disable automatic light sleep) so USB stays connected.

## Optional: udev rules (stable name, permissions, keep connection)

Create `/etc/udev/rules.d/99-espressif-eink.rules`:

```bash
# Espressif USB JTAG/serial (e.g. e-ink tablet) - stable symlink + dialout
SUBSYSTEM=="tty", ATTRS{idVendor}=="303a", ATTRS{idProduct}=="1001", SYMLINK+="ttyEspressifEink", MODE="0666"

# Disable USB autosuspend so the connection is less likely to drop
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="303a", ATTR{idProduct}=="1001", ATTR{power/control}="on"
```

Then run: `sudo udevadm control --reload-rules` and reconnect. The device will also appear as `/dev/ttyEspressifEink` when present, and autosuspend will be disabled for it.
