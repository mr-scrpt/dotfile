-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

local omarchy_gdk_scale = 2
local omarchy_monitor_scale = "auto"

hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })

-- Monitors are matched by EDID description (`desc:` prefix match), not by
-- connector, so swapping cables between DP ports changes nothing.
--
-- Main monitor (ASUS PA279CDV, 27" 3840x2160 @ 1.5 = 2560x1440 logical) is
-- always on. Big monitor (AORUS FO48U 3840x2160 @ 1) is OFF by default and
-- toggled from the bar widget `mr.big-monitor` or with
-- `omarchy-big-monitor on|off|toggle`. The flag lives in XDG_RUNTIME_DIR, so
-- every reboot starts with it off.
--
-- Workspaces: with one monitor everything lives on the main one; with the big
-- one on, workspaces 1-5 stay on the main monitor and 6-10 go to the big one.
-- Keep `big` in sync with OUTPUT in ~/.local/bin/omarchy-big-monitor.
local main = "desc:ASUSTek COMPUTER INC PA279CDV"
local big = "desc:GIGA-BYTE TECHNOLOGY CO. LTD. AORUS FO48U"

local runtime_dir = os.getenv("XDG_RUNTIME_DIR")
if runtime_dir == nil or runtime_dir == "" then runtime_dir = "/tmp" end

local function file_exists(path)
  local file = io.open(path, "r")
  if file then file:close() return true end
  return false
end

local big_monitor_on = file_exists(runtime_dir .. "/omarchy-big-monitor-enabled")

if big_monitor_on then
  -- Big on top, main below it, centered: (3840 - 2560) / 2 = 640.
  hl.monitor({ output = big, mode = "preferred", position = "0x0", scale = 1 })
  hl.monitor({ output = main, mode = "preferred", position = "640x2160", scale = 1.5 })
else
  hl.monitor({ output = big, disabled = true })
  hl.monitor({ output = main, mode = "preferred", position = "0x0", scale = 1.5 })
end

for ws = 1, 10 do
  hl.workspace_rule({ workspace = tostring(ws), monitor = (big_monitor_on and ws > 5) and big or main })
end
