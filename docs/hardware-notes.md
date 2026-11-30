# Hardware and System Notes (BenQ G925HDA & Latin American Keyboard)

These notes document system-level configuration outside this repository for the
author's local hardware setup.

## Monitor: BenQ G925HDA over DVI-I -> VGA

The BenQ G925HDA is connected through a **DVI-I -> VGA adapter without DDC**, so
the kernel cannot read its EDID and the R5 430 VBIOS does not expose
`1366x768`. On this machine the fix is applied at the kernel/initramfs level, not
inside this repository:

- Kernel parameters:
  `drm.edid_firmware=DVI-I-1:edid/benq-g925hda.bin video=DVI-I-1:1366x768@60e fbcon=nodefer`
- Initramfs drop-in `/etc/mkinitcpio.conf.d/10-monitor-benq.conf`:
  `MODULES+=(amdgpu)` and `FILES+=(/usr/lib/firmware/edid/benq-g925hda.bin)`
- EDID file: `/usr/lib/firmware/edid/benq-g925hda.bin` (128-byte EDID,
  SHA-256 `857d5dcd1913f1f7d936b70783cb7e23795a6a64baeba096d8d395bf6be05c4a`)
- Rebuild after changing it with `sudo mkinitcpio -P`, then reboot.
- Verify with `xrandr --query`: `DVI-I-1` should be connected at `1366x768`.

`bspwmrc` automatically detects connected outputs with `xrandr` and applies
`--auto`, keeping the mode injected by the kernel. No EDID command belongs in
`bspwmrc`, and the repository intentionally does not modify `/etc` or the
initramfs.

## Keyboard layout (`latam`)

The keyboard layout is configured system-wide, outside the repo. On the
installed system (not inside the chroot):

```bash
sudo localectl set-x11-keymap latam
localectl status
```

This writes `/etc/X11/xorg.conf.d/00-keyboard.conf`, which Xorg reads before
starting bspwm. Do not add `setxkbmap` to `bspwmrc`; it would duplicate or
override the system setting. If your keyboard is not Latin American, set your
own layout with `localectl`; the rice does not depend on `latam`.

One shortcut in `.config/sxhkd/sxhkdrc` is adapted to `latam`: `[` and `]` are on
the Shift level, so desktop navigation uses `Super + Shift + [` /
`Super + Shift + ]` instead of `Super + [` / `Super + ]`.
