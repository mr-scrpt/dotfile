-- Import every unresolved name in the buffer ("Cannot find name 'X'"), one
-- at a time: one candidate module is applied at once, several are offered in
-- a picker with local paths first. Works with any server that returns
-- "Add import from ..." quickfixes (vtsls; key in plugins/lsp.lua).
-- LazyVim's <leader>cM (source.addMissingImports.ts) imports everything
-- without asking; this is the variant that asks when the module is ambiguous.
local M = {}

local ns = vim.api.nvim_create_namespace("mrscrpt.imports")

local function is_local(title)
  return title:find("from [\"']%.") ~= nil
end

local function is_import(action)
  local t = action.title or ""
  -- "Add all missing imports" is the whole-file fix, not one module
  return t:find("[Ii]mport") ~= nil and not t:find("^Add all")
end

---@param client vim.lsp.Client
local function apply(client, action, buf, done)
  local function run(a)
    if a.edit then
      vim.lsp.util.apply_workspace_edit(a.edit, client.offset_encoding)
    end
    if a.command then
      client:exec_cmd(type(a.command) == "table" and a.command or a, { bufnr = buf })
    end
    done()
  end
  if not action.edit and not action.command and client:supports_method("codeAction/resolve") then
    client:request("codeAction/resolve", action, function(err, resolved)
      vim.schedule(function()
        run((not err and resolved) or {})
      end)
    end, buf)
  else
    run(action)
  end
end

function M.import_missing()
  local buf = vim.api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/codeAction" })[1]
  if not client then
    vim.notify("No language server with code actions here", vim.log.levels.WARN, { title = "Import" })
    return
  end

  -- one task per name; an extmark keeps its position while imports are added above
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local tasks, seen = {}, {}
  for _, d in ipairs(vim.diagnostic.get(buf)) do
    local name = d.message:match("^Cannot find name '([^']+)'")
    local lsp = d.user_data and d.user_data.lsp
    if name and lsp and not seen[name] then
      seen[name] = true
      local mark = vim.api.nvim_buf_set_extmark(buf, ns, d.lnum, d.col, { end_row = d.end_lnum, end_col = d.end_col })
      tasks[#tasks + 1] = { name = name, lsp = lsp, mark = mark }
    end
  end
  if #tasks == 0 then
    vim.notify("No unresolved names", vim.log.levels.INFO, { title = "Import" })
    return
  end

  local imported, i = {}, 0
  local function next_task()
    i = i + 1
    local task = tasks[i]
    if not task then
      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
      local msg = #imported > 0 and table.concat(imported, ", ") or "nothing"
      vim.notify(msg, vim.log.levels.INFO, { title = "Imported" })
      return
    end
    local m = vim.api.nvim_buf_get_extmark_by_id(buf, ns, task.mark, { details = true })
    local range = {
      start = { line = m[1], character = m[2] },
      ["end"] = { line = m[3].end_row, character = m[3].end_col },
    }
    local diag = vim.tbl_extend("force", task.lsp, { range = range })
    local params = {
      textDocument = { uri = vim.uri_from_bufnr(buf) },
      range = range,
      context = { only = { "quickfix" }, diagnostics = { diag } },
    }
    -- request() flushes our previous edit to the server first
    client:request("textDocument/codeAction", params, function(err, actions)
      vim.schedule(function()
        local cands = vim.tbl_filter(is_import, (not err and actions) or {})
        if #cands == 0 then
          return next_task()
        end
        table.sort(cands, function(a, b)
          if is_local(a.title) ~= is_local(b.title) then
            return is_local(a.title)
          end
          return a.title < b.title
        end)
        local function pick(action)
          if not action then
            return next_task()
          end
          imported[#imported + 1] = task.name
          apply(client, action, buf, next_task)
        end
        if #cands == 1 then
          return pick(cands[1])
        end
        vim.ui.select(cands, {
          prompt = "Import '" .. task.name .. "'",
          format_item = function(a)
            return a.title
          end,
        }, pick)
      end)
    end, buf)
  end

  next_task()
end

return M
