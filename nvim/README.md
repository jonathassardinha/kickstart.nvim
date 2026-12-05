# Neovim setup (LazyVim)

LazyVim + a few extras for the frontend (Next.js / oxc) and backend (Django / ty / ruff),
with Claude Code wired in. The only custom files are:

- `lazyvim.json`: which LazyVim extras are on (`:LazyExtras` to browse/toggle)
- `lua/config/options.lua`: tsgo for TypeScript, ty for Python
- `lua/plugins/stack.lua`: repo-specific tweaks + Claude Code plugins
- `lua/config/keymaps.lua`: `<leader>j…` npm script shortcuts

You shouldn't need to touch any of it for a while.

---

## 1. One-time install

```sh
brew install neovim git ripgrep fd lazygit tree-sitter-cli
brew install --cask font-jetbrains-mono-nerd-font   # then select it in your terminal
curl -fsSL https://claude.ai/install.sh | bash       # Claude Code (skip if `claude --version` works)
claude                                               # first run: log in, then /exit
npm i -g @agentclientprotocol/claude-agent-acp       # ACP bridge for the chat panel (section 5B)
herdr integration install claude                     # herdr: native Claude Code state + session restore
```

Use a terminal with good colors/keys: Ghostty, WezTerm or kitty (iTerm2 works too).
Start Neovim **from a shell inside the repo** (so nvm's Node is on PATH):

```sh
cd ~/Documents/repos/frontend && nvim
```

The first launch installs everything (~1 min). Then run `:checkhealth` once and fix anything red.
`:Lazy` = plugins, `:Mason` = language servers, `:LazyExtras` = feature packs.

---

## 2. Learn the motions (do this first)

Run `:Tutor` inside Neovim, about 30 min, and repeat it until it's boring.
The basics, in order of usefulness:

| Keys | What |
|---|---|
| `h j k l` | left / down / up / right |
| `w b e` | next word / back a word / end of word |
| `0 ^ $` | line start / first char / line end |
| `gg G` / `{ }` | top / bottom of file, prev / next paragraph |
| `f<char>` `t<char>` `;` | jump to char on the line, `;` repeats |
| `s<chars>` | **flash**: jump anywhere on screen by typing 2 chars + label |
| `<C-d> <C-u>` | half page down / up |
| `i a o O` | insert before / after / new line below / above |
| `v V <C-v>` | visual: char / line / block |
| `d c y p` | delete / change / yank (copy) / paste, combined with a motion |
| `u <C-r> .` | undo / redo / repeat last change |

**The grammar:** *verb + (count) + noun*. `dw` deletes a word, `c$` changes to end of line, `y3j` yanks 4 lines.
Text objects (`i` = inside, `a` = around): `ciw` change word, `di"` delete inside quotes,
`yap` yank paragraph, `cit` change inside a JSX tag, `daf` delete a function, `vac` select a class.
Surround: `gsa iw "` adds quotes around a word, `gsd "` removes them, `gsr " '` replaces them.

---

## 3. Everyday LazyVim keys (`<leader>` = Space)

Tap **Space** and wait: a menu shows every key. That's the best way to explore.

| Keys | What |
|---|---|
| `<leader><space>` | find file (like Cmd+P) |
| `<leader>/` | grep in project (like Cmd+Shift+F) |
| `<leader>e` | file explorer sidebar |
| `<leader>,` / `S-h` `S-l` | buffer list / prev / next open file |
| `<leader>bd` | close file |
| `gd` `gr` `gI` `K` | go to definition / references / implementation / hover docs |
| `<leader>ca` | code actions (quick fix, auto import, oxlint fix…) |
| `<leader>cr` | rename symbol |
| `<leader>cf` | format (also runs on save: oxfmt / ruff) |
| `]d [d` / `<leader>xx` | next / prev diagnostic / diagnostics list |
| `<leader>ss` | symbols in file |
| `<leader>gg` | lazygit (stage, commit, push, branches) |
| `]h [h` / `<leader>ghp` | next / prev git hunk / preview hunk |
| `<C-h/j/k/l>` | move between splits |
| `<leader>uf` | toggle format-on-save |
| `<leader>qq` | quit |

---

## 4. Terminal alongside code

| Keys | What |
|---|---|
| `<C-/>` | toggle a terminal at the bottom (project root) |
| `<C-\>` | toggle a terminal in a right split (like the Claude panel); `2<C-\>` = a second one |
| `<C-h/j/k/l>` | inside a terminal: move to the neighbouring window |
| `<Esc><Esc>` | inside a terminal: back to normal mode (scroll, yank, search) |
| `i` | back to typing in the terminal |
| `<leader>gg` | lazygit in a float |
| `<leader>jl` `jt` `jx` | `npm run lint` / `types` / `fix:changed` |
| `<leader>jf` `jr` | `npx fallow audit` / `npm run react-doctor` |

Tip: many people run Neovim inside **tmux** or **zellij** and keep servers (`npm run dev`, Django)
in other panes or tabs. Start without it, and add it once Neovim feels comfortable.

---

## 5. Claude Code

Two ways to use it:

**A. Claude Code CLI in a side split (sidekick).** This is Claude Code's own UI.

| Keys | What |
|---|---|
| `<leader>aa` | open / close Claude Code |
| `<leader>as` | pick a different CLI tool instead |
| `<C-.>` | jump between code and agent (hides the agent when pressed inside it) |
| `<C-h>` | from the agent: move to the code window on the left |
| `<C-q>` | in the agent: normal mode (scroll / yank). `i` types again, `q` hides it |

| `<leader>af` | send the current file |
| `<leader>av` | send the visual selection |
| `<leader>at` | send "this" (cursor position / selection) |
| `<leader>ap` | prompt library (explain, fix diagnostics, review, tests…) |
| `<leader>ay` | copy an `@file:line` reference to paste anywhere |

`Esc` goes to Claude itself, so it does **not** leave the split.
Files the agent edits reload automatically in your buffers.

**B. Chat panel (CodeCompanion over ACP).** A chat sidebar backed by the same Claude Code agent.

| Keys | What |
|---|---|
| `<leader>ac` | toggle chat. In visual mode: add the selection to chat |
| `<leader>aA` | actions menu |

In the chat: type, then `<CR>` (normal mode) or `<C-s>` to send. `#` adds context
(buffer, diagnostics…), `/` runs slash commands, `?` shows the chat keymaps.
When the agent wants to edit or run something, you get an approval prompt.

Both use your Claude Code login and read each repo's `CLAUDE.md` (not `AGENTS.md` or
`.cursor/rules`). If a repo only has `AGENTS.md`, add a `CLAUDE.md` containing the line
`@AGENTS.md` so Claude picks it up. If the chat panel says it isn't authenticated, run
`claude setup-token` and export the token as `CLAUDE_CODE_OAUTH_TOKEN` in your shell profile.

---

## Notes on the stack

- **TypeScript** uses tsgo (TS7 native) from the repo's `node_modules`. If some repo has no TS7,
  set `vim.g.lazyvim_ts_lsp = "vtsls"` in `options.lua`, or `npm i -g @typescript/native-preview`.
- **oxlint / oxfmt / fallow / eslint / tailwind** run from each repo's `node_modules/.bin`, so
  versions match CI. oxlint uses `oxlint.config.mts`. ESLint only uses `eslint.query.config.mjs`
  (runs on save). JSON isn't formatted on save (oxfmt ignores it in the frontend).
- **Python** runs `ty` + `ruff` from `backend/.venv` (run `poetry install` first).
  `<leader>cv` picks a different virtualenv.
