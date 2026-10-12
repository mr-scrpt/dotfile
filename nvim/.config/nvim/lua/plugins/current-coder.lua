-- Own plugin mr-scrpt/current_coder.nvim: show the current file, at the same
-- cursor and scroll, in a neighbouring window. One editor window -> a split
-- opens on that side; two or more -> never a new one. Its setup() keys are
-- switched off and declared here, so the plugin loads on the first press.
return {
  {
    "mr-scrpt/current_coder.nvim",
    opts = {
      keymaps = { copy_to_next = false, copy_to_left = false, copy_to_right = false },
    },
    keys = {
      { "<leader>oo", function() require("current_coder").copy_to_next() end, desc = "Open File in Next Window" },
      { "<leader>oh", function() require("current_coder").copy_to_left() end, desc = "Open File in Left Window" },
      { "<leader>ol", function() require("current_coder").copy_to_right() end, desc = "Open File in Right Window" },
    },
  },
  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>o", group = "open in window" } } },
  },
}
