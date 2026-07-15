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
#   4. Installs a Nerd Font (JetBrainsMono) so the file-tree / statusline icons
#      render as glyphs instead of boxes. On WSL the glyphs are drawn by the
#      Windows terminal, so the font is installed on the Windows side — and if
#      you use Windows Terminal, it's also selected as your font automatically
#      (other terminals: set the font to "JetBrainsMono Nerd Font" once).
#   5. Headlessly installs all plugins + language servers so the first real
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
      $SUDO apt-get install -y git curl ripgrep fd-find build-essential unzip
      # Node is handled separately: on machines with the NodeSource repo, its
      # 'nodejs' package bundles npm and Conflicts: with Ubuntu's 'npm', so
      # asking apt for both at once is unresolvable. Install nodejs only if
      # node is missing, and npm only if nodejs didn't already provide it.
      if ! command -v node >/dev/null 2>&1; then
        $SUDO apt-get install -y nodejs
      fi
      if ! command -v npm >/dev/null 2>&1; then
        $SUDO apt-get install -y npm
      fi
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

# ---- install a Nerd Font (for tree / statusline icons) ----------------------
# nvim-tree's icons are Nerd Font glyphs; without the font they show as boxes.
# To use a different Nerd Font, change these two lines: NERD_FONT_ZIP is the
# release asset from github.com/ryanoasis/nerd-fonts/releases, and
# NERD_FONT_FAMILY is the installed family name (Nerd Fonts abbreviates long
# names — e.g. "Fantasque Sans Mono" becomes "FantasqueSansM Nerd Font";
# verify with `fc-scan --format '%{family}\n' <file>.ttf`).
NERD_FONT_FAMILY="FantasqueSansM Nerd Font"
NERD_FONT_ZIP="FantasqueSansMono.zip"
NERD_FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${NERD_FONT_ZIP}"

# On WSL the terminal (Windows-side) draws the glyphs, so the font must live on
# Windows, not in the Linux filesystem. Register it per-user via PowerShell — no
# admin required. The .ttf files are copied into %LOCALAPPDATA%\...\Fonts.
install_font_windows() {
  local src_lin="$1" src_win ps1 ps1_win
  src_win="$(wslpath -w "$src_lin")"
  ps1="$src_lin/install-font.ps1"
  cat > "$ps1" <<'PS1'
param([string]$Src)
$dst = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
Get-ChildItem -Path $Src -Filter *.ttf | ForEach-Object {
  Copy-Item $_.FullName -Destination $dst -Force
  New-ItemProperty -Path $key -Name ($_.BaseName + ' (TrueType)') `
    -Value (Join-Path $dst $_.Name) -PropertyType String -Force | Out-Null
}
PS1
  ps1_win="$(wslpath -w "$ps1")"
  if powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1_win" "$src_win" >/dev/null 2>&1; then
    # The terminal-font step is handled by configure_windows_terminal_font (WT),
    # which runs right after this and prints the manual fallback if needed.
    log "Nerd Font installed on Windows (per-user)."
  else
    warn "Automatic Windows font install failed. Install the .ttf files by hand from: $src_win"
  fi
}

# On WSL, also point Windows Terminal at the font so there is NO manual step: it
# hot-reloads settings.json, so the change applies live. Sets the default font
# unconditionally, overwriting any font already configured there (the previous
# settings.json is kept next to it as settings.json.bak). Per-profile fonts
# still win over the default, so profiles with their own font keep it.
configure_windows_terminal_font() {
  local ps1 ps1_win out
  ps1="$(mktemp -d)/wt-font.ps1"
  cat > "$ps1" <<'PS1'
param([string]$Face)
$candidates = @(
  (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
  (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
  (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
)
$path = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $path) { Write-Output 'NO_WT'; exit 0 }
try {
  $json = Get-Content -Raw -LiteralPath $path | ConvertFrom-Json
} catch { Write-Output 'PARSE_FAIL'; exit 0 }
if (-not $json.profiles -or $json.profiles -is [System.Array]) { Write-Output 'PARSE_FAIL'; exit 0 }
if (-not $json.profiles.PSObject.Properties['defaults'] -or -not $json.profiles.defaults) {
  $json.profiles | Add-Member -NotePropertyName defaults -NotePropertyValue ([pscustomobject]@{}) -Force
}
if ($json.profiles.defaults.PSObject.Properties['font'] -and $json.profiles.defaults.font) {
  $json.profiles.defaults.font | Add-Member -NotePropertyName face -NotePropertyValue $Face -Force
} else {
  $json.profiles.defaults | Add-Member -NotePropertyName font `
    -NotePropertyValue ([pscustomobject]@{ face = $Face }) -Force
}
Copy-Item -LiteralPath $path -Destination ($path + '.bak') -Force
$json | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path -Encoding UTF8
Write-Output 'PATCHED'
PS1
  ps1_win="$(wslpath -w "$ps1")"
  out="$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1_win" "$NERD_FONT_FAMILY" 2>/dev/null | tr -d '\r' | tail -1)"
  rm -f "$ps1"; rmdir "$(dirname "$ps1")" 2>/dev/null || true
  case "$out" in
    PATCHED) log "Windows Terminal default font set to \"$NERD_FONT_FAMILY\" (applies live; previous settings saved as settings.json.bak)." ;;
    NO_WT)   warn "Windows Terminal not found. Set your terminal font to \"$NERD_FONT_FAMILY\" manually." ;;
    *)       warn "Could not update Windows Terminal settings. Set the font to \"$NERD_FONT_FAMILY\" manually (Settings → profile → Appearance → Font face)." ;;
  esac
}

