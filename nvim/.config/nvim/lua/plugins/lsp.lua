-- LSP keys (LazyVim 15+): nvim-lspconfig opts.servers["*"].keys for every
-- server, opts.servers.<name>.keys for one server. LazyVim appends these
-- lists (opts_extend "servers.*.keys"), so the extras' own keys stay.
return {
  "neovim/nvim-lspconfig",
  opts = {
    servers = {
      ["*"] = {
        keys = {
          -- K stays LazyVim's hover; this is the old second key for it
          { "<leader>ck", vim.lsp.buf.hover, desc = "Hover", has = "hover" },
        },
      },
      vtsls = {
        keys = {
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
        },
      },
    },
  },
}
