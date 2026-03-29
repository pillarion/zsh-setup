#!/usr/bin/env bash
set -euo pipefail

# ══════════════════════════════════════════════════════════════════
# ZSH ENVIRONMENT SETUP — Interactive Installer
# ══════════════════════════════════════════════════════════════════

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="$SCRIPT_DIR/templates"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

ok()   { echo -e "  ${GREEN}✓${NC} $1"; }
fail() { echo -e "  ${RED}✗${NC} $1"; }
warn() { echo -e "  ${YELLOW}!${NC} $1"; }
info() { echo -e "  ${CYAN}→${NC} $1"; }
header() { echo -e "\n${BOLD}$1${NC}"; }

# ──────────────────────────────────────────────────────────────────
# Dependency registry: binary|brew_package|description
# ──────────────────────────────────────────────────────────────────

DEPS_BASE=(
  "zsh|zsh|Shell — the foundation of this entire config"
  "git|git|Version control — required for oh-my-zsh and plugins"
  "fzf|fzf|Fuzzy finder — interactive search for files, history, directories"
  "bat|bat|cat replacement with syntax highlighting and line numbers"
  "rg|ripgrep|Fast content search across files (grep replacement)"
  "fd|fd|Fast file finder (find replacement)"
  "eza|eza|Modern ls replacement with icons and tree view"
  "zoxide|zoxide|Smart directory navigation — remembers your most-used paths"
  "starship|starship|Customizable cross-shell prompt"
)

DEPS_TUI=(
  "lazygit|lazygit|TUI for Git — commits, branches, diffs in terminal"
  "lazydocker|lazydocker|TUI for Docker — containers, logs, stats in terminal"
  "yazi|yazi|Terminal file manager with file preview and cd-on-exit"
)

DEPS_TMUX=(
  "tmux|tmux|Terminal multiplexer — multiple windows in one terminal"
  "sesh|sesh|Tmux session manager with fzf integration"
)

DEPS_DEVOPS=(
  "kubectl|kubernetes-cli|CLI for managing Kubernetes clusters"
  "docker|docker|CLI for managing containers"
  "helm|helm|Package manager for Kubernetes"
  "terraform_or_tofu||Infrastructure as Code — Terraform or OpenTofu (choose below)"
  "vagrant|hashicorp/tap/hashicorp-vagrant|Virtual machine management"
)

EDITORS=(
  "nvim|neovim|Modern Vim fork with Lua plugin ecosystem"
  "vim|vim|Classic text editor"
  "code|visual-studio-code|VS Code — graphical editor (cask)"
  "nano|nano|Simple terminal text editor"
)

BAT_THEMES=(
  "Catppuccin Mocha"
  "Catppuccin Frappe"
  "Catppuccin Macchiato"
  "Catppuccin Latte"
  "default"
)

# ──────────────────────────────────────────────────────────────────
# Utility functions
# ──────────────────────────────────────────────────────────────────

check_binary() { command -v "$1" &>/dev/null; }

check_deps() {
  local arr_name=$1
  eval 'local entries=("${'"$arr_name"'[@]}")'
  local missing=()
  local missing_brew=()

  for entry in "${entries[@]}"; do
    IFS='|' read -r bin brew desc <<< "$entry"
    # Skip special placeholder entries (handled separately)
    [[ "$bin" == "terraform_or_tofu" ]] && continue
    if check_binary "$bin"; then
      ok "$bin — $desc"
    else
      fail "$bin — $desc"
      missing+=("$bin")
      missing_brew+=("$brew")
    fi
  done

  MISSING_BINS=("${missing[@]+"${missing[@]}"}")
  MISSING_BREW=("${missing_brew[@]+"${missing_brew[@]}"}")
}

