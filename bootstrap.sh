#!/usr/bin/env bash
#
# bootstrap.sh — set up this Neovim config on a fresh machine.
#
# This script lives INSIDE the config repo, so the whole workflow is:
#
#     git clone <your-repo> ~/.config/nvim
#     cd ~/.config/nvim && ./bootstrap.sh
#
# (You can also clone the repo anywhere else and run ./bootstrap.sh — it will
#  symlink the bundled config into ~/.config/nvim for you.)
#
# What it does:
#   1. Installs the external tools the config needs (git, ripgrep, fd, node, gcc).
#   2. Installs Neovim 0.11+ (distro packages are often too old, so we grab the
#      official release on Linux; Homebrew is current on macOS).
#   3. Puts this config at ~/.config/nvim (backing up any existing one).
#   4. Headlessly installs all plugins + language servers so the first real
#      launch is instant.
#
set -euo pipefail

# ---- locate this repo -------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
NVIM_DIR="${HOME}/.config/nvim"
NVIM_MIN="0.11"

log()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

# Where the actual config (init.lua) lives inside the repo: either the repo root
# itself, or a nvim/ subdirectory if you organise it that way.
if   [ -f "$SCRIPT_DIR/init.lua" ];      then CONFIG_SRC="$SCRIPT_DIR"
elif [ -f "$SCRIPT_DIR/nvim/init.lua" ]; then CONFIG_SRC="$SCRIPT_DIR/nvim"
else die "Could not find init.lua next to bootstrap.sh — is this the config repo?"
fi

# ---- detect package manager -------------------------------------------------
OS="$(uname -s)"
if [ "$OS" = "Darwin" ]; then
  PM="brew"
elif command -v apt-get >/dev/null 2>&1; then
  PM="apt"
elif command -v dnf >/dev/null 2>&1; then
  PM="dnf"
elif command -v pacman >/dev/null 2>&1; then
  PM="pacman"
else
  die "No supported package manager found (need brew, apt, dnf, or pacman)."
fi
log "Package manager: $PM"

SUDO=""
[ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1 && SUDO="sudo"

# ---- install CLI dependencies ----------------------------------------------
install_deps() {
  log "Installing dependencies (git, ripgrep, fd, node, build tools)…"
  case "$PM" in
    apt)
      $SUDO apt-get update -y
      $SUDO apt-get install -y git curl ripgrep fd-find nodejs npm build-essential unzip
      # Debian/Ubuntu ship fd as 'fdfind'; give it the name the config expects.
      if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
        mkdir -p "$HOME/.local/bin"
        ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
      fi
      ;;
    dnf)
      $SUDO dnf install -y git curl ripgrep fd-find nodejs npm gcc gcc-c++ make unzip
      ;;
    pacman)
      $SUDO pacman -Sy --needed --noconfirm git curl ripgrep fd nodejs npm base-devel unzip
      ;;
    brew)
      brew install git curl ripgrep fd node
      ;;
  esac
}

# ---- install / verify neovim ------------------------------------------------
nvim_ok() {
  command -v nvim >/dev/null 2>&1 || return 1
  nvim --version | head -1 | grep -qE "v($NVIM_MIN|0\.1[2-9]|[1-9])"
}

install_neovim() {
  if nvim_ok; then
    log "Neovim already >= $NVIM_MIN ($(nvim --version | head -1))"
    return
  fi
  log "Installing Neovim >= $NVIM_MIN…"
  if [ "$PM" = "brew" ]; then
    brew install neovim
    return
  fi
  local arch tarball url tmp
  case "$(uname -m)" in
    x86_64|amd64)  arch="x86_64" ;;
    aarch64|arm64) arch="arm64" ;;
    *) die "Unsupported CPU arch $(uname -m) for the Neovim release tarball." ;;
  esac
  tarball="nvim-linux-${arch}.tar.gz"
  url="https://github.com/neovim/neovim/releases/latest/download/${tarball}"
  tmp="$(mktemp -d)"
  log "Downloading $url"
  curl -fL "$url" -o "$tmp/$tarball" || die "Neovim download failed."
  $SUDO tar -C /opt -xzf "$tmp/$tarball"
  $SUDO ln -sf "/opt/nvim-linux-${arch}/bin/nvim" /usr/local/bin/nvim
  rm -rf "$tmp"
  nvim_ok || die "Neovim install did not produce a working binary."
  log "Installed $(nvim --version | head -1)"
}

# ---- put the config in place ------------------------------------------------
link_config() {
  # Already living at ~/.config/nvim (e.g. cloned straight there)? Nothing to do.
  if [ "$CONFIG_SRC" = "$NVIM_DIR" ] || \
     { [ -L "$NVIM_DIR" ] && [ "$(readlink -f "$NVIM_DIR")" = "$CONFIG_SRC" ]; }; then
    log "Config already in place at $NVIM_DIR"
    return
  fi
  if [ -e "$NVIM_DIR" ] || [ -L "$NVIM_DIR" ]; then
    local backup="${NVIM_DIR}.bak.$(date +%s)"
    warn "Backing up existing $NVIM_DIR -> $backup"
    mv "$NVIM_DIR" "$backup"
  fi
  mkdir -p "$(dirname "$NVIM_DIR")"
  log "Linking $CONFIG_SRC -> $NVIM_DIR"
  ln -s "$CONFIG_SRC" "$NVIM_DIR"
}

# ---- prime plugins + language servers --------------------------------------
prime_nvim() {
  log "Installing plugins (lazy.nvim)…"
  nvim --headless "+Lazy! sync" +qa || warn "Plugin sync reported an issue; open :Lazy to check."
  log "Installing language servers (mason)… this needs network and may take a minute."
  nvim --headless \
    "+MasonInstall lua-language-server typescript-language-server pyright html-lsp css-lsp json-lsp" \
    +qa || warn "Some servers may still be installing; check :Mason."
}

main() {
  install_deps
  install_neovim
  link_config
  prime_nvim
  log "Done. Launch it with:  nvim"
}

main "$@"
