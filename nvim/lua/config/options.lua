-- Options are automatically loaded before lazy.nvim startup
-- Default options: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua

-- TypeScript: use the native TS7 server (your repos ship `tsgo` in node_modules).
-- If a repo has no TS7 binary, switch this to "vtsls" (classic, slower, more features).
vim.g.lazyvim_ts_lsp = "tsc"

-- Python: ty (what the backend's pre-commit runs) + ruff.
vim.g.lazyvim_python_lsp = "ty"
vim.g.lazyvim_python_ruff = "ruff"

-- ESLint is only used for a few type-aware rules; oxfmt does formatting.
vim.g.lazyvim_eslint_auto_format = false

-- Find the project root via git first (works with your *-worktrees folders too).
vim.g.root_spec = { { ".git" }, "lsp", "cwd" }

-- Pick up files changed on disk by Claude Code (or git).
vim.opt.autoread = true