offer_install() {
  if [[ ${#MISSING_BREW[@]} -eq 0 ]]; then
    return 0
  fi

  echo ""
  warn "Missing packages: ${MISSING_BINS[*]}"

  if check_binary brew; then
    local brew_cmd="brew install ${MISSING_BREW[*]}"
    info "Install command: $brew_cmd"
    read -rp "  Install now? [y/N] " answer
    if [[ "$answer" =~ ^[Yy]$ ]]; then
      brew install "${MISSING_BREW[@]}"
      ok "Installed successfully"
    else
      warn "Skipped — some features may not work without these packages"
    fi
  else
    warn "Homebrew not found. Install packages manually:"
    for i in "${!MISSING_BINS[@]}"; do
      echo "    ${MISSING_BINS[$i]} (brew: ${MISSING_BREW[$i]})"
    done
  fi
}

# Returns selected index via stdout (not return code — safe with set -e)
ask_choice() {
  local prompt="$1"
  shift
  local options=("$@")

  echo "" >&2
  echo -e "${BOLD}$prompt${NC}" >&2
  for i in "${!options[@]}"; do
    echo "  $((i+1))) ${options[$i]}" >&2
  done

  local max=${#options[@]}
  while true; do
    read -rp "  Choice [1-$max]: " choice
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= max )); then
      echo $((choice - 1))
      return 0
    fi
    echo "  Enter a number from 1 to $max" >&2
  done
}

ask_yn() {
  local prompt="$1"
  local default="${2:-n}"
  local hint="y/N"
  [[ "$default" == "y" ]] && hint="Y/n"

  read -rp "  $prompt [$hint]: " answer
  answer="${answer:-$default}"
  [[ "$answer" =~ ^[Yy]$ ]]
}

ask_multi() {
  local prompt="$1"
  shift
  local options=("$@")

  echo ""
  echo -e "${BOLD}$prompt${NC}"
  echo "  Enter numbers separated by space (e.g. 1 3 4), or 'all', or 'none':"
  for i in "${!options[@]}"; do
    echo "  $((i+1))) ${options[$i]}"
  done

  read -rp "  Choice: " answer
  MULTI_RESULT=()

  if [[ "$answer" == "all" ]]; then
    MULTI_RESULT=("${options[@]}")
    return
  fi
  if [[ "$answer" == "none" || -z "$answer" ]]; then
    return
  fi

  for num in $answer; do
    if [[ "$num" =~ ^[0-9]+$ ]] && (( num >= 1 && num <= ${#options[@]} )); then
      MULTI_RESULT+=("${options[$((num-1))]}")
    fi
  done
}

# ══════════════════════════════════════════════════════════════════
# MAIN
# ══════════════════════════════════════════════════════════════════

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║         ZSH Environment Setup Installer              ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════════════════╝${NC}"
echo ""
echo "  This script will configure:"
echo "    • .zshrc with oh-my-zsh, fzf, bat, ripgrep, eza, zoxide"
echo "    • starship.toml prompt with 3-line layout"
echo "    • Optional: TUI tools, tmux+sesh, DevOps tools, language modules"
echo ""

# ──────────────────────────────────────────────────────────────────
# Step 1: Check OS & package manager
# ──────────────────────────────────────────────────────────────────

header "Step 1: System check"

OS="unknown"
if [[ "$(uname)" == "Darwin" ]]; then
  OS="macos"
  ok "macOS detected"
elif [[ "$(uname)" == "Linux" ]]; then
  OS="linux"
  ok "Linux detected"
fi

if check_binary brew; then
  ok "Homebrew found"
else
  fail "Homebrew not found"
  warn "Install from https://brew.sh before continuing"
  if ! ask_yn "Continue anyway?"; then
    exit 1
  fi
fi

# ──────────────────────────────────────────────────────────────────
# Step 2: Check base dependencies
# ──────────────────────────────────────────────────────────────────

header "Step 2: Base dependencies"

check_deps DEPS_BASE
offer_install

# ──────────────────────────────────────────────────────────────────
# Step 3: Interactive configuration
# ──────────────────────────────────────────────────────────────────

header "Step 3: Configuration"

# --- Editor ---
editor_names=()
editor_descs=()
for entry in "${EDITORS[@]}"; do
  IFS='|' read -r bin brew desc <<< "$entry"
  editor_names+=("$bin")
  editor_descs+=("$bin — $desc")
done
EDITOR_IDX=$(ask_choice "Choose your editor:" "${editor_descs[@]}")
CHOSEN_EDITOR="${editor_names[$EDITOR_IDX]}"
ok "Editor: $CHOSEN_EDITOR"

# Check if editor is installed
for entry in "${EDITORS[@]}"; do
  IFS='|' read -r bin brew desc <<< "$entry"
  if [[ "$bin" == "$CHOSEN_EDITOR" ]] && ! check_binary "$bin"; then
    warn "$bin is not installed"
    if check_binary brew && ask_yn "Install $bin ($desc)?"; then
      brew install "$brew"
    fi
  fi
done

# --- BAT theme ---
THEME_IDX=$(ask_choice "Choose bat color theme:" "${BAT_THEMES[@]}")
CHOSEN_BAT_THEME="${BAT_THEMES[$THEME_IDX]}"
ok "Theme: $CHOSEN_BAT_THEME"

# --- Workspace ---
echo ""
read -rp "  Workspace path (e.g. ~/workspace), Enter to skip: " WORKSPACE_PATH
WORKSPACE_PATH="${WORKSPACE_PATH/#\~/$HOME}"
if [[ -n "$WORKSPACE_PATH" ]]; then
  ok "Workspace: $WORKSPACE_PATH"
else
  info "Workspace aliases skipped"
fi

# --- Module categories ---
ENABLE_TUI=false
ENABLE_TMUX=false
ENABLE_DEVOPS=false

echo ""
echo -e "${BOLD}Optional module categories:${NC}"

if ask_yn "TUI tools (lazygit, lazydocker, yazi)?" "y"; then
  ENABLE_TUI=true
  ok "TUI tools enabled"
fi

if ask_yn "Tmux + Sesh (terminal multiplexer + session manager)?"; then
  ENABLE_TMUX=true
  ok "Tmux + Sesh enabled"
fi

CHOSEN_IAC="none"
if ask_yn "DevOps tools (kubectl, docker, helm, terraform/opentofu, vagrant)?"; then
  ENABLE_DEVOPS=true
  ok "DevOps enabled"

  # Terraform vs OpenTofu
  iac_options=(
    "terraform — HashiCorp Terraform (hashicorp/tap/terraform)"
    "tofu — OpenTofu, open-source fork of Terraform (opentofu)"
    "skip — don't install IaC tool"
  )
  IAC_IDX=$(ask_choice "Infrastructure as Code tool:" "${iac_options[@]}")
  case "$IAC_IDX" in
    0) CHOSEN_IAC="terraform" ; ok "IaC: Terraform" ;;
    1) CHOSEN_IAC="tofu"      ; ok "IaC: OpenTofu" ;;
    2) CHOSEN_IAC="none"      ; info "IaC tool skipped" ;;
  esac
fi

# --- Languages in prompt ---
ask_multi "Languages to show in Starship prompt:" "nodejs" "python" "rust" "golang"
CHOSEN_LANGS=("${MULTI_RESULT[@]+"${MULTI_RESULT[@]}"}")
if [[ ${#CHOSEN_LANGS[@]} -gt 0 ]]; then
  ok "Languages: ${CHOSEN_LANGS[*]}"
else
  info "No language modules selected"
fi

# --- fzf history on arrow up ---
echo ""
ENABLE_FZF_HISTORY_UP=false
if ask_yn "Enable fzf history search on arrow Up key?" "y"; then
  ENABLE_FZF_HISTORY_UP=true
  ok "Arrow Up → fzf history enabled"
fi

# ──────────────────────────────────────────────────────────────────
# Step 4: Check optional dependencies
# ──────────────────────────────────────────────────────────────────

if $ENABLE_TUI; then
  header "Checking TUI dependencies"
  check_deps DEPS_TUI
  offer_install
fi

if $ENABLE_TMUX; then
  header "Checking Tmux dependencies"
  check_deps DEPS_TMUX
  offer_install
fi

if $ENABLE_DEVOPS; then
  header "Checking DevOps dependencies"
  check_deps DEPS_DEVOPS
  offer_install

  # Check chosen IaC tool separately
  if [[ "$CHOSEN_IAC" == "terraform" ]]; then
    if check_binary terraform; then
      ok "terraform — Infrastructure as Code (HashiCorp)"
    else
      fail "terraform — Infrastructure as Code (HashiCorp)"
      if check_binary brew && ask_yn "Install terraform?"; then
        brew install hashicorp/tap/terraform
      fi
    fi
  elif [[ "$CHOSEN_IAC" == "tofu" ]]; then
    if check_binary tofu; then
      ok "tofu — Infrastructure as Code (OpenTofu)"
    else
      fail "tofu — Infrastructure as Code (OpenTofu)"
      if check_binary brew && ask_yn "Install opentofu?"; then
        brew install opentofu
      fi
    fi
  fi
fi

# ──────────────────────────────────────────────────────────────────
# Step 5: Oh-My-Zsh & plugins
# ──────────────────────────────────────────────────────────────────

header "Step 5: Oh-My-Zsh & plugins"

OMZ_DIR="$HOME/.oh-my-zsh"
if [[ -d "$OMZ_DIR" ]]; then
  ok "oh-my-zsh found"
else
  warn "oh-my-zsh not found"
  if ask_yn "Install oh-my-zsh?"; then
    RUNZSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    ok "oh-my-zsh installed"
  else
    warn "oh-my-zsh is required — config may not work without it"
  fi
fi

OMZ_CUSTOM="${ZSH_CUSTOM:-$OMZ_DIR/custom}"

# zsh-syntax-highlighting
PLUGIN_DIR="$OMZ_CUSTOM/plugins/zsh-syntax-highlighting"
if [[ -d "$PLUGIN_DIR" ]]; then
  ok "zsh-syntax-highlighting plugin found"
else
  info "Installing zsh-syntax-highlighting..."
  if git clone --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting.git "$PLUGIN_DIR"; then
    ok "zsh-syntax-highlighting installed"
  else
    fail "Failed to clone zsh-syntax-highlighting — check your network"
  fi
fi

# fzf-tab
PLUGIN_DIR="$OMZ_CUSTOM/plugins/fzf-tab"
if [[ -d "$PLUGIN_DIR" ]]; then
  ok "fzf-tab plugin found"
else
  info "Installing fzf-tab..."
  if git clone --depth 1 https://github.com/Aloxaf/fzf-tab.git "$PLUGIN_DIR"; then
    ok "fzf-tab installed"
  else
    fail "Failed to clone fzf-tab — check your network"
  fi
fi

# ──────────────────────────────────────────────────────────────────
# Step 6: Backup existing configs
# ──────────────────────────────────────────────────────────────────

header "Step 6: Backup & generate"

DATESTAMP="$(date +%Y%m%d_%H%M%S)"

if [[ -f "$HOME/.zshrc" ]]; then
  cp "$HOME/.zshrc" "$HOME/.zshrc.bak.$DATESTAMP"
  ok "Backed up .zshrc → .zshrc.bak.$DATESTAMP"
fi

STARSHIP_DIR="$HOME/.config/starship"
STARSHIP_FILE="$STARSHIP_DIR/starship.toml"
if [[ -f "$STARSHIP_FILE" ]]; then
  cp "$STARSHIP_FILE" "$STARSHIP_FILE.bak.$DATESTAMP"
  ok "Backed up starship.toml → starship.toml.bak.$DATESTAMP"
fi
mkdir -p "$STARSHIP_DIR"

# ──────────────────────────────────────────────────────────────────
# Step 7: Generate .zshrc
# ──────────────────────────────────────────────────────────────────

ZSHRC="$HOME/.zshrc"
ZSHRC_CONTENT="$(cat "$TEMPLATES_DIR/zshrc.template")"

# Editor
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{EDITOR\}\}/$CHOSEN_EDITOR}"

# BAT theme
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{BAT_THEME\}\}/$CHOSEN_BAT_THEME}"

# OMZ DevOps plugins
OMZ_DEVOPS=""
if $ENABLE_DEVOPS; then
  OMZ_DEVOPS=$'  kubectl\n  docker\n  docker-compose\n'
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{OMZ_DEVOPS_PLUGINS\}\}/$OMZ_DEVOPS}"

