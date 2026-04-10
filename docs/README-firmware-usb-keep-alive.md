# Firmware changes to keep USB connected (ESP32 e-ink tablet)

The tablet uses an **ESP32-S3** (or similar) with built-in **USB Serial/JTAG** (303a:1001). The connection drops because the firmware puts the chip into **light sleep** to save power. During light sleep the USB clocks are gated, so the host sees the device as disconnected.

## Fix in ESP-IDF firmware

Espressif provides an option that keeps the USB link up while the cable is connected:

### Option: `CONFIG_USJ_NO_AUTO_LS_ON_CONNECTION`

- **What it does:** Stops the chip from entering **automatic light sleep** while the USB Serial/JTAG controller is connected to a host. USB stays up as long as the cable is plugged in.
- **Trade-off:** Higher power use when USB is connected (clock kept on).
- **Docs:** [USB Serial/JTAG Console – Sleep Mode Considerations](https://docs.espressif.com/projects/esp-idf/en/stable/esp32s3/api-guides/usb-serial-jtag-console.html#sleep-mode-considerations)

**How to enable (when you have ESP-IDF source):**

1. Open menuconfig:
   ```bash
   idf.py menuconfig
   ```
2. Go to: **Component config → ESP System Settings → [*] USB Serial/JTAG config** (or similar; path may vary by IDF version).
3. Enable: **Prevent automatic light sleep when USB Serial/JTAG is connected**  
   (Kconfig name: `CONFIG_USJ_NO_AUTO_LS_ON_CONNECTION`).
4. Save, then build and flash:
   ```bash
   idf.py build
   idf.py -p /dev/ttyACM0 flash
   ```

If the USB port disappears before you can flash, put the device in **download mode** (GPIO0 low, then reset), then flash; the port may appear briefly after reset.

### Alternative: disable automatic light sleep globally

If you can’t find `CONFIG_USJ_NO_AUTO_LS_ON_CONNECTION` or your chip is ESP32-C3:

- In menuconfig: **Component config → Power Management →** disable **Support for automatic light sleep**,  
  or ensure **FreeRTOS → Tickless idle** is disabled so `esp_pm_configure()` with light sleep doesn’t take effect.
- Or in code: if the app calls `esp_pm_configure()`, set `light_sleep_enable` to `false` in `esp_pm_config_t`.

### Don’t reconfigure USB pins

The USB Serial/JTAG uses **GPIO 19 (D-)** and **GPIO 20 (D+)**. If the application reconfigures or disables these pins, the USB device disappears. Ensure no code touches GPIO 19/20 for other uses.

### Deep sleep

If the app calls `esp_deep_sleep_start()`, the USB device is powered off and will disappear. There is no “keep USB on in deep sleep” option; avoid deep sleep if you need USB connected.

---

## Getting the firmware source

To change these options you need either the **original firmware source** or an **open firmware** that supports your hardware.

1. **Identify the device**  
   Check the tablet’s label, box, or manual for model/brand. Search for “[model] firmware source” or “[model] open source”.

2. **Check the vendor**  
   Some e-ink devices ship with or link to source (e.g. on GitHub). Others are closed; you may only get binaries.

3. **Community / open firmware**  
   Search for “ESP32 e-ink tablet firmware”, “ESP32-S3 e-paper open source”. Projects like **epdiy**, **UpdateMate**, or device-specific communities sometimes have build instructions and menuconfig. If you find a compatible firmware, enable `CONFIG_USJ_NO_AUTO_LS_ON_CONNECTION` (or disable automatic light sleep) in that project and flash it.

4. **Build environment**  
   You need [ESP-IDF](https://docs.espressif.com/projects/esp-idf/en/stable/esp32s3/get-started/) (or the Arduino core with ESP-IDF backend) and the project’s source. Then run `idf.py menuconfig` in the project and apply the options above.

---

## Summary

| Cause              | What to change in firmware |
|--------------------|----------------------------|
| Automatic light sleep | Enable `CONFIG_USJ_NO_AUTO_LS_ON_CONNECTION` or disable automatic light sleep / tickless idle. |
| Manual light/deep sleep | Avoid calling `esp_light_sleep_start()` / `esp_deep_sleep_start()` while USB must stay connected. |
| USB pins reused    | Do not use GPIO 19/20 for anything else. |

If you tell me the exact tablet model (or a link to its firmware repo), I can point to where to enable this option in that project.
