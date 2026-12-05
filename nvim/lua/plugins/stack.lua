-- Tweaks on top of LazyVim's extras for the DualEntry repos.
-- Everything else (LSP, completion, formatting, pickers, git) comes from LazyVim.

local function venv_bin(root, name)
  local venv = root and vim.fs.find({ ".venv", "venv" }, { path = root, upward = true, type = "directory" })[1]
  local bin = venv and (venv .. "/bin/" .. name)
  if bin and vim.fn.executable(bin) == 1 then
    return bin
  end
  return name -- falls back to the mason-installed one
end

local function venv_cmd(name, args)
  return function(dispatchers, config)
    local root = config and config.root_dir or vim.fn.getcwd()
    return vim.lsp.rpc.start(vim.list_extend({ venv_bin(root, name) }, args), dispatchers, { cwd = root })
  end
end

-- lspconfig's original definition of a server (so overrides can still call into it).
local function lspconfig_default(name)
  local file = vim.api.nvim_get_runtime_file("lsp/" .. name .. ".lua", false)[1]
  return file and dofile(file) or {}
end

local oxlint_configs = { ".oxlintrc.json", ".oxlintrc.jsonc", "oxlint.config.ts", "oxlint.config.mts" }

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- oxlint: also detect `oxlint.config.mts` (frontend), and point the server at it.
        oxlint = {
          root_dir = function(bufnr, on_dir)
            local root = vim.fs.root(bufnr, oxlint_configs)
            if root then
              on_dir(root)
            end
          end,
          before_init = function(params, config)
            local mts = config.root_dir and vim.fs.joinpath(config.root_dir, "oxlint.config.mts")
            if mts and vim.uv.fs_stat(mts) then
              -- modify in place: the client keeps a reference to this table
              config.settings = config.settings or {}
              config.settings.configPath = "oxlint.config.mts"
            end
            -- keep lspconfig's own before_init (it forwards settings as init options)
            local default = lspconfig_default("oxlint").before_init
            if default then
              default(params, config)
            end
          end,
        },

        -- ESLint: the frontend only keeps a scoped, type-aware config for TanStack Query rules.
        eslint = {
          root_dir = function(bufnr, on_dir)
            local query_root = vim.fs.root(bufnr, { "eslint.query.config.mjs" })
            if query_root then
              return on_dir(query_root)
            end
            return lspconfig_default("eslint").root_dir(bufnr, on_dir) -- normal repos: default behaviour
          end,
          before_init = function(params, config)
            local default = lspconfig_default("eslint").before_init
            if default then
              default(params, config)
            end
            if config.root_dir and vim.uv.fs_stat(config.root_dir .. "/eslint.query.config.mjs") then
              -- modify in place: the client keeps a reference to this table
              local s = config.settings
              s.run = "onSave" -- type-aware rules are slow; lint on save only
              s.useFlatConfig = true
              s.options = vim.tbl_extend("force", s.options or {}, { overrideConfigFile = "eslint.query.config.mjs" })
            end
          end,
        },

        -- fallow (dead code / dupes / complexity) — only where the repo installs it.
        fallow = {
          mason = false,
          root_dir = function(bufnr, on_dir)
            local root = vim.fs.root(bufnr, { "node_modules" })
            if root and vim.fn.executable(root .. "/node_modules/.bin/fallow-lsp") == 1 then
              on_dir(root)
            end
          end,
        },

        -- Tailwind: class helpers used in the frontend.
        tailwindcss = {
          settings = {
            tailwindCSS = { classFunctions = { "clsx", "cn", "cs", "tv" } },
          },
        },

        -- Python: use the backend's own .venv versions of ty and ruff.
        ty = { cmd = venv_cmd("ty", { "server" }) },
        ruff = { cmd = venv_cmd("ruff", { "server" }) },
      },
    },
  },

  -- Claude Code CLI in a split, with "send this file / selection / diagnostic" keys.
  -- Keys: <leader>aa toggle Claude, <leader>as pick another tool, <leader>af send file,
  --       <leader>av send selection, <leader>at send "this", <leader>ap prompts,
  --       <C-.> jump between code and agent.
  {
    "folke/sidekick.nvim",
    opts = {
      nes = { enabled = false }, -- next-edit suggestions need Copilot; off
      cli = {
        win = {
          layout = "right",
          keys = { buffers = false }, -- <C-b> belongs to herdr; <C-f> still picks files
        },
        -- `claude` is a built-in sidekick tool, so no `tools` entry is needed.
      },
    },
    keys = {
      {
        "<leader>aa",
        function()
          require("sidekick.cli").toggle({ name = "claude", focus = true })
        end,
        desc = "Claude Code (toggle)",
      },
    },
  },

  -- Chat panel talking to Claude Code over ACP (needs `claude-agent-acp` on PATH).
  {
    "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions" },
    opts = {
      interactions = {
        chat = { adapter = "claude_code" },
      },
    },
    keys = {
      { "<leader>ac", "<cmd>CodeCompanionChat Toggle<cr>", desc = "Chat (Claude Code)" },
      { "<leader>ac", "<cmd>CodeCompanionChat Add<cr>", mode = "x", desc = "Add selection to chat" },
      { "<leader>aA", "<cmd>CodeCompanionActions<cr>", mode = { "n", "x" }, desc = "Chat actions" },
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    optional = true,
    ft = { "markdown", "codecompanion" },
    opts = { file_types = { "markdown", "codecompanion" } },
  },

  -- <C-b> is herdr's prefix, so Neovim never sees it. Move what used it:
  -- completion docs scroll with <C-u>/<C-d> (like normal-mode scrolling)
  {
    "saghen/blink.cmp",
    opts = {
      keymap = {
        ["<C-b>"] = false,
        ["<C-f>"] = false,
        ["<C-u>"] = { "scroll_documentation_up", "fallback" },
        ["<C-d>"] = { "scroll_documentation_down", "fallback" },
      },
    },
  },
  -- picker preview scrolls with <C-y>/<C-e> (Vim's scroll-by-line keys);
  -- <C-u>/<C-d> keep scrolling the result list
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        win = {
          input = {
            keys = {
              ["<c-b>"] = false,
              ["<c-f>"] = false,
              ["<c-y>"] = { "preview_scroll_up", mode = { "i", "n" } },
              ["<c-e>"] = { "preview_scroll_down", mode = { "i", "n" } },
            },
          },
          list = {
            keys = {
              ["<c-b>"] = false,
              ["<c-f>"] = false,
              ["<c-y>"] = "preview_scroll_up",
              ["<c-e>"] = "preview_scroll_down",
            },
          },
        },
        -- <leader>ff shows dotfiles and gitignored files by default
        -- (toggle in the picker: <a-h> hidden, <a-i> ignored)
        sources = {
          files = {
            hidden = true,
            ignored = true,
            exclude = { "node_modules", "dist", ".venv" },
          },
        },
      },
    },
  },

  -- Git blame for the current line, shown in the statusline instead of inline.
  -- <leader>uB toggles it. Full details: <leader>ghb (popup), <leader>ghB (whole file).
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      current_line_blame = true,
      current_line_blame_opts = { virt_text = false, delay = 300 },
    },
    keys = {
      { "<leader>uB", "<cmd>Gitsigns toggle_current_line_blame<cr>", desc = "Toggle Git Blame (statusline)" },
    },
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      -- Current file: full path relative to cwd (LazyVim's default cuts it to 3 segments).
      -- LazyVim's lualine_c is { root_dir, diagnostics, filetype icon, pretty_path }.
      local c = opts.sections.lualine_c
      if type(c[4]) == "table" and type(c[4][1]) == "function" then
        c[4] = { LazyVim.lualine.pretty_path({ length = 0 }) }
      end

      table.insert(opts.sections.lualine_c, {
        function()
          local b = vim.b.gitsigns_blame_line_dict
          local when = require("gitsigns.util").get_relative_time(tonumber(b.author_time))
          local summary = b.summary or ""
          if #summary > 50 then
            summary = summary:sub(1, 49) .. "…"
          end
          return (" %s, %s · %s"):format(b.author, when, summary)
        end,
        cond = function()
          local b = vim.b.gitsigns_blame_line_dict
          return b ~= nil and b.author ~= nil and b.author ~= "Not Committed Yet"
        end,
        color = "Comment",
      })
    end,
  },

  -- Follow macOS light/dark mode (you had this before).
  {
    "f-person/auto-dark-mode.nvim",
    event = "VeryLazy",
    opts = {
      set_dark_mode = function()
        vim.o.background = "dark"
      end,
      set_light_mode = function()
        vim.o.background = "light"
      end,
    },
  },
}