# Helm completion
HELM_COMP=""
if $ENABLE_DEVOPS && check_binary helm; then
  HELM_COMP=$'if command -v helm >/dev/null; then\n  source <(helm completion zsh)\nfi'
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{HELM_COMPLETION\}\}/$HELM_COMP}"

# fzf history on arrow up
FZF_HIST_UP=""
if $ENABLE_FZF_HISTORY_UP; then
  FZF_HIST_UP='# Arrow Up: fzf history panel filtered by typed text.
# Type "docker" then press Up — panel appears with matching commands.
# Empty input shows full history.
fzf-history-widget-up() {
  local selected
  selected=$(fc -rl 1 | awk '"'"'{ cmd=$0; sub(/^[ ]*[0-9]*\*?[ ]*/, "", cmd); if (!seen[cmd]++) print cmd }'"'"' |
    fzf --height ~40% --layout reverse-list --border rounded \
        --query="${LBUFFER}" \
        --scheme history \
        --bind '"'"'ctrl-y:execute-silent(echo -n {} | pbcopy)+abort'"'"' \
        --header '"'"'Up/Down: navigate | CTRL-Y: copy | ENTER: execute'"'"')
  if [[ -n "$selected" ]]; then
    BUFFER="$selected"
    CURSOR=${#BUFFER}
  fi
  zle reset-prompt
}
zle -N fzf-history-widget-up
bindkey '"'"'^[[A'"'"'  fzf-history-widget-up  # arrow up (normal mode)
bindkey '"'"'^[OA'"'"'  fzf-history-widget-up  # arrow up (application mode / tmux)'
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{FZF_HISTORY_UP\}\}/$FZF_HIST_UP}"

