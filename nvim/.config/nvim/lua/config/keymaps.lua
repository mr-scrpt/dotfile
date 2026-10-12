-- Global keys. LazyVim loads this on VeryLazy, right after its own defaults
-- (https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua),
-- so a key set here wins over a default with the same lhs.
-- Plugin keys belong in that plugin's spec (`keys`), LSP keys in
-- nvim-lspconfig `opts.servers["*"|<name>].keys`. Use vim.keymap.set, never
-- LazyVim.safe_keymap_set (it silently skips keys a plugin spec manages).
local map = vim.keymap.set

map("n", "<leader><C-s>", function()
  require("mrscrpt.path").copy()
end, { desc = "Copy File Path" })

-- change list (where you edited); Alt+J/K stay LazyVim's "move line"
map("n", "<M-h>", "g;", { desc = "Older Change" })
map("n", "<M-l>", "g,", { desc = "Newer Change" })

-- yank the selection, then comment it out (keeps the original to paste back)
map("x", "gy", function()
  vim.cmd.normal({ "ygv", bang = true })
  vim.api.nvim_feedkeys("gc", "m", false) -- built-in comment operator
end, { desc = "Yank and Comment" })

-- explicit system clipboard. Locally y already goes there (clipboard=unnamedplus);
-- over SSH LazyVim leaves clipboard empty and these go out via OSC 52
map({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to System Clipboard" })
map("n", "<leader>Y", '"+Y', { desc = "Yank Line to System Clipboard" })

-- quickfix walk that centres the screen (LazyVim's ]q/[q also walk Trouble)
map("n", "<leader>j", "<cmd>cnext<cr>zz", { desc = "Next Quickfix (center)" })
map("n", "<leader>k", "<cmd>cprev<cr>zz", { desc = "Prev Quickfix (center)" })
map("n", "<leader>qf", "<cmd>cclose<cr>", { desc = "Close Quickfix" })
map("n", "<leader>qb", "<cmd>quit<cr>", { desc = "Quit Window" })

-- move the window to the far left/right (same as <leader>wH / <leader>wL)
map("n", "<leader>mh", "<C-w>H", { desc = "Move Window Far Left" })
map("n", "<leader>ml", "<C-w>L", { desc = "Move Window Far Right" })

map("n", "<leader>cy", function()
  require("mrscrpt.diagnostics").copy({ line = true })
end, { desc = "Copy Line Diagnostics" })
map("n", "<leader>cY", function()
  require("mrscrpt.diagnostics").copy()
end, { desc = "Copy Buffer Diagnostics" })
