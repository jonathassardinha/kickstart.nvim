-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Press <space> and wait to see everything.

local map = vim.keymap.set

-- Run the repo's own scripts in a terminal (frontend). <C-/> toggles the main terminal.
local function run(cmd)
  return function()
    Snacks.terminal(cmd, { cwd = LazyVim.root(), interactive = true, win = { position = "bottom" } })
  end
end

map("n", "<leader>jl", run("npm run lint"), { desc = "oxlint (npm run lint)" })
map("n", "<leader>jt", run("npm run types"), { desc = "Type check (tsgo)" })
map("n", "<leader>jf", run("npx fallow audit"), { desc = "fallow audit (changed code)" })
map("n", "<leader>jr", run("npm run react-doctor"), { desc = "react-doctor" })
map("n", "<leader>jx", run("npm run fix:changed"), { desc = "Fix + format changed files" })

-- Terminal in a right-hand split (like the agent panel). Press again inside it to hide.
-- A count gives extra terminals: 2<C-\> opens a second one.
map({ "n", "t" }, "<C-\\>", function()
  Snacks.terminal.focus(nil, {
    cwd = LazyVim.root(),
    count = 10 + vim.v.count1,
    win = { position = "right", width = 0.4 },
  })
end, { desc = "Terminal (right split)" })

-- Copy an "@path:line" reference, handy for pasting into agent prompts.
map({ "n", "x" }, "<leader>ay", function()
  local path = vim.fn.expand("%:.")
  local l1, l2 = vim.fn.line("v"), vim.fn.line(".")
  if l1 > l2 then
    l1, l2 = l2, l1
  end
  local ref = "@" .. path .. (l1 == l2 and (":" .. l1) or (":" .. l1 .. "-" .. l2))
  vim.fn.setreg("+", ref)
  vim.notify("Copied " .. ref)
end, { desc = "Copy @file:line reference" })