# Sesh integration
SESH_INT=""
if $ENABLE_TMUX; then
  SESH_INT='# ══════════════════════════════════════════════════════════════════
# SESH INTEGRATION (Alt+S)
# ══════════════════════════════════════════════════════════════════

function sesh-sessions() {
  {
    exec </dev/tty
    exec <&1
    local session
    session=$(sesh list --icons | fzf \
      --height 50% --reverse --ansi \
      --border-label '"'"' sesh '"'"' \
      --border --prompt '"'"'⚡ '"'"' \
      --header '"'"'Tab: down | Shift-Tab: up | Enter: select'"'"' \
      --preview '"'"'sesh preview {}'"'"' \
      --preview-window '"'"'right:55%'"'"')
    zle reset-prompt > /dev/null 2>&1 || true
    [[ -z "$session" ]] && return
    sesh connect "$session"
  }
}
zle -N sesh-sessions
bindkey '"'"'\es'"'"' sesh-sessions'
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{SESH_INTEGRATION\}\}/$SESH_INT}"

# Brew aliases (macOS only)
BREW_AL=""
if [[ "$OS" == "macos" ]]; then
  BREW_AL='# ══════════════════════════════════════════════════════════════════
# ALIASES: BREW
# ══════════════════════════════════════════════════════════════════

