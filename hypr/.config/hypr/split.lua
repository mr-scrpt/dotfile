-- One or two windows on screen, for the scrolling layout (SUPER + ALT + W).
--
-- Every window is a column on the scrolling tape. "One" is the width from
-- looknfeel.lua (scrolling.column_width, a column fills the screen); "two" is
-- half of it, so the focused window and its neighbour share the screen. The
-- toggle resizes every column of the active workspace, and a window that
-- opens on a workspace in "two" gets the half width too.
--
-- There is no saved state: the mode is read off the windows themselves (a
-- column narrower than three quarters of the screen means "two"), so it
-- survives a config reload and needs no file. SUPER + ALT + R still cycles the
-- width presets for an uneven split (0.62 / 0.38).

local M = {}

local TWO = 0.5

local function one()
  local width = hl.get_config("scrolling.column_width")
  return type(width) == "number" and width or 0.98
end

-- Fraction of the monitor's usable width a window takes.
local function share(window)
  local monitor = window.monitor or hl.get_active_monitor()
  if not monitor or not window.size then
    return 1
  end
  local reserved = monitor.reserved or {}
  local usable = monitor.width / monitor.scale - (reserved.left or 0) - (reserved.right or 0)
  return window.size.x / usable
end

local function is_two(window)
  return share(window) < 0.75
end

local function tiled_scrolling(workspace, window)
  return workspace and not workspace.special and workspace.tiled_layout == "scrolling"
    and window and not window.floating
end

local function resize_all(width)
  hl.dispatch(hl.dsp.layout(string.format("colresize all %.3f", width)))
end

function M.toggle()
  local workspace = hl.get_active_workspace()
  local window = hl.get_active_window()
  if not tiled_scrolling(workspace, window) then
    return
  end
  resize_all(is_two(window) and one() or TWO)
end

o.bind_expressions[M.toggle] = 'require("hypr.split").toggle'

-- A new window on a workspace in "two" opens at half width as well. The mode
-- comes from any other tiled window already there.
hl.on("window.open", function(window)
  local workspace = window and window.workspace
  if not tiled_scrolling(workspace, window) then
    return
  end
  local active = hl.get_active_workspace()
  if not active or active.id ~= workspace.id then
    return
  end
  for _, other in ipairs(hl.get_workspace_windows(workspace.id)) do
    if other.address ~= window.address and not other.floating then
      if is_two(other) then
        resize_all(TWO)
      end
      return
    end
  end
end)

return M
