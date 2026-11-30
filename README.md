# BSPWM Dotfiles — Arch Linux

A Catppuccin Mocha Red BSPWM setup with Polybar, Rofi, Picom, Alacritty/Kitty
and Neovim, organized so it can be installed, read and modified without
guessing where each file belongs.

![Desktop](docs/screenshot.png)

> Screenshot from the original upstream setup. The current Polybar config uses
> a single portable bar instead of one bar per monitor.

---

## Repository layout

```text
bspwm-dotfiles/
├── .config/                 # Everything that belongs in ~/.config
│   ├── alacritty/           # Terminal
│   ├── bspwm/               # bspwmrc + Wallpaper6.jpg
│   ├── gtk-2.0/             # GTK theme, icons and font
│   ├── gtk-3.0/
│   ├── gtk-4.0/
│   ├── kitty/               # Alternative terminal
│   ├── neofetch/            # Optional system info config
│   ├── nvim/                # Neovim (lazy.nvim, LSP, Treesitter)
│   ├── picom/               # Compositor
│   ├── polybar/             # Bar + optional Spotify scripts
│   ├── rofi/                # Launchers, power menus, applets, colors
│   └── sxhkd/               # Keybindings
├── bin/
│   └── bt_connect.sh        # Optional Bluetooth CLI helper -> ~/.local/bin
├── docs/
│   └── screenshot.png
├── extras/
│   └── firefox/
│       └── userChrome.css   # Optional Firefox chrome customization
├── packages/
│   ├── pacman.txt           # Official repositories
│   └── aur.txt              # AUR (optional)
├── themes/
│   ├── catppuccin-mocha-red-standard+default/
│   └── Zafiro-Nord-Dark-Black.tar.xz
├── install.sh
├── uninstall.sh
└── README.md
```

Only `.config/` is symlinked into `~/.config`. Assets live next to the config
that uses them (wallpaper inside `bspwm/`, Rofi background inside `rofi/images/`),
so there are no loose files at the repository root.

---

## Installation

### Quick install (Arch Linux)

```bash
git clone https://github.com/RaidenMGR47/bspwm-dotfiles.git ~/bspwm-dotfiles
cd ~/bspwm-dotfiles
./install.sh --full
```

Add `--bluetooth` only if you want the optional CLI helper:
`./install.sh --full --bluetooth`. The `Super + Shift + C` shortcut opens
Blueman and does not need the helper.

Run it as your normal user, **not** as root. The installer calls `sudo` when it
needs to install packages.

### Installer options

| Option          | What it does                                                        |
|-----------------|---------------------------------------------------------------------|
| `--full`        | Configs + themes + packages + `~/.xinitrc`                          |
| `--configs`     | Symlink `.config/*` into `~/.config` and create `~/.xinitrc`        |
| `--bluetooth`   | Install the optional `bt_connect.sh` CLI helper in `~/.local/bin`   |
| `--themes`      | Install the GTK theme into `~/.themes` and icons into `~/.icons`    |
| `--packages`    | Install `packages/pacman.txt` and, with yay/paru, `packages/aur.txt`|
| `--help`        | Show usage                                                          |

Options can be combined, for example `./install.sh --full --bluetooth` or
`./install.sh --configs --bluetooth`. The Bluetooth CLI helper is never installed
unless you ask for it; `Super + Shift + C` opens Blueman and works without it.

Existing config files and `~/.xinitrc` are **not deleted**: they are moved to
`~/.dotfiles-backup.YYYYMMDD_HHMMSS/` before the symlink is created. Bundled
themes in `~/.themes` and `~/.icons` are replaced when you rerun `--themes`.

### Manual installation

```bash
# 1. Packages
./install.sh --packages
# or:
sudo pacman -S --needed - < <(grep -vE '^[[:space:]]*(#|$)' packages/pacman.txt)
yay  -S --needed - < <(grep -vE '^[[:space:]]*(#|$)' packages/aur.txt)

# 2. Configs
./install.sh --configs

# 3. Optional Bluetooth CLI helper
./install.sh --bluetooth

# 4. Bundled GTK + icon themes
./install.sh --themes
```

`install.sh --configs` also writes a minimal `~/.xinitrc` that only loads
Xresources and runs `exec bspwm`. Autostart lives in `.config/bspwm/bspwmrc`
(sxhkd, picom, polybar, wallpaper) so nothing is started twice.

---

## Uninstall

```bash
./uninstall.sh --dry-run     # preview every action
./uninstall.sh               # remove repo symlinks and generated ~/.xinitrc
./uninstall.sh --themes      # also remove the bundled GTK theme and icons
./uninstall.sh --restore     # restore the newest ~/.dotfiles-backup.*
```

`--restore` restores the most recent backup created by `install.sh`; use
`--backup DIR` to choose a specific `~/.dotfiles-backup.*` directory. Files that
already exist are skipped, never overwritten.