alias brewup='"'"'brew update && brew upgrade && brew autoremove && brew cleanup'"'"'
alias brewvuln='"'"'brew update --verbose 2>&1 | grep CVE'"'"''
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{BREW_ALIASES\}\}/$BREW_AL}"

# DevOps aliases
DEVOPS_AL=""
if $ENABLE_DEVOPS; then
  DEVOPS_AL='# ══════════════════════════════════════════════════════════════════
# ALIASES: KUBERNETES
# ══════════════════════════════════════════════════════════════════

alias k='"'"'kubectl'"'"''
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{DEVOPS_ALIASES\}\}/$DEVOPS_AL}"

# Tmux aliases
TMUX_AL=""
if $ENABLE_TMUX; then
  TMUX_AL='# ══════════════════════════════════════════════════════════════════
# ALIASES: TMUX
# ══════════════════════════════════════════════════════════════════

alias t='"'"'tmux'"'"'
alias ta='"'"'tmux attach -t'"'"'
alias tl='"'"'tmux list-sessions'"'"'
alias tk='"'"'tmux kill-session -t'"'"'
alias tka='"'"'tmux kill-server'"'"'
alias tn='"'"'tmux new -s'"'"''
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{TMUX_ALIASES\}\}/$TMUX_AL}"

# Sesh aliases
SESH_AL=""
if $ENABLE_TMUX; then
  SESH_AL='# ══════════════════════════════════════════════════════════════════
# ALIASES: SESH
# ══════════════════════════════════════════════════════════════════

alias s='"'"'sesh connect'"'"'
alias sl='"'"'sesh list --icons'"'"'
alias sc='"'"'sesh list -c --icons'"'"'
alias sz='"'"'sesh list -z --icons'"'"'
alias st='"'"'sesh list -t --icons'"'"''
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{SESH_ALIASES\}\}/$SESH_AL}"