install_nerd_font() {
  # Already installed? Match the exact family so switching fonts re-installs.
  # (fc-list is Linux/macOS only; on WSL it can't see Windows fonts, so the WSL
  #  branch below always runs — that's fine, it's idempotent.)
  if command -v fc-list >/dev/null 2>&1 && fc-list | grep -qiF "$NERD_FONT_FAMILY"; then
    log "$NERD_FONT_FAMILY already installed; skipping."
    return
  fi
  log "Installing Nerd Font ($NERD_FONT_FAMILY) for tree/statusline icons…"
  local tmp zip
  tmp="$(mktemp -d)"
  zip="$tmp/nerdfont.zip"
  if ! curl -fsSL "$NERD_FONT_URL" -o "$zip"; then
    warn "Could not download the Nerd Font; icons may render as boxes. Skipping."
    rm -rf "$tmp"; return
  fi
  if ! unzip -qo "$zip" -d "$tmp/ttf" >/dev/null 2>&1; then
    warn "Could not unzip the Nerd Font; skipping."
    rm -rf "$tmp"; return
  fi

  if grep -qi microsoft /proc/version 2>/dev/null && command -v powershell.exe >/dev/null 2>&1; then
    install_font_windows "$tmp/ttf"
    configure_windows_terminal_font
  elif [ "$OS" = "Darwin" ]; then
    mkdir -p "$HOME/Library/Fonts"
    cp "$tmp/ttf"/*.ttf "$HOME/Library/Fonts/" 2>/dev/null || true
    log "Font installed to ~/Library/Fonts."
    warn "Last step (once): set your terminal font to \"$NERD_FONT_FAMILY\"."
  else
    mkdir -p "$HOME/.local/share/fonts"
    cp "$tmp/ttf"/*.ttf "$HOME/.local/share/fonts/" 2>/dev/null || true
    command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
    log "Font installed to ~/.local/share/fonts."
    warn "Last step (once): set your terminal font to \"$NERD_FONT_FAMILY\"."
  fi
  rm -rf "$tmp"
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
  install_nerd_font
  prime_nvim
  log "Done. Launch it with:  nvim"
}

main "$@"
