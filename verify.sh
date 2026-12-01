#!/usr/bin/env bash
#
# Dotfilesv2 verification & diagnostic report script for Arch Linux
# Checks installed packages, symlinks, themes, services, monitors/EDID and runtime state.
#
set -uo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"
REPORT_FILE="$HOME/bspwm-verify-report.txt"
WRITE_FILE=1

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

ERRORS=0
WARNINGS=0

usage() {
    cat <<EOF
Dotfilesv2 verification script

Usage: $0 [OPTION]...

Options:
    --out FILE    Save plain-text report to FILE (default: ~/bspwm-verify-report.txt)
    --no-file     Print to terminal only without writing a report file
    --help, -h    Show this help
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --out)
            shift
            if [ "$#" -eq 0 ]; then
                echo "Error: --out requires a file path" >&2
                exit 1
            fi
            REPORT_FILE="$1"
            WRITE_FILE=1
            ;;
        --out=*)
            REPORT_FILE="${1#*=}"
            WRITE_FILE=1
            ;;
        --no-file)
            WRITE_FILE=0
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

section() {
    echo
    echo -e "${BLUE}=== $* ===${NC}"
}

ok()   { echo -e "${GREEN}[OK]${NC}      $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}    $*"; WARNINGS=$((WARNINGS + 1)); }
fail() { echo -e "${RED}[MISSING]${NC} $*"; ERRORS=$((ERRORS + 1)); }
info() { echo -e "${BLUE}[INFO]${NC}    $*"; }

