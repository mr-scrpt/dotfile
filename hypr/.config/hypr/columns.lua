-- One or two windows per screen on a scrolling workspace (SUPER + ALT + D).
--
-- The scrolling layout gives every window its own width, and new windows open
-- at scrolling.column_width (0.98 here: one per screen). This toggle switches
-- the width a workspace gives to NEW windows between that and half the screen,
-- and resizes the windows already there once, when it is pressed. After that
-- every window keeps its own width, as usual in scrolling layouts (niri,
-- PaperWM): SUPER + ALT + R / E resize only the focused window, and nothing is
-- re-fitted when you scroll. Dwindle and floating workspaces ignore it.
--
-- The half width is a named window rule (scrolling_width, matched on the
-- workspace). Workspaces in "two" are listed in ~/.local/state/hypr/two-columns
-- (one id per line), so the mode survives config reloads and reboots.

local paths = require("default.hypr.paths")

local M = {}

local HALF = 0.5
local STATE_DIR = paths.state_home .. "/hypr"
local STATE_FILE = STATE_DIR .. "/two-columns"

local two = {} -- workspace id (string) -> true
local rules = {} -- workspace id (string) -> window rule handle

local function load()
  local file = io.open(STATE_FILE, "r")
  if not file then
    return
  end
  for line in file:lines() do
    local id = line:match("^%s*(%d+)%s*$")
    if id then
      two[id] = true
    end
  end
  file:close()
end

local function save()
  os.execute("mkdir -p " .. o.shell_quote(STATE_DIR))
  local file = io.open(STATE_FILE, "w")
  if not file then
    return
  end
  local ids = {}
  for id in pairs(two) do
    ids[#ids + 1] = id
  end
  table.sort(ids, function(a, b)
    return tonumber(a) < tonumber(b)
  end)
  for _, id in ipairs(ids) do
    file:write(id, "\n")
  end
  file:close()
end

local function set_rule(id, enabled)
  if rules[id] then
    rules[id]:set_enabled(enabled)
  elseif enabled then
    rules[id] = hl.window_rule({
      name = "two-columns-" .. id,
      match = { workspace = id },
      scrolling_width = HALF,
    })
  end
end

local function one()
  local width = hl.get_config("scrolling.column_width")
  return type(width) == "number" and width or 0.98
end

function M.toggle()
  local workspace = hl.get_active_workspace()
  if not workspace or workspace.special then
    return
  end
  if workspace.tiled_layout ~= "scrolling" then
    hl.exec_cmd('omarchy-notification-send -g 󰝥 -t 3000 "Two windows per screen works on the scrolling layout only"')
    return
  end

  local id = tostring(workspace.id)
  local on = not two[id]
  two[id] = on or nil
  set_rule(id, on)
  save()
  hl.dispatch(hl.dsp.layout(string.format("colresize all %.3f", on and HALF or one())))
  hl.exec_cmd(on and 'omarchy-notification-send -g 󰕴 -t 2000 "Two windows per screen"'
    or 'omarchy-notification-send -g 󰖯 -t 2000 "One window per screen"')
end

o.bind_expressions[M.toggle] = 'require("hypr.columns").toggle'

load()
for id in pairs(two) do
  set_rule(id, true)
end

return M
