#!/usr/bin/env bash
# Dotfiles setup: Neovim (LazyVim) + herdr.
#
#   Fresh machine (one line):
#     curl -fsSL https://raw.githubusercontent.com/jonathassardinha/kickstart.nvim/master/install.sh | bash
#
#   From a clone:
#     ./install.sh [options]
#
# Options:
#   --no-deps      skip Homebrew packages (only link configs)
#   --no-claude    skip Claude Code, the ACP bridge and the herdr Claude integration
#   --no-plugins   skip the headless Neovim plugin install
#   --dry-run      print what would happen, change nothing
#   -h, --help     show this help
#
# Env:
#   DOTFILES_DIR   where to clone the repo (default: ~/.dotfiles)
#   DOTFILES_REPO  repo URL (default: this repo)
#   DOTFILES_REF   branch to clone (default: master)
#
# Safe to re-run. Anything already at a target path is moved to <path>.bak.<timestamp>.

set -euo pipefail

REPO="${DOTFILES_REPO:-https://github.com/jonathassardinha/kickstart.nvim.git}"
REF="${DOTFILES_REF:-master}"
DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"

DEPS=1 CLAUDE=1 PLUGINS=1 DRY=0
for arg in "$@"; do
  case "$arg" in
    --no-deps) DEPS=0 ;;
    --no-claude) CLAUDE=0 ;;
    --no-plugins) PLUGINS=0 ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg (see --help)" >&2; exit 1 ;;
  esac
done

# ---------- output helpers ----------
if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' D=$'\e[2m' N=$'\e[0m'; else B='' G='' Y='' R='' D='' N=''; fi
step() { printf '\n%s==>%s %s%s%s\n' "$G" "$N" "$B" "$*" "$N"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '    %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
run()  { if [ "$DRY" = 1 ]; then printf '    %s$ %s%s\n' "$D" "$*" "$N"; else "$@"; fi; }
has()  { command -v "$1" >/dev/null 2>&1; }

OS="$(uname -s)"
case "$OS" in Darwin|Linux) ;; *) die "unsupported OS: $OS" ;; esac

# ---------- 1. Homebrew + packages ----------
load_brew() {
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew "$HOME/.homebrew/bin/brew" /home/linuxbrew/.linuxbrew/bin/brew; do
    [ -x "$b" ] && { eval "$("$b" shellenv)"; return 0; }
  done
  return 1
}

if [ "$DEPS" = 1 ]; then
  step "Homebrew"
  if has brew || load_brew; then
    info "found $(command -v brew)"
  else
    info "installing Homebrew"
    run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    [ "$DRY" = 1 ] || load_brew || die "Homebrew installed but not found on PATH"
  fi

  step "Packages"
  formulas=(git neovim ripgrep fd lazygit tree-sitter-cli jq herdr)
  for f in "${formulas[@]}"; do
    if brew list --formula "$f" >/dev/null 2>&1; then info "$f ${D}(installed)${N}"
    else info "$f"; run brew install "$f"; fi
  done
  if [ "$OS" = Darwin ]; then
    font="font-jetbrains-mono-nerd-font"
    if brew list --cask "$font" >/dev/null 2>&1; then info "$font ${D}(installed)${N}"
    else info "$font"; run brew install --cask "$font"; fi
  fi
fi

has git || die "git is required (run without --no-deps, or install it)"

# ---------- 2. Get the repo ----------
step "Dotfiles repo"
SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
if [ -n "$SCRIPT_DIR" ] && [ -d "$SCRIPT_DIR/nvim" ] && [ -d "$SCRIPT_DIR/herdr" ]; then
  DIR="$SCRIPT_DIR"
  info "using this checkout: $DIR"
elif [ -d "$DIR/.git" ]; then
  info "updating $DIR"
  run git -C "$DIR" pull --ff-only || warn "could not fast-forward; using the current checkout"
else
  info "cloning into $DIR"
  run git clone --branch "$REF" "$REPO" "$DIR"
fi

# ---------- 3. Link configs ----------
link() { # link <source in repo> <target>
  local src="$DIR/$1" dst="$2"
  [ "$DRY" = 1 ] || [ -e "$src" ] || die "missing in repo: $1"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    info "$dst ${D}(already linked)${N}"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    warn "backing up $dst -> $dst.bak.$STAMP"
    run mv "$dst" "$dst.bak.$STAMP"
  fi
  run mkdir -p "$(dirname "$dst")"
  run ln -s "$src" "$dst"
  info "$dst -> $src"
}

step "Linking configs"
link nvim                "$CONFIG/nvim"
# herdr keeps sockets, logs and sessions in ~/.config/herdr, so link only the config pieces
link herdr/config.toml   "$CONFIG/herdr/config.toml"
link herdr/scripts       "$CONFIG/herdr/scripts"

# ---------- 4. Claude Code ----------
if [ "$CLAUDE" = 1 ]; then
  step "Claude Code"
  if has claude; then info "claude ${D}(installed)${N}"
  else run bash -c "curl -fsSL https://claude.ai/install.sh | bash"; export PATH="$HOME/.local/bin:$PATH"; fi

  if has npm; then
    if npm ls -g @agentclientprotocol/claude-agent-acp >/dev/null 2>&1; then info "claude-agent-acp ${D}(installed)${N}"
    else run npm i -g @agentclientprotocol/claude-agent-acp; fi
  else
    warn "npm not found; skipping the ACP bridge (npm i -g @agentclientprotocol/claude-agent-acp)"
  fi

  if has herdr; then run herdr integration install claude || warn "herdr integration install claude failed"
  else warn "herdr not found; later run: herdr integration install claude"; fi
fi

# ---------- 5. Neovim plugins ----------
if [ "$PLUGINS" = 1 ] && has nvim; then
  step "Neovim plugins (pinned to lazy-lock.json)"
  run nvim --headless "+Lazy! restore" +qa || warn "plugin install failed; open nvim and run :Lazy"
fi

# ---------- done ----------
step "Done"
cat <<EOF
    Next:
      - Pick "JetBrainsMono Nerd Font" in your terminal (Ghostty / WezTerm / kitty / iTerm2).
      - Run ${B}claude${N} once to log in, then /exit.
      - Open ${B}nvim${N} and run :checkhealth.
      - Start ${B}herdr${N}. Your keys: ctrl+b then option+c (dev tabs), option+r (running commands).

    Configs live in $DIR. Edit them there, then commit and push.
EOF
