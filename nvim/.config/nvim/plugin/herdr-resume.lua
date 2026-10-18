-- Bring nvim back after a herdr server restart (reboot, `herdr server stop`).
--
-- herdr restores layout and cwd, but programs come back as bare shells. Since
-- 0.9.2 a program may report its own resume command; herdr types it into the
-- restored pane's shell (https://herdr.dev/docs/add-herdr-support/). We report
-- `nvim -c 'lua require("persistence").load()'`: persistence.nvim (LazyVim
-- core) saves the session per directory on VimLeavePre, which also fires when
-- herdr ends the pane with SIGTERM/SIGHUP, so files and splits come back.
--
-- Only an nvim typed into the pane's shell reports: walking up from the editor
-- process (past nvim's own TUI process) gives the shell, then the herdr server.
-- An nvim spawned by git, lazygit, yazi or an agent is not the pane's program
-- and must not be resurrected.
-- Quitting nvim releases the pane, so a closed nvim stays closed. Reports run
-- in the background and every failure is ignored.

local env = vim.env
if env.HERDR_ENV ~= "1" or not env.HERDR_PANE_ID or not env.HERDR_BIN_PATH then
  return
end

local function parent_of(pid)
  local stat = io.open("/proc/" .. pid .. "/stat")
  if not stat then
    return nil
  end
  local line = stat:read("*l") or ""
  stat:close()
  -- pid (comm) state ppid ...; comm may contain spaces and parens
  return tonumber(line:match("%) %S+ (%d+)"))
end

local function comm_of(pid)
  local f = io.open("/proc/" .. pid .. "/comm")
  if not f then
    return nil
  end
  local name = f:read("*l")
  f:close()
  return name
end

local shell = parent_of(vim.fn.getpid())
-- nvim 0.10+ runs its TUI and the editor as two processes: the editor (this
-- code) is a child of the `nvim` TUI process, which is the shell's child.
if shell and comm_of(shell) == "nvim" then
  shell = parent_of(shell)
end
local server = shell and parent_of(shell)
if not server or comm_of(server) ~= "herdr" then
  return
end

local SOURCE, AGENT = "mrscrpt:nvim", "nvim"
local RESUME = { "nvim", "-c", 'lua require("persistence").load()' }

-- herdr ignores a report whose seq is not higher than the last one accepted
-- from this source, across nvim restarts too, so use a millisecond clock.
local seq_base = os.time() * 1000
local seq_step = 0
local function seq()
  seq_step = seq_step + 1
  return tostring(seq_base + seq_step)
end

local function herdr(args, wait)
  local cmd = vim.list_extend({ env.HERDR_BIN_PATH, "pane" }, args)
  local ok, job = pcall(vim.system, cmd, { text = true, timeout = 3000 })
  if ok and wait then
    pcall(job.wait, job, 1000)
  end
end

local function report()
  -- pane id first: release-agent in herdr 0.9.5 accepts no other order
  -- (its --help shows options first, the parser does not); report-agent
  -- takes both, so both use the same shape.
  local args = {
    "report-agent", env.HERDR_PANE_ID, "--source", SOURCE, "--agent", AGENT,
    "--state", "idle", "--seq", seq(), "--",
  }
  herdr(vim.list_extend(args, RESUME))
end

local function release()
  -- synchronous: nvim exits right after VimLeave
  herdr({ "release-agent", env.HERDR_PANE_ID, "--source", SOURCE, "--agent", AGENT, "--seq", seq() }, true)
end

local group = vim.api.nvim_create_augroup("herdr_resume", { clear = true })
vim.api.nvim_create_autocmd("VimEnter", { group = group, once = true, callback = report })
vim.api.nvim_create_autocmd("VimLeave", {
  group = group,
  callback = function()
    -- herdr ending the pane (SIGTERM/SIGHUP) sets v:exiting = 1; a user quit
    -- leaves it 0 (measured: :q gives 0, kill -TERM and -HUP give 1).
    if vim.v.exiting ~= 1 then
      release()
    end
  end,
})
