-- Global keys. LazyVim loads this on VeryLazy, right after its own defaults
-- (https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua),
-- so a key set here wins over a default with the same lhs.
-- Plugin keys belong in that plugin's spec (`keys`), LSP keys in
-- nvim-lspconfig `opts.servers["*"].keys`. Use vim.keymap.set, never
-- LazyVim.safe_keymap_set (it silently skips keys a plugin spec manages).

vim.keymap.set("n", "<leader><C-s>", function()
  require("mrscrpt.path").copy()
end, { desc = "Copy File Path" })
