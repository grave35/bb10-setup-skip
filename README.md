# bb10-setup-skip

Skip the **first-time setup / activation wizard** on BlackBerry 10 devices
(Dev Alpha, Z10, Q10, …) and boot straight to the homescreen.

BlackBerry's activation servers are gone, so on a stock OS the initial setup can
never complete and you never reach the desktop. This patches the OS image so the
first-launch wizard is not started at boot.

> ⚠️ **Disclaimer** — For educational/homebrew use on devices whose activation
> servers no longer exist. You do this at your own risk. Not affiliated with or
> endorsed by BlackBerry/RIM. No warranty. This repo contains **only** a small
> patch script — no firmware and no proprietary binaries.

Tested on: **BlackBerry 10 Dev Alpha PRO100-2** (HWID `0x04002307`, STE M5730),
firmware `10.0.10.263`. The same trick is well known for the PlayBook.

---

## What it does

Inside the OS filesystem image (`*.3.ufs`, a QNX6 volume) there is a config block
that appears **twice**. In both copies it flips two values `1` → `0`:

```
deactivate_mode::1  ->  deactivate_mode::0
autorun::1          ->  autorun::0
```

`autorun::1` together with `autorun_app::sys.firstlaunch…` is what launches the
setup wizard at boot. With it disabled, the device boots straight to the
homescreen.

Only **4 bytes** change (`0x31` `'1'` → `0x30` `'0'`). Because the string length
is unchanged, no offsets shift and the QNX6 filesystem stays valid.

## Usage

```bash
# apply  (::1 -> ::0)
./patch-setup-skip.sh path/to/Autoload-...-*.3.ufs

# revert (::0 -> ::1)
./patch-setup-skip.sh --revert path/to/Autoload-...-*.3.ufs
```

The script locates the config strings itself, so it works across builds/devices —
it does not rely on hard-coded offsets.

## Full flashing flow (with bb10mt)

You provide your own OS firmware and the [bb10mt](https://bb10.root.sx) MultiTool
(not included here).

1. Extract the OS from the autoloader (e.g. with bb10mt / Sachesi) to get the
   `*.3.ufs`.
2. Patch it:
   ```bash
   ./patch-setup-skip.sh Autoload-DevAlpha-10.0.10.263.0.3.ufs
   ```
3. Repack the OS container (fake signature is accepted by dev devices):
   ```bash
   bb10mt pack -c OS-PATCHED.signed -l Autoload-...-0.lst -s
   ```
4. Enter the bootloader (bb10mt talks to BootROM — cold-boot window of ~1–2 s):
   start the flash command, wait for `Connecting to BootROM…`, then battery-pull
   and power on.
5. Flash **one file per invocation** (important on macOS — libusb tends to time
   out on batched transfers):
   ```bash
   bb10mt flash -i OS-PATCHED.signed      # OS
   bb10mt flash -i Autoload-...-1.signed  # radio, separately
   ```

## Notes & gotchas

- **Apple Silicon:** use the `aarch64` bb10mt build; the x64 build fails to load
  libusb. Install libusb with `brew install libusb`.
- **Blocklist:** dev devices reject PROD builds (use DEV); on the tested unit the
  DEV blocklist only covers ≤ `10.0.9.2320`, so `10.0.10.263` is allowed.
- A trailing `LIBUSB_ERROR_OTHER` at the end of a bb10mt command on macOS is
  cosmetic (teardown). A mid-transfer `SendBlock: Timeout` is the real failure —
  just re-run; it is not a brick (BootROM is never touched).
- `bb10mt qnx6 fsck` reports ~60 "errors" even on an unpatched image — that is a
  property of RIM's images, not a result of the patch.

## Credits

Method based on prior community work:
- [bb10.root.sx](https://bb10.root.sx) — BB10 rooting research & bb10mt MultiTool
- michioxd — "Skip initial setup in BB QNX" writeup
- CrackBerry / r/PlayBook community

## License

[MIT](LICENSE)
