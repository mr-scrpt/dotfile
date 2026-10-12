-- Copy diagnostics (LSP, linters) of the current buffer to the clipboard,
-- e.g. to paste an error into a chat or an issue. Keys in config/keymaps.lua.
local M = {}

---@param opts? { line?: boolean } only the cursor line
function M.copy(opts)
  opts = opts or {}
  local lnum = opts.line and vim.api.nvim_win_get_cursor(0)[1] - 1 or nil
  local diags = vim.diagnostic.get(0, { lnum = lnum })
  if #diags == 0 then
    local where = opts.line and "on this line" or "in this buffer"
    vim.notify("No diagnostics " .. where, vim.log.levels.INFO, { title = "Copy diagnostics" })
    return
  end
  table.sort(diags, function(a, b)
    return a.lnum < b.lnum or (a.lnum == b.lnum and a.col < b.col)
  end)
  local lines = {}
  for _, d in ipairs(diags) do
    local source = d.source and (" (" .. d.source .. ")") or ""
    lines[#lines + 1] = ("[%s] Line %d: %s%s"):format(vim.diagnostic.severity[d.severity], d.lnum + 1, d.message, source)
  end
  vim.fn.setreg("+", table.concat(lines, "\n"))
  vim.notify(("%d copied"):format(#diags), vim.log.levels.INFO, { title = "Copy diagnostics" })
end

return M