# Workspace aliases
WS_AL=""
if [[ -n "$WORKSPACE_PATH" ]]; then
  WS_AL="# ══════════════════════════════════════════════════════════════════
# ALIASES: WORKSPACE NAVIGATION
# ══════════════════════════════════════════════════════════════════

alias ws='cd \"$WORKSPACE_PATH\"'"
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{WORKSPACE_ALIASES\}\}/$WS_AL}"

# TUI aliases
TUI_AL=""
if $ENABLE_TUI; then
  TUI_AL='# ══════════════════════════════════════════════════════════════════
# ALIASES: TUI TOOLS
# ══════════════════════════════════════════════════════════════════

alias lg='"'"'lazygit'"'"'
alias ld='"'"'lazydocker'"'"'

# yazi with cd-on-exit (official shell integration)
# When you quit yazi (q), your shell cd'"'"'s to the directory
# you navigated to inside the file manager.
# Without this wrapper, yazi only works as a viewer.
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}'
fi
ZSHRC_CONTENT="${ZSHRC_CONTENT//\{\{TUI_ALIASES\}\}/$TUI_AL}"

# Write .zshrc
printf '%s\n' "$ZSHRC_CONTENT" > "$ZSHRC"
ok "Generated $ZSHRC"

# ──────────────────────────────────────────────────────────────────
# Step 8: Generate starship.toml
# ──────────────────────────────────────────────────────────────────

STAR_CONTENT="$(cat "$TEMPLATES_DIR/starship.template")"

# Build starship format block programmatically (avoids backslash escaping hell)
FORMAT_LINES=()
FORMAT_LINES+=('# Prompt format: status line + 3-line box')
FORMAT_LINES+=('# Line 0: previous command result (duration/error) — only when non-empty')
FORMAT_LINES+=('# Line 1: top bar with time')
FORMAT_LINES+=('# Line 2: info (path, git, tools)')
FORMAT_LINES+=('# Line 3: input prompt')
FORMAT_LINES+=('format = """')
FORMAT_LINES+=('$cmd_duration\')
FORMAT_LINES+=('$status\')
FORMAT_LINES+=('$line_break\')
FORMAT_LINES+=('[┌─────────────────────────────────────](bold black)\')
FORMAT_LINES+=('$fill\')
FORMAT_LINES+=('$time\')
FORMAT_LINES+=('$line_break\')
FORMAT_LINES+=('[│](bold black)\')
FORMAT_LINES+=('$username\')
FORMAT_LINES+=('$hostname\')
FORMAT_LINES+=('$directory\')
FORMAT_LINES+=('$git_branch\')
FORMAT_LINES+=('$git_status\')
if $ENABLE_DEVOPS; then
  FORMAT_LINES+=('$kubernetes\')
  FORMAT_LINES+=('$docker_context\')
fi
for lang in "${CHOSEN_LANGS[@]+"${CHOSEN_LANGS[@]}"}"; do
  FORMAT_LINES+=("\$$lang\\")
done
has_nodejs=false
for lang in "${CHOSEN_LANGS[@]+"${CHOSEN_LANGS[@]}"}"; do
  [[ "$lang" == "nodejs" ]] && has_nodejs=true
done
if $has_nodejs; then
  FORMAT_LINES+=('$package\')
fi
FORMAT_LINES+=('$jobs\')
FORMAT_LINES+=('$line_break\')
FORMAT_LINES+=('[└](bold black)$character"""')

# Join format lines
STARSHIP_FORMAT=""
for line in "${FORMAT_LINES[@]}"; do
  STARSHIP_FORMAT+="$line"$'\n'
done
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_FORMAT_BLOCK\}\}/$STARSHIP_FORMAT}"

# Package section config
PKG_SECTION=""
if $has_nodejs; then
  PKG_SECTION='[package]
disabled = false
format = "[on](black) [›](black) [Package: $version](bold 208) "'
fi
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_PACKAGE_SECTION\}\}/$PKG_SECTION}"

# Kubernetes section
K8S_SECTION=""
if $ENABLE_DEVOPS; then
  K8S_SECTION='# ══════════════════════════════════════════════════════════════════
# KUBERNETES
# ══════════════════════════════════════════════════════════════════

[kubernetes]
disabled = false
format = "[on](black) [›](black) [☸ $context](bold blue) "
detect_files = ['"'"'k8s'"'"']
detect_folders = ['"'"'k8s'"'"', '"'"'kubernetes'"'"']'
fi
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_KUBERNETES_SECTION\}\}/$K8S_SECTION}"

# Docker section
DOCKER_SECTION=""
if $ENABLE_DEVOPS; then
  DOCKER_SECTION='# ══════════════════════════════════════════════════════════════════
# DOCKER
# ══════════════════════════════════════════════════════════════════

[docker_context]
disabled = false
format = "[on](black) [›](black) [🐳 $context](bold blue) "
only_with_files = true'
fi
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_DOCKER_SECTION\}\}/$DOCKER_SECTION}"

# Language sections
LANG_SECTIONS=""
for lang in "${CHOSEN_LANGS[@]+"${CHOSEN_LANGS[@]}"}"; do
  case "$lang" in
    nodejs)
      LANG_SECTIONS+='
[nodejs]
format = "[on](black) [›](black) [Node: $version](bold green) "
detect_files = ["package.json", ".node-version"]
detect_folders = ["node_modules"]
';;
    python)
      LANG_SECTIONS+='
[python]
format = "[on](black) [›](black) [Python: $version](bold yellow) "
detect_extensions = ["py"]
detect_files = [".python-version", "Pipfile", "pyproject.toml", "requirements.txt"]
';;
    rust)
      LANG_SECTIONS+='
[rust]
format = "[on](black) [›](black) [Rust: $version](bold red) "
detect_extensions = ["rs"]
detect_files = ["Cargo.toml"]
';;
    golang)
      LANG_SECTIONS+='
[golang]
format = "[on](black) [›](black) [Go: $version](bold cyan) "
detect_extensions = ["go"]
detect_files = ["go.mod", "go.sum"]
';;
  esac
done
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_LANG_SECTIONS\}\}/$LANG_SECTIONS}"

