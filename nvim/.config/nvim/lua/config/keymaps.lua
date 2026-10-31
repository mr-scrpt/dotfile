-- Global keys. LazyVim loads this on VeryLazy, right after its own defaults
-- (https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua),
-- so a key set here wins over a default with the same lhs.
-- Plugin keys belong in that plugin's spec (`keys`), LSP keys in
-- lua/plugins/lsp.lua. Use vim.keymap.set, never LazyVim.safe_keymap_set
-- (it silently skips keys a plugin spec manages).
local map = vim.keymap.set

-- save every modified buffer (LazyVim: current file only)
map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>wa<cr><esc>", { desc = "Save All Files" })

-- format moves from <leader>cf (now "fix broken imports" in TS buffers,
-- lua/plugins/lsp.lua) to <leader>cp
pcall(vim.keymap.del, { "n", "x" }, "<leader>cf")
map({ "n", "x" }, "<leader>cp", function()
  LazyVim.format({ force = true })
end, { desc = "Format" })

map("n", "<leader>cc", function()
  require("mrscrpt.comments").remove_all()
end, { desc = "Remove All Comments" })

-- all diagnostics as lines under the code (virtual text off while on)
local saved_virtual_text
Snacks.toggle
  .new({
    id = "diagnostic_virtual_lines",
    name = "Diagnostic Lines",
    get = function()
      return vim.diagnostic.config().virtual_lines and true or false
    end,
    set = function(state)
      if state then
        saved_virtual_text = vim.diagnostic.config().virtual_text
        vim.diagnostic.config({ virtual_lines = true, virtual_text = false })
      else
        vim.diagnostic.config({ virtual_lines = false, virtual_text = saved_virtual_text or true })
      end
    end,
  })
  :map("<leader>uv")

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

-- system clipboard only through these keys; y/d/x/p use vim's registers
-- (plugin/clipboard.lua). Normal <leader>xx stays Trouble's diagnostics list.
map({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to System Clipboard" })
map("n", "<leader>Y", '"+Y', { desc = "Yank Line to System Clipboard" })
map("x", "<leader>xx", '"+d', { desc = "Cut to System Clipboard" })
map("n", "<leader>XX", '"+dd', { desc = "Cut Line to System Clipboard" })
map("x", "<leader>XX", '"+D', { desc = "Cut Lines to System Clipboard" })

-- next/previous diagnostic with its full text under the line
map("n", "<leader>l", function()
  require("mrscrpt.diagnostics").jump(1)
end, { desc = "Next Diagnostic (inline)" })
map("n", "<leader>h", function()
  require("mrscrpt.diagnostics").jump(-1)
end, { desc = "Prev Diagnostic (inline)" })

-- quickfix walk that centres the screen (LazyVim's ]q/[q also walk Trouble)
map("n", "<leader>j", "<cmd>cnext<cr>zz", { desc = "Next Quickfix (center)" })
map("n", "<leader>k", "<cmd>cprev<cr>zz", { desc = "Prev Quickfix (center)" })
map("n", "<leader>qf", "<cmd>cclose<cr>", { desc = "Close Quickfix" })
map("n", "<leader>qb", "<cmd>quit<cr>", { desc = "Quit Window" })

-- swap places with the window on the left/right; the cursor goes along
local function swap(dir)
  local target = vim.fn.winnr(dir)
  if target == vim.fn.winnr() then
    return
  end
  vim.cmd(target .. "wincmd x") -- exchange; the cursor stays at the old place
  vim.cmd(target .. "wincmd w") -- follow the buffer to its new place
end
map("n", "<leader>wh", function()
  swap("h")
end, { desc = "Swap With Left Window" })
map("n", "<leader>wl", function()
  swap("l")
end, { desc = "Swap With Right Window" })

-- move the window to the far left/right (same as <leader>wH / <leader>wL)
map("n", "<leader>mh", "<C-w>H", { desc = "Move Window Far Left" })
map("n", "<leader>ml", "<C-w>L", { desc = "Move Window Far Right" })

map("n", "<leader>cy", function()
  require("mrscrpt.diagnostics").copy({ line = true })
end, { desc = "Copy Line Diagnostics" })
map("n", "<leader>cY", function()
  require("mrscrpt.diagnostics").copy()
end, { desc = "Copy Buffer Diagnostics" })

-- Hyprland SUPER+V sends Shift+Insert to terminals. Ghostty pastes it itself when
-- the clipboard holds text; with an image-only clipboard it passes the key on
-- (`performable:` binding, for Hermes TUI image paste) — nvim would type
-- "<S-Insert>", so drop it.
map({ "n", "i", "c", "x", "t" }, "<S-Insert>", "<Nop>", { desc = "Ignore Image-only Paste" })