run_checks() {
section "System Info"
echo "Date:     $(date '+%Y-%m-%d %H:%M:%S %z')"
echo "User:     $(id -un) (uid=$(id -u))"
echo "Host:     $(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || echo unknown)"
echo "Kernel:   $(uname -r)"
if command -v systemd-detect-virt >/dev/null 2>&1; then
    echo "Virt:     $(systemd-detect-virt 2>/dev/null || echo none)"
fi
echo "DISPLAY:  ${DISPLAY:-<not set>}"
echo "SHELL:    ${SHELL:-<not set>}"
echo "Repo:     $DOTFILES_DIR"

section "Official Packages (packages/pacman.txt)"
pacman_file="$DOTFILES_DIR/packages/pacman.txt"
if ! command -v pacman >/dev/null 2>&1; then
    fail "pacman command not found"
elif [ ! -f "$pacman_file" ]; then
    fail "Missing $pacman_file"
else
    installed_pkgs="$(pacman -Q 2>/dev/null || true)"
    mapfile -t expected_pkgs < <(sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' "$pacman_file")

    pkg_total="${#expected_pkgs[@]}"
    pkg_ok=0
    pkg_missing=()

    for pkg in "${expected_pkgs[@]}"; do
        ver="$(printf '%s\n' "$installed_pkgs" | awk -v p="$pkg" '$1 == p { print $2; exit }')"
        if [ -n "$ver" ]; then
            ok "$pkg ($ver)"
            pkg_ok=$((pkg_ok + 1))
        else
            fail "$pkg (NOT INSTALLED)"
            pkg_missing+=("$pkg")
        fi
    done

    info "Summary: $pkg_ok / $pkg_total installed, ${#pkg_missing[@]} missing"
    if [ "${#pkg_missing[@]}" -gt 0 ]; then
        echo "  Reinstall missing with:"
        echo "  sudo pacman -S --needed ${pkg_missing[*]}"
    fi
fi

section "AUR Packages (packages/aur.txt)"
aur_file="$DOTFILES_DIR/packages/aur.txt"
if [ -f "$aur_file" ]; then
    mapfile -t aur_pkgs < <(sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' "$aur_file")
    if [ "${#aur_pkgs[@]}" -eq 0 ]; then
        info "No required AUR packages configured"
    else
        installed_pkgs="${installed_pkgs:-$(pacman -Q 2>/dev/null || true)}"
        for pkg in "${aur_pkgs[@]}"; do
            ver="$(printf '%s\n' "$installed_pkgs" | awk -v p="$pkg" '$1 == p { print $2; exit }')"
            if [ -n "$ver" ]; then
                ok "$pkg ($ver)"
            else
                warn "$pkg (optional AUR package not installed)"
            fi
        done
    fi
fi

section "Config Symlinks & Files"
if [ -d "$DOTFILES_DIR/.config" ]; then
    shopt -s nullglob
    for src in "$DOTFILES_DIR/.config"/*; do
        name="$(basename "$src")"
        dst="$CONFIG_DIR/$name"
        if [ -L "$dst" ] && [ "$(readlink -f "$dst" 2>/dev/null)" = "$(readlink -f "$src" 2>/dev/null)" ]; then
            ok "~/.config/$name -> $src"
        elif [ -e "$dst" ] || [ -L "$dst" ]; then
            warn "~/.config/$name exists but is NOT linked to repo"
        else
            fail "~/.config/$name missing"
        fi
    done
    shopt -u nullglob
fi

if [ -L "$CONFIG_DIR/neofetch" ] && [ ! -e "$CONFIG_DIR/neofetch" ]; then
    warn "~/.config/neofetch is a dangling symlink (re-run ./install.sh --configs to clean it)"
fi

if [ -f "$HOME/.xinitrc" ]; then
    if [ -x "$HOME/.xinitrc" ]; then
        ok "~/.xinitrc exists and is executable"
    else
        warn "~/.xinitrc exists but is not executable"
    fi
    if grep -qF "SXHKD_SHELL=/bin/sh" "$HOME/.xinitrc" && grep -qE '^\s*exec\s+bspwm' "$HOME/.xinitrc"; then
        ok "~/.xinitrc exports SXHKD_SHELL=/bin/sh and executes bspwm"
    else
        warn "~/.xinitrc may be outdated (re-run ./install.sh --configs)"
    fi
else
    fail "~/.xinitrc missing"
fi

if [ -f "$CONFIG_DIR/bspwm-monitors.conf" ]; then
    ok "~/.config/bspwm-monitors.conf present"
    sed 's/^/    /' "$CONFIG_DIR/bspwm-monitors.conf"
else
    warn "~/.config/bspwm-monitors.conf not found (run ./install.sh --configs to detect monitors)"
fi

section "Themes & Optional Helpers"
if [ -d "$HOME/.themes/catppuccin-mocha-red-standard+default" ]; then
    ok "GTK theme installed in ~/.themes"
else
    fail "GTK theme missing in ~/.themes"
fi

if [ -d "$HOME/.icons/Zafiro-Nord-Dark-Black" ]; then
    ok "Icon theme installed in ~/.icons"
else
    fail "Icon theme missing in ~/.icons"
fi

if [ -x "$HOME/.local/bin/bt_connect.sh" ]; then
    ok "Optional bt_connect.sh installed in ~/.local/bin"
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ok "~/.local/bin is in PATH" ;;
        *) warn "~/.local/bin is NOT in PATH (needed only for bt_connect.sh)" ;;
    esac
else
    info "Optional bt_connect.sh not installed (only added with --bluetooth)"
fi

section "Script Permissions"
for script in \
    "$CONFIG_DIR/bspwm/bspwmrc" \
    "$CONFIG_DIR/rofi/launchers/type-6/launcher.sh" \
    "$CONFIG_DIR/rofi/powermenu/type-2/powermenu.sh" \
    "$CONFIG_DIR/rofi/applets/bin/brightness.sh"
do
    if [ -x "$script" ]; then
        ok "Executable: $script"
    else
        fail "Not executable or missing: $script"
    fi
done

section "Systemd Services"
if command -v systemctl >/dev/null 2>&1; then
    for svc in bluetooth.service NetworkManager.service; do
        enabled="$(systemctl is-enabled "$svc" 2>/dev/null | head -n1 || true)"
        active="$(systemctl is-active "$svc" 2>/dev/null | head -n1 || true)"
        enabled="${enabled:-disabled}"
        active="${active:-inactive}"
        if [ "$enabled" = "enabled" ] && [ "$active" = "active" ]; then
            ok "$svc ($enabled, $active)"
        elif [ "$svc" = "bluetooth.service" ] && [ "$enabled" = "enabled" ] && [ ! -d /sys/class/bluetooth ]; then
            info "$svc (enabled, inactive: no Bluetooth adapter detected)"
        elif [ "$svc" = "NetworkManager.service" ] && [ "$enabled" != "enabled" ]; then
            alt_net=""
            for alt in systemd-networkd.service dhcpcd.service iwd.service; do
                if systemctl is-active --quiet "$alt" 2>/dev/null || systemctl is-enabled --quiet "$alt" 2>/dev/null; then
                    alt_net="$alt"
                    break
                fi
            done
            if [ -n "$alt_net" ]; then
                info "$svc ($enabled, $active; network managed by $alt_net)"
            else
                warn "$svc ($enabled, $active)"
            fi
        else
            warn "$svc ($enabled, $active)"
        fi
    done
else
    warn "systemctl not available"
fi

section "Monitors & EDID (/sys/class/drm)"
drm_found=0
shopt -s nullglob
for status_file in /sys/class/drm/card*-*/status; do
    status="$(tr -d '[:space:]' < "$status_file" 2>/dev/null || true)"
    [ "$status" = "connected" ] || continue
    drm_found=1
    drm_dir="$(dirname "$status_file")"
    conn="$(basename "$drm_dir")"
    conn="${conn#card*-}"
    edid_bytes="$(wc -c < "$drm_dir/edid" 2>/dev/null || echo 0)"
    modes="$(head -n3 "$drm_dir/modes" 2>/dev/null | paste -sd ', ' - || true)"
    if [ -n "$modes" ]; then
        ok "$conn: connected | EDID=${edid_bytes}B | modes: $modes"
    else
        warn "$conn: connected | EDID=${edid_bytes}B | NO modes reported"
    fi
done
shopt -u nullglob
if [ "$drm_found" -eq 0 ]; then
    warn "No connected DRM outputs found under /sys/class/drm"
fi

if [ -n "${DISPLAY:-}" ] && command -v xrandr >/dev/null 2>&1; then
    section "Active X11 Session"
    xrandr --query 2>/dev/null | grep -E "connected|\*" | sed 's/^/    /' || true
    for proc in bspwm sxhkd polybar dunst picom; do
        if pgrep -x "$proc" >/dev/null 2>&1; then
            ok "Process running: $proc"
        else
            info "Process not running: $proc"
        fi
    done
fi

section "Result"
echo "Errors: $ERRORS | Warnings: $WARNINGS"
if [ "$WRITE_FILE" -eq 1 ]; then
    info "Report saved to: $REPORT_FILE"
fi

if [ "$ERRORS" -gt 0 ]; then
    return 1
fi
return 0
}

if [ "$WRITE_FILE" -eq 1 ]; then
    mkdir -p "$(dirname "$REPORT_FILE")"
    tmp_report="${REPORT_FILE}.tmp"
    run_checks | tee "$tmp_report"
    rc="${PIPESTATUS[0]}"
    sed -E 's/\x1B\[[0-9;]*[mK]//g' "$tmp_report" > "$REPORT_FILE"
    rm -f "$tmp_report"
    exit "$rc"
else
    run_checks
fi
