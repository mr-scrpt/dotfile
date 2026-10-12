-- Remove every comment from the current buffer (treesitter "comment" nodes of
-- the buffer's own language). Key in config/keymaps.lua.
-- Kept: shebang and tool directives whose removal changes behaviour
-- (@ts-ignore/@ts-expect-error/@ts-nocheck, eslint-disable, prettier-ignore,
-- /// <reference>, biome-ignore, istanbul/c8 ignore).
-- A comment that owns its lines is removed with them; an inline one is cut
-- together with the spaces before it. One undo step.
local M = {}

local keep = {
  "^#!",
  "@ts%-",
  "eslint%-disable",
  "eslint%-enable",
  "prettier%-ignore",
  "biome%-ignore",
  "^///%s*<reference",
  "istanbul ignore",
  "c8 ignore",
}

local function kept(text)
  for _, pat in ipairs(keep) do
    if text:find(pat) then
      return true
    end
  end
  return false
end

function M.remove_all()
  local buf = vim.api.nvim_get_current_buf()
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    vim.notify("No treesitter parser for this buffer", vim.log.levels.WARN, { title = "Remove comments" })
    return
  end
  local ok, query = pcall(vim.treesitter.query.parse, parser:lang(), "(comment) @comment")
  if not ok then
    vim.notify("This language has no comment nodes", vim.log.levels.WARN, { title = "Remove comments" })
    return
  end

  local ranges = {}
  local root = parser:parse()[1]:root()
  for _, node in query:iter_captures(root, buf) do
    if not kept(vim.treesitter.get_node_text(node, buf)) then
      ranges[#ranges + 1] = { node:range() }
    end
  end
  if #ranges == 0 then
    vim.notify("No comments to remove", vim.log.levels.INFO, { title = "Remove comments" })
    return
  end

  -- bottom-up, right-to-left so earlier ranges stay valid
  table.sort(ranges, function(a, b)
    return a[1] > b[1] or (a[1] == b[1] and a[2] > b[2])
  end)
  for _, r in ipairs(ranges) do
    local sr, sc, er, ec = r[1], r[2], r[3], r[4]
    local first = vim.api.nvim_buf_get_lines(buf, sr, sr + 1, false)[1] or ""
    local last = vim.api.nvim_buf_get_lines(buf, er, er + 1, false)[1] or ""
    local before, after = first:sub(1, sc), last:sub(ec + 1)
    if before:match("^%s*$") and after:match("^%s*$") then
      vim.api.nvim_buf_set_lines(buf, sr, er + 1, false, {})
    else
      -- inline: also drop the whitespace between code and the comment
      local trimmed = #before - #(before:match("%s*$"))
      vim.api.nvim_buf_set_text(buf, sr, after:match("^%s*$") and trimmed or sc, er, ec, {})
    end
  end
  vim.notify(("%d removed"):format(#ranges), vim.log.levels.INFO, { title = "Remove comments" })
end

return M
