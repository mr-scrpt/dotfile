-- No row of buffer tabs at the top (LazyVim's bufferline). Buffers are
-- reached through <leader>, / <leader>fb (picker), H/L (chronovimus history)
-- and [b ]b (cycle, LazyVim's :bprevious/:bnext fallback).
return {
  "akinsho/bufferline.nvim",
  enabled = false,
}
