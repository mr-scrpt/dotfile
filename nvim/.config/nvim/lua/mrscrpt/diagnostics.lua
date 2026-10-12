-- Diagnostics helpers. Keys in config/keymaps.lua.
local M = {}

--- Copy diagnostics (LSP, linters) of the current buffer to the system
--- clipboard, e.g. to paste an error into a chat or an issue.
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

local group = vim.api.nvim_create_augroup("mrscrpt.diagnostics.jump", { clear = true })

--- Jump to the next/previous diagnostic and show its full text as virtual
--- lines under that line until the cursor leaves it (`:h
--- diagnostic-on-jump-example`; the old config did this with a timer and the
--- now deprecated vim.diagnostic.goto_next).
---@param count integer 1 next, -1 previous
function M.jump(count)
  vim.diagnostic.jump({
    count = count * vim.v.count1,
    on_jump = function(diagnostic, bufnr)
      if not diagnostic then
        return
      end
      vim.diagnostic.show(
        diagnostic.namespace,
        bufnr,
        { diagnostic },
        { virtual_lines = { current_line = true }, virtual_text = false }
      )
      local line = diagnostic.lnum + 1
      vim.api.nvim_clear_autocmds({ group = group })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
        group = group,
        buffer = bufnr,
        callback = function(ev)
          if ev.event ~= "BufLeave" and vim.api.nvim_win_get_cursor(0)[1] == line then
            return
          end
          -- back to the namespace's normal display (all diagnostics, virtual text)
          vim.diagnostic.show(diagnostic.namespace, bufnr)
          return true -- delete this autocmd
        end,
      })
    end,
  })
end

return M