The uninstaller removes only symlinks that point into this repository, the
generated `~/.xinitrc` (verified by its marker), and themes carrying the
installer marker. It never removes packages or unrelated user data.

---

## Post-install

1. Start X with `startx`, or point your display manager at `bspwm`.
2. **Bluetooth**: `Super + Shift + C` opens Blueman. The `--bluetooth` flag is
   only for the optional CLI helper; with it, create `~/.config/bt_device_mac`
   with your device MAC, or run `bt_connect.sh XX:XX:XX:XX:XX:XX`. Blueman does
   not need either file.
3. **Brightness**: `light` may need udev rules; the Rofi applet automatically
   falls back to `brightnessctl`.
4. Make sure `~/.local/bin` is in your `PATH` (it is by default for bash and
   fish on Arch).

---

## Keybindings (SXHKD)

### Launchers and applications

| Keys                     | Action                                  |
|--------------------------|-----------------------------------------|
| `Super + Return`         | Alacritty                               |
| `Super + A`              | Kitty                                   |
| `Super + Space`          | Rofi launcher (type-6)                  |
| `Super + Escape`         | Reload SXHKD                            |
| `Super + Shift + C`      | Open Blueman (Bluetooth manager)        |
| `Super + E`              | Firefox                                 |
| `Super + Shift + D`      | Spotify                                 |
| `Super + Shift + E`      | Firefox → YouTube                       |
| `Super + Shift + P`      | Firefox private window                  |
| `Super + Shift + X`      | Rofi power menu (type-2)                |

### Media

| Keys                     | Action                                  |
|--------------------------|-----------------------------------------|
| `Super + Shift + A`      | Play/pause Spotify                      |
| `XF86AudioPlay`          | Play/pause current player               |
| `XF86AudioPrev`          | Previous track                          |
| `XF86AudioNext`          | Next track                              |
| `XF86AudioRaiseVolume`   | Volume +5%                              |
| `XF86AudioLowerVolume`   | Volume −5%                              |
| `XF86AudioMute`          | Mute                                    |

### Window management

| Keys                              | Action                              |
|-----------------------------------|-------------------------------------|
| `Super + Alt + Q` / `R`           | Quit / restart BSPWM                |
| `Super + W` / `Shift + W`         | Close / kill window                 |
| `Super + M`                       | Toggle monocle layout               |
| `Super + G`                       | Swap with the biggest window        |
| `Super + Y`                       | Send marked node to preselected     |
| `Super + {T, Shift + T, S, F}`    | Tiled / pseudo-tiled / floating / fullscreen |
| `Super + Ctrl + {M, X, Y, Z}`     | Mark / lock / sticky / private      |
| `Super + {H, J, K, L}`            | Focus west / south / north / east   |
| `Super + Shift + {H, J, K, L}`    | Swap west / south / north / east    |
| `Super + {O, I}`                  | Older / newer node in focus history |
| `Alt + Tab`                       | Last focused node                   |
| `Super + Tab`                     | Focus previous monitor              |
| `Super + Shift + BracketLeft/Right` | Previous / next desktop on monitor |
| `Super + Ctrl + {H, J, K, L}`     | Preselect direction                 |
| `Super + Ctrl + {1..9}`           | Preselect ratio 0.1–0.9             |
| `Super + Ctrl + Space`            | Cancel node preselection            |
| `Super + Ctrl + Shift + Space`    | Cancel desktop preselection         |
| `Super + Alt + {H, J, K, L}`      | Expand window                       |
| `Super + Alt + Shift + {H, J, K, L}` | Contract window                  |
| `Super + Arrow keys`              | Move floating window                |

### Desktops

| Keys                          | Action                              |
|-------------------------------|-------------------------------------|
| `Super + 1..0`                | Focus desktop 1–10 (primary)        |
| `Super + Alt + 1..0`          | Focus desktop 11–20 (secondary)     |
| `Super + Shift + 1..0`        | Move window to desktop 1–10         |
| `Super + Alt + Shift + 1..0`  | Move window to desktop 11–20        |

With two monitors, BSPWM assigns desktops `1..0` to the primary monitor and
`11..20` to the secondary one. Use `Super + Alt + 1..0` to reach the secondary
desktops directly, or `Super + Tab` plus `Super + Shift + [` /
`Super + Shift + ]` to cycle through them. On the Latin American layout those
brackets are on the Shift level, hence the extra `Shift`.

---

## Components

| Component        | Notes                                                        |
|------------------|--------------------------------------------------------------|
| WM               | BSPWM + SXHKD                                                |
| Bar              | Polybar, single portable bar (`[bar/main]`)                  |
| Launcher         | Rofi: 7 launcher styles, 6 power menus, applets              |
| Terminals        | Alacritty (primary), Kitty (alternative)                     |
| Editor           | Neovim with lazy.nvim, LSP, Treesitter, Telescope, Neo-tree  |
| Compositor       | Picom with blur and rounded corners                          |
| Shell            | Fish config (optional; the rice works with any shell)        |
| Notifications    | Dunst                                                        |
| Audio            | PipeWire + WirePlumber, controlled with `pactl`              |
| Brightness       | `light` with `brightnessctl` fallback                        |
| Bluetooth        | BlueZ + Blueman                                              |
| Fonts            | JetBrainsMono Nerd Font, FiraCode Nerd Font, Font Awesome 6  |

