# zsh-setup

Interactive installer for a modern zsh environment.

Generates `.zshrc` and `starship.toml` configs through a step-by-step interactive setup with dependency checking, automatic installation, and backup of existing configs.

## What you get

**Always included:**
- [oh-my-zsh](https://ohmyz.sh/) with [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) and [fzf-tab](https://github.com/Aloxaf/fzf-tab)
- [fzf](https://github.com/junegunn/fzf) integration (Ctrl+R, Ctrl+T, Alt+C) with [bat](https://github.com/sharkdp/bat) preview
- [ripgrep](https://github.com/BurntSushi/ripgrep) + fzf interactive search (`rgf` function)
- [eza](https://github.com/eza-community/eza) as `ls` replacement with icons
- [zoxide](https://github.com/ajeetdsouza/zoxide) for smart directory navigation
- [starship](https://starship.rs/) prompt with 3-line box layout, git status, command duration, and exit codes
- [bat](https://github.com/sharkdp/bat) as `cat` replacement with syntax highlighting
- Optimized history (1M entries, deduplication, shared across sessions)
- Colorized man pages via bat

**Optional modules (choose during install):**

| Module | Tools |
|--------|-------|
| TUI tools | [lazygit](https://github.com/jesseduffield/lazygit), [lazydocker](https://github.com/jesseduffield/lazydocker), [yazi](https://github.com/sxyazi/yazi) (with cd-on-exit) |
| Tmux + Sesh | [tmux](https://github.com/tmux/tmux) aliases, [sesh](https://github.com/joshmedeski/sesh) integration (Alt+S) |
| DevOps | kubectl, docker, helm, [terraform](https://www.terraform.io/) or [opentofu](https://opentofu.org/), vagrant |
| Languages | Node.js, Python, Rust, Go version display in prompt |

**Configurable:**
- Editor (nvim, vim, code, nano)
- Color theme (Catppuccin Mocha/Frappe/Macchiato/Latte)
- Workspace path with directory aliases
- fzf history search on arrow Up key

## Quick start

```bash
git clone https://github.com/pillarion/zsh-setup.git
cd zsh-setup
bash install.sh
```

## How it works

1. Checks your OS and package manager (Homebrew)
2. Verifies all required tools are installed, shows what's missing with descriptions
3. Offers to install missing packages via `brew install`
4. Asks configuration questions (editor, theme, modules)
5. Installs oh-my-zsh and plugins if needed
6. Backs up existing `.zshrc` and `starship.toml`
7. Generates new configs from templates

## Requirements

- macOS or Linux
- [Homebrew](https://brew.sh/) (for automatic dependency installation)
- bash (runs the installer; the generated config is for zsh)

## Reverting

The installer creates timestamped backups before overwriting:

```bash
cp ~/.zshrc.bak.YYYYMMDD_HHMMSS ~/.zshrc
cp ~/.config/starship/starship.toml.bak.YYYYMMDD_HHMMSS ~/.config/starship/starship.toml
```

## Project structure

```
zsh-setup/
├── install.sh              # Interactive installer
└── templates/
    ├── zshrc.template      # .zshrc template with placeholders
    └── starship.template   # starship.toml template with placeholders
```

## Contributing

Contributions are welcome via [Pull Requests](https://github.com/pillarion/zsh-setup/pulls). The `main` branch is protected — all changes require a PR.

## License

MIT
