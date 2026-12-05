# dotfiles

My Neovim (LazyVim) and [herdr](https://herdr.dev) setup, plus a script that rebuilds it on a new machine.

```
nvim/     LazyVim config  -> ~/.config/nvim
herdr/    herdr config    -> ~/.config/herdr/config.toml and ~/.config/herdr/scripts
install.sh
```

## New machine

```sh
curl -fsSL https://raw.githubusercontent.com/jonathassardinha/kickstart.nvim/master/install.sh | bash
```

Or clone first and run it from the checkout:

```sh
git clone https://github.com/jonathassardinha/kickstart.nvim ~/.dotfiles
~/.dotfiles/install.sh
```

The script (macOS or Linux):

1. Installs Homebrew if it's missing, then `git neovim ripgrep fd lazygit tree-sitter-cli jq herdr`
   and the JetBrains Mono Nerd Font (macOS).
2. Clones this repo to `~/.dotfiles` (or uses the checkout it's run from).
3. Symlinks the configs. Anything already there is moved to `<path>.bak.<timestamp>`.
4. Installs Claude Code, the ACP bridge for the chat panel, and herdr's Claude integration.
5. Installs the Neovim plugins at the versions pinned in `nvim/lazy-lock.json`.

It's safe to re-run. Options: `--no-deps`, `--no-claude`, `--no-plugins`, `--dry-run`.
Set `DOTFILES_DIR` to clone somewhere other than `~/.dotfiles`.

Node isn't installed by the script, since projects use nvm. Install nvm and Node yourself.

## Editing

The configs are symlinks into the repo, so edit them in place (`~/.config/nvim/...` or the repo),
then commit and push. On other machines, `git -C ~/.dotfiles pull`.

## What's in it

- **Neovim**: see [`nvim/README.md`](nvim/README.md) for the keys, Claude Code setup and stack notes.
- **herdr** (`herdr/config.toml`), prefix `ctrl+b`:
  - `prefix` then `option+c`: rename the current tab to `nvim` and add `agent` (starts `claude`),
    `terminal` and `server` tabs ([`dev-tabs.sh`](herdr/scripts/dev-tabs.sh)).
  - `prefix` then `option+r`: list every pane running a command (e.g. `npm run dev`) across
    workspaces and jump to one ([`running.sh`](herdr/scripts/running.sh)).
