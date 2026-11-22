-- neo-tree opens normally when the current buffer's file was renamed, moved or
-- deleted outside nvim. Stock neo-tree takes the buffer's path to reveal it
-- without checking that it exists, scans the folders that are gone, shows
-- "ENOENT: no such file or directory" and an empty tree
-- (upstream nvim-neo-tree/neo-tree.nvim#758, open since 2023; no option for it).
--
-- Behaviour: file exists -> revealed as before. File gone -> the nearest folder
-- of its path that still exists inside the project is revealed. Nothing of it
-- left (or not a disk file: fugitive://, oil:// ...) -> the tree opens at the
-- project root.
--
-- How: every reveal (:Neotree reveal, follow_current_file, LazyVim's
-- <leader>fe, our <leader>e/<leader>E) asks neo-tree's internal
-- sources.manager.get_path_to_reveal for the path, so that one function is
-- wrapped. The wrap happens in an `opts` function because lazy.nvim runs it
-- synchronously right before setup(), i.e. before the command that triggered
-- the load (lazy's "LazyLoad" event is scheduled and would come too late).
-- Internal API: after a neo-tree update run the check in nvim/README.md.
-- Drop this file once #758 is fixed upstream.

local function nearest_existing(path)
  if not path:find("^/") or path:find("^%a[%w+.-]*:") then
    return nil -- not a filesystem path
  end
  local cwd = vim.fn.getcwd()
  while not vim.uv.fs_stat(path) do
    local parent = vim.fs.dirname(path)
    if parent == path then
      return nil
    end
    path = parent
  end
  if path == cwd or not vim.fs.relpath(cwd, path) then
    return nil -- nothing of it left inside the project: open at the root
  end
  return path
end

local function wrap_reveal()
  local manager = require("neo-tree.sources.manager")
  if manager._missing_file_wrapped then
    return
  end
  local original = manager.get_path_to_reveal
  manager.get_path_to_reveal = function(include_terminals)
    local path = original(include_terminals)
    -- the buffers source (include_terminals = true) lists buffers, not the
    -- disk, so a deleted file's buffer stays revealable there
    if not path or include_terminals or vim.uv.fs_stat(path) then
      return path
    end
    return nearest_existing(path)
  end
  manager._missing_file_wrapped = true
end

return {
  "nvim-neo-tree/neo-tree.nvim",
  opts = function()
    wrap_reveal() -- returns nothing: the merged opts stay as they are
  end,
}
