#!/usr/bin/env bash
#
# Dotfilesv2 updater
# Fetches and updates the local repository to the latest commit on origin.
#
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC} $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}   $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

usage() {
    cat <<EOF
Dotfilesv2 updater

Usage: $0 [OPTION]...

Options:
    --apply       Also run './install.sh --configs' after updating
    --full        Also run './install.sh --full' after updating
    --reset       Discard local changes to tracked files and reset to origin
    --help, -h    Show this help
EOF
}

require_user() {
    if [ "$(id -u)" -eq 0 ]; then
        log_error "Do not run this updater as root. Run it as your normal user."
        exit 1
    fi
}

refresh_permissions() {
    chmod +x "$DOTFILES_DIR"/*.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/bin/"*.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/.config/bspwm/bspwmrc" 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/.config/polybar/scripts/"*.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/.config/rofi/applets/bin/"*.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/.config/rofi/launchers/type-"*/launcher.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/.config/rofi/powermenu/type-"*/powermenu.sh 2>/dev/null || true
}

main() {
    require_user

    local do_apply=0
    local do_full=0
    local do_reset=0

    while [ "$#" -gt 0 ]; do
        case "$1" in
            --apply)
                do_apply=1
                ;;
            --full)
                do_full=1
                ;;
            --reset)
                do_reset=1
                ;;
            --help|-h)
                usage
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
        shift
    done

    if ! command -v git >/dev/null 2>&1; then
        log_error "git is not installed."
        exit 1
    fi

    if [ ! -d "$DOTFILES_DIR/.git" ]; then
        log_error "$DOTFILES_DIR is not a git repository."
        exit 1
    fi

    local branch old_rev new_rev
    branch="$(git -C "$DOTFILES_DIR" symbolic-ref --short HEAD 2>/dev/null || echo main)"
    old_rev="$(git -C "$DOTFILES_DIR" rev-parse HEAD)"

    log_info "Current commit: $(git -C "$DOTFILES_DIR" log -1 --oneline "$old_rev")"
    log_info "Fetching latest commits from origin/$branch..."
    git -C "$DOTFILES_DIR" fetch --prune origin

    if ! git -C "$DOTFILES_DIR" rev-parse --verify "origin/$branch" >/dev/null 2>&1; then
        log_error "Remote branch origin/$branch not found."
        exit 1
    fi

    new_rev="$(git -C "$DOTFILES_DIR" rev-parse "origin/$branch")"

    if [ "$old_rev" = "$new_rev" ] && [ "$do_reset" -eq 0 ]; then
        log_ok "Repository is already up to date ($(git -C "$DOTFILES_DIR" rev-parse --short HEAD))."
    else
        if [ "$do_reset" -eq 1 ]; then
            log_warn "Resetting tracked files to origin/$branch..."
            git -C "$DOTFILES_DIR" reset --hard "origin/$branch"
        else
            if ! git -C "$DOTFILES_DIR" merge --ff-only "origin/$branch"; then
                log_error "Could not fast-forward because of local changes or diverged history."
                log_info "Run '$0 --reset' to discard local tracked changes and match origin/$branch."
                exit 1
            fi
        fi

        log_ok "Updated to commit: $(git -C "$DOTFILES_DIR" log -1 --oneline HEAD)"
        if [ "$old_rev" != "$(git -C "$DOTFILES_DIR" rev-parse HEAD)" ]; then
            echo
            log_info "Changes pulled:"
            git -C "$DOTFILES_DIR" log --oneline "${old_rev}..HEAD" | sed 's/^/  /'
        fi
    fi

    refresh_permissions

    if [ "$do_full" -eq 1 ]; then
        echo
        "$DOTFILES_DIR/install.sh" --full
    elif [ "$do_apply" -eq 1 ]; then
        echo
        "$DOTFILES_DIR/install.sh" --configs
    elif [ "$old_rev" != "$(git -C "$DOTFILES_DIR" rev-parse HEAD)" ]; then
        if git -C "$DOTFILES_DIR" diff --name-only "${old_rev}..HEAD" | grep -qE '^(packages/|themes/|install\.sh)'; then
            echo
            log_info "Packages, themes, or installer changed. Run './install.sh --full' (or '--packages') to apply them."
        fi
    fi
}

main "$@"
