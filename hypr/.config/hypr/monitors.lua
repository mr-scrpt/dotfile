-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

local omarchy_gdk_scale = 2
local omarchy_monitor_scale = "auto"

hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })

-- Monitors are matched by EDID description (`desc:` prefix match), not by
-- connector, so swapping cables between DP ports changes nothing.
--
-- Main monitor (ASUS ProArt PA279CDV, 26.5" QD-OLED 3840x2160, true 10-bit,
-- 120 Hz over DP 1.4 DSC) is always on. Scale 1.5 = 2560x1440 logical, the
-- same physical UI size as the old 17" monitor at 1.6. Keep 10-bit: the panel
-- is true 10-bit, and both grim and gpu-screen-recorder capture it correctly.
-- Colour: cm = "srgb" pairs with the monitor's factory-calibrated ProArt
-- preset sRGB (OSD Preset > sRGB, or `ddcutil --bus <n> setvcp DC 0x0d`; the
-- monitor stores it). Native/User presets are the full uncalibrated panel
-- gamut and over-saturate sRGB output. Big monitor (AORUS FO48U 3840x2160 @ 1) is OFF by default and
-- toggled from the bar widget `mr.big-monitor` or with
-- `omarchy-big-monitor on|off|toggle`. The flag lives in XDG_RUNTIME_DIR, so
-- every reboot starts with it off.
--
-- Workspaces are per monitor (Omarchy default/hypr/monitor-workspaces.lua): each
-- physical monitor owns a block of ten ids, recorded in
-- ~/.local/state/omarchy/monitor-workspaces, and SUPER + digit picks a slot in
-- the focused monitor's block. No workspace rules here: binding numbers to a
-- monitor would fight that module.
-- Keep `big` in sync with OUTPUT in ~/.local/bin/omarchy-big-monitor.
local main = "desc:ASUSTek COMPUTER INC PA279CDV"
local main_mode = { mode = "3840x2160@120", scale = 1.5, bitdepth = 10, cm = "srgb" }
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
  hl.monitor({ output = main, mode = main_mode.mode, position = "640x2160", scale = main_mode.scale, bitdepth = main_mode.bitdepth, cm = main_mode.cm })
else
  hl.monitor({ output = big, disabled = true })
  hl.monitor({ output = main, mode = main_mode.mode, position = "0x0", scale = main_mode.scale, bitdepth = main_mode.bitdepth, cm = main_mode.cm })
end
