-- Ctrl+Space is the us/ru layout toggle in Hyprland and never reaches nvim,
-- so LazyVim's treesitter incremental selection moves to Ctrl+N
-- (Ctrl+N again grows the selection, Backspace shrinks it).
return {
  "folke/flash.nvim",
  keys = {
    { "<c-space>", mode = { "n", "o", "x" }, false },
    {
      "<c-n>",
      mode = { "n", "o", "x" },
      function()
        require("flash").treesitter({ actions = { ["<c-n>"] = "next", ["<BS>"] = "prev" } })
      end,
      desc = "Treesitter Incremental Selection",
    },
  },
}
