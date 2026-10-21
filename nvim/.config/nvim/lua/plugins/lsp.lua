-- LSP keys (LazyVim 15+): nvim-lspconfig opts.servers["*"].keys for every
-- server, opts.servers.<name>.keys for one server.
-- Only servers["*"].keys is appended across specs (opts_extend
-- "servers.*.keys" matches the literal "*" key). A static
-- servers.vtsls.keys table here would REPLACE the TypeScript extra's own list
-- (gD source definition, gR, <leader>cM/cD/cV), so per-server keys are
-- appended in an opts function instead.
local function add(opts, server, keys)
  local s = opts.servers[server]
  if not s then
    return -- server not enabled by any extra; do not switch it on from here
  end
  s.keys = s.keys or {}
  vim.list_extend(s.keys, keys)
end

return {
  "neovim/nvim-lspconfig",
  opts = function(_, opts)
    -- Inlay hints (grey type text after arguments/variables) are off by default:
    -- they eat line width. LazyVim's <leader>uh toggles them in the current buffer.
    opts.inlay_hints = opts.inlay_hints or {}
    opts.inlay_hints.enabled = false

    add(opts, "*", {
      -- K shows the error under the cursor (as before); hover moves to <leader>ck
      {
        "K",
        function()
          vim.diagnostic.open_float({ source = true, header = "", prefix = "" })
        end,
        desc = "Line Diagnostics (float)",
      },
      { "<leader>ck", vim.lsp.buf.hover, desc = "Hover", has = "hover" },
      -- <leader>cc is "remove all comments" (config/keymaps.lua); LazyVim's
      -- codelens run would shadow it in LSP buffers (codelens display is off)
      { "<leader>cc", false, mode = { "n", "x" } },
    })
    add(opts, "vtsls", {
      -- next to LazyVim's <leader>co organize / <leader>cM add missing imports
      { "<leader>cu", LazyVim.lsp.action["source.removeUnused.ts"], desc = "Remove Unused Code" },
      { "<leader>cI", LazyVim.lsp.action["source.addMissingImports.ts"], desc = "Add Missing Imports" },
      {
        "<leader>ci",
        function()
          require("mrscrpt.imports").import_missing()
        end,
        desc = "Import Missing (ask module)",
      },
      {
        "<leader>cf",
        function()
          require("mrscrpt.imports").fix_broken()
        end,
        desc = "Fix Broken Import Paths",
      },
    })
  end,
}