### Polybar

One bar renders on the primary monitor with: launcher, BSPWM workspaces,
active window, date/time, volume, memory, CPU, filesystem and power button.
The old per-monitor bars (`Secondary`, `cpu`, `memory`, ...) were consolidated
into `[bar/main]`.

An optional `[module/spotify]` definition remains in `polybar/config.ini`;
enable it in `modules-right` if you want now-playing information. The scripts
in `polybar/scripts/` are used by that module.

### Rofi

- Launchers: `rofi/launchers/type-1` … `type-7` (active: `type-6`).
- Power menus: `rofi/powermenu/type-1` … `type-6` (active: `type-2`).
- Applets: volume, brightness, battery, screenshot, music, quicklinks, apps.
- Themes were written for Rofi 1.7.3; newer versions may print deprecation
  warnings but keep working.

### Themes

The GTK theme folder **must keep its exact name**,
`catppuccin-mocha-red-standard+default`, because that name is what
`.config/gtk-2.0/settings.ini`, `gtk-3.0/settings.ini` and
`gtk-4.0/settings.ini` reference. `install.sh --themes` copies it to
`~/.themes/` and extracts Zafiro to `~/.icons/`.

---

## Customization

- **Wallpaper**: replace `.config/bspwm/Wallpaper6.jpg` with your own image and
  keep the filename, or edit the `feh` line in `.config/bspwm/bspwmrc`.
- **Monitors**: `bspwmrc` detects connected outputs with `xrandr` and handles
  one or two monitors automatically. It calls `--auto`, so it uses whatever
  mode Xorg already reports; it does not read EDID or DDC itself.
- **Bar**: colors and modules are in `.config/polybar/config.ini`.
- **Rofi**: colors in `.config/rofi/colors/`, styles in each `type-*` folder.
- **Firefox chrome**: copy `extras/firefox/userChrome.css` into your Firefox
  profile's `chrome/` folder (it is not a `~/.config` file).

---

## Monitor and keyboard on the BenQ G925HDA machine

The BenQ G925HDA is connected through a **DVI-I → VGA adapter without DDC**, so
the kernel cannot read its EDID and the R5 430 VBIOS does not expose
1366x768. On this machine the fix is applied at the kernel/initramfs level, not
inside this repository:

- Kernel parameters:
  `drm.edid_firmware=DVI-I-1:edid/benq-g925hda.bin video=DVI-I-1:1366x768@60e fbcon=nodefer`
- Initramfs drop-in `/etc/mkinitcpio.conf.d/10-monitor-benq.conf`:
  `MODULES+=(amdgpu)` and `FILES+=(/usr/lib/firmware/edid/benq-g925hda.bin)`
- EDID file: `/usr/lib/firmware/edid/benq-g925hda.bin` (128-byte EDID,
  SHA-256 `857d5dcd1913f1f7d936b70783cb7e23795a6a64baeba096d8d395bf6be05c4a`)
- Rebuild after changing it with `sudo mkinitcpio -P`, then reboot.
- Verify with `xrandr --query`: `DVI-I-1` should be connected at 1366x768.

`bspwmrc` then runs `xrandr --output DVI-I-1 --primary --auto`, which keeps the
mode injected by the kernel. No EDID command belongs in `bspwmrc`, and the
repository intentionally does not modify `/etc` or the initramfs.

The keyboard layout is also system-wide, outside the repo. On the installed
system (not inside the chroot):

```bash
sudo localectl set-x11-keymap latam
localectl status
```

This writes `/etc/X11/xorg.conf.d/00-keyboard.conf`, which Xorg reads before
starting bspwm. Do not add `setxkbmap` to `bspwmrc`; it would duplicate or
override the system setting. If your keyboard is not Latin American, set your
own layout with `localectl`; the rice does not depend on `latam`.

One shortcut is adapted to `latam`: `[` and `]` are on the Shift level, so the
desktop navigation is `Super + Shift + [` / `Super + Shift + ]` instead of
`Super + [` / `Super + ]`.

---

## Known limitations

- The bar renders on the primary monitor only.
- `light` needs udev rules on some laptops; use `brightnessctl` if it fails.
- The Rofi window switcher requires `wmctrl`.
- The clock popup requires `gsimplecal`.
- Power actions use `systemctl` and need a working logind/polkit setup.

---

## Credits

- Original author: **Pranay-Lad** — [Dotfilesv2](https://github.com/Pranay-Lad/Dotfilesv2)
- Rofi themes: **Aditya Shakya** ([adi1090x](https://github.com/adi1090x))
- Color scheme: **Catppuccin**
- Icons: **Zafiro** by **vinceliuice**
