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

--- Re-import everything whose import path broke (file moved/renamed outside
--- nvim, e.g. git mv or yazi): each import statement with "Cannot find module"
--- (TS 2307) is removed, and once the server reports the names it imported
--- as unresolved, vtsls's "add all missing imports" brings them back from
--- their new location. Side-effect imports (`import "./x.css"`) and
--- re-exports (`export ... from`) cannot be restored that way; they are
--- left in place and listed.
function M.fix_broken()
  local buf = vim.api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = buf, name = "vtsls" })[1]
  if not client then
    vim.notify("vtsls is not attached to this buffer", vim.log.levels.WARN, { title = "Fix imports" })
    return
  end
  local ok_parser = pcall(vim.treesitter.get_parser, buf)
  if not ok_parser then
    vim.notify("No treesitter parser for this buffer", vim.log.levels.WARN, { title = "Fix imports" })
    return
  end

  local ranges, skipped, seen = {}, {}, {}
  for _, d in ipairs(vim.diagnostic.get(buf)) do
    if tonumber(d.code) == 2307 then
      local node = vim.treesitter.get_node({ bufnr = buf, pos = { d.lnum, d.col } })
      while node and node:type() ~= "import_statement" and node:type() ~= "export_statement" do
        node = node:parent()
      end
      if node then
        local sr, sc, er, ec = node:range()
        local key = sr .. ":" .. sc
        if not seen[key] then
          seen[key] = true
          local has_clause = false
          for child in node:iter_children() do
            if child:type() == "import_clause" then
              has_clause = true
            end
          end
          if node:type() == "import_statement" and has_clause then
            ranges[#ranges + 1] = { sr, sc, er, ec }
          else
            skipped[#skipped + 1] = sr + 1
          end
        end
      end
    end
  end
  if #ranges == 0 then
    local msg = #skipped > 0 and ("only side-effect imports/re-exports, lines " .. table.concat(skipped, ", "))
      or "no broken import paths"
    vim.notify(msg, vim.log.levels.INFO, { title = "Fix imports" })
    return
  end

  -- bottom-up so earlier ranges stay valid; delete whole lines when the
  -- statement owns them
  table.sort(ranges, function(a, b)
    return a[1] > b[1]
  end)
  for _, r in ipairs(ranges) do
    local last = vim.api.nvim_buf_get_lines(buf, r[3], r[3] + 1, false)[1] or ""
    local first = vim.api.nvim_buf_get_lines(buf, r[1], r[1] + 1, false)[1] or ""
    if first:sub(1, r[2]):match("^%s*$") and last:sub(r[4] + 1):match("^%s*;?%s*$") then
      vim.api.nvim_buf_set_lines(buf, r[1], r[3] + 1, false, {})
    else
      vim.api.nvim_buf_set_text(buf, r[1], r[2], r[3], r[4], {})
    end
  end

  -- wait until the server has re-checked the buffer (its 2307 errors are
  -- gone), then let it add every missing import in one go
  local done = false
  local function finish()
    if done then
      return
    end
    done = true
    LazyVim.lsp.action["source.addMissingImports.ts"]()
    local msg = ("%d import(s) re-added"):format(#ranges)
    if #skipped > 0 then
      msg = msg .. "; not restorable, lines " .. table.concat(skipped, ", ")
    end
    vim.notify(msg, vim.log.levels.INFO, { title = "Fix imports" })
  end
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    buffer = buf,
    callback = function()
      for _, d in ipairs(vim.diagnostic.get(buf)) do
        if tonumber(d.code) == 2307 and not vim.tbl_contains(skipped, d.lnum + 1) then
          return -- not re-checked yet
        end
      end
      vim.schedule(finish)
      return true
    end,
  })
  vim.defer_fn(finish, 5000)
end

return M