# Terraform/OpenTofu section (starship uses [terraform] module for both)
TF_SECTION=""
if [[ "$CHOSEN_IAC" == "terraform" ]]; then
  TF_SECTION='[terraform]
disabled = false
format = "[on](black) [›](black) [Terraform: $workspace](bold purple) "'
elif [[ "$CHOSEN_IAC" == "tofu" ]]; then
  TF_SECTION='[terraform]
disabled = false
format = "[on](black) [›](black) [OpenTofu: $workspace](bold purple) "'
fi
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_TERRAFORM_SECTION\}\}/$TF_SECTION}"

# Vagrant section
VG_SECTION=""
if $ENABLE_DEVOPS; then
  VG_SECTION='[vagrant]
disabled = false
format = "[on](black) [›](black) [Vagrant: $version](bold cyan) "'
fi
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_VAGRANT_SECTION\}\}/$VG_SECTION}"

# Directory substitutions
DIR_SUBS=""
if [[ -n "$WORKSPACE_PATH" ]]; then
  # Use the relative-to-home path for substitutions
  WS_REL="${WORKSPACE_PATH/#$HOME/\~}"
  DIR_SUBS="[directory.substitutions]
\"$WS_REL\" = \" workspace\""
fi
STAR_CONTENT="${STAR_CONTENT//\{\{STARSHIP_DIR_SUBSTITUTIONS\}\}/$DIR_SUBS}"

# Write starship.toml
printf '%s\n' "$STAR_CONTENT" > "$STARSHIP_FILE"
ok "Generated $STARSHIP_FILE"

# ──────────────────────────────────────────────────────────────────
# Done
# ──────────────────────────────────────────────────────────────────

header "Done!"
echo ""
echo "  Generated files:"
ok "$ZSHRC"
ok "$STARSHIP_FILE"
echo ""
echo "  To apply:"
info "source ~/.zshrc"
echo ""
echo "  To revert:"
if [[ -f "$HOME/.zshrc.bak.$DATESTAMP" ]]; then
  info "cp ~/.zshrc.bak.$DATESTAMP ~/.zshrc"
fi
if [[ -f "$STARSHIP_FILE.bak.$DATESTAMP" ]]; then
  info "cp $STARSHIP_FILE.bak.$DATESTAMP $STARSHIP_FILE"
fi
echo ""
