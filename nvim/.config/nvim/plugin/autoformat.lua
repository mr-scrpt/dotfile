-- Format on save (LazyVim's default; Omarchy's lua/config/options.lua sets
-- vim.g.autoformat = false — omarchy-pkgs d69da9e "Disable Neovim autoformat").
-- Runs after options.lua, which stays Omarchy's. LazyVim formats on
-- BufWritePre through conform (prettier extra, stylua, shfmt) plus the eslint
-- LSP fixes (eslint extra). <leader>uf toggles it globally, <leader>uF for the
-- current buffer only.
vim.g.autoformat = true
