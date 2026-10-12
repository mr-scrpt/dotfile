-- y, d, x, c, p work with vim's own registers; the system clipboard is used
-- only on purpose: <leader>y/Y copy, <leader>xx/XX cut, "+p paste, mouse
-- selection (plugin/mouse-copy.lua), copy-path and copy-diagnostics keys.
-- LazyVim (options.lua) sets clipboard=unnamedplus, stashes it at startup and
-- puts it back on VeryLazy; this autocmd is registered later, so it runs after
-- that restore and wins. Kept out of lua/config/options.lua, which Omarchy
-- seeds and its migrations edit.
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  once = true,
  callback = function()
    vim.opt.clipboard = ""
  end,
})
