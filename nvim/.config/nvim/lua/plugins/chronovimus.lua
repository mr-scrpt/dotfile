-- Own plugin mr-scrpt/chronovimus: per-window history of visited files, like
-- a browser's back/forward. Replaces LazyVim's H/L (cycle through open
-- buffers in list order). Loaded at startup: it records every file opened.
return {
  "mr-scrpt/chronovimus",
  lazy = false,
  dependencies = { "folke/snacks.nvim" }, -- picker for the history list
  opts = {},
  keys = {
    { "H", "<cmd>HistoryBack<cr>", desc = "Back in File History" },
    { "L", "<cmd>HistoryForward<cr>", desc = "Forward in File History" },
    { "<leader>bl", "<cmd>HistoryList<cr>", desc = "File History (window)" },
  },
}
