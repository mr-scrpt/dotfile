-- Own plugin mr-scrpt/current_coder.nvim: open the current file, at the same
-- cursor, in a neighbouring window. Its setup() keys are switched off and
-- declared here instead, so the plugin loads on the first press.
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
