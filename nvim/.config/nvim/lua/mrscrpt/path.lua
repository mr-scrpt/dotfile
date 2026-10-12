-- Copy a path of a file or directory to the system clipboard.
-- One picker for every caller: <leader><C-s> in a buffer (config/keymaps.lua)
-- and Y in neo-tree (plugins/neo-tree.lua).
local M = {}

---@param path? string file or directory; defaults to the current buffer
function M.copy(path)
  local buf = not path and vim.api.nvim_get_current_buf() or nil
  path = path or vim.api.nvim_buf_get_name(0)
  if path == "" or (buf and vim.bo[buf].buftype ~= "") then
    vim.notify("This buffer is not a file", vim.log.levels.WARN, { title = "Copy path" })
    return
  end
  path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))

  -- same root as LazyVim's <leader>ff (LSP root, then .git/lua, then cwd);
  -- for a tree node without a buffer, LazyVim's marker step only
  local root = buf and LazyVim.root.get({ buf = buf }) or vim.fs.root(path, { ".git", "lua" })
  local name = vim.fs.basename(path)
  local ext = vim.fn.fnamemodify(name, ":e")

  local items = {
    { "Absolute", path },
    { "Project", root and vim.fs.relpath(root, path) },
    { "Cwd", vim.fs.relpath(vim.fn.getcwd(), path) },
    { "Home", vim.fn.fnamemodify(path, ":~") },
    { "Name", name },
    { "Name without extension", ext ~= "" and vim.fn.fnamemodify(name, ":r") or nil },
    { "Extension", ext ~= "" and ext or nil },
  }
  items = vim.tbl_filter(function(item)
    return item[2] ~= nil and item[2] ~= "" and item[2] ~= "."
  end, items)

  vim.ui.select(items, {
    prompt = "Copy path",
    format_item = function(item)
      return ("%-24s %s"):format(item[1], item[2])
    end,
  }, function(item)
    if item then
      vim.fn.setreg("+", item[2])
      vim.notify(item[2], vim.log.levels.INFO, { title = "Copied " .. item[1]:lower() .. " path" })
    end
  end)
end

return M
