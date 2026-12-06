# omarchy — shell.json, menu extensions, bar plugins mr.big-monitor / mr.local-llm

Both bar icons are proper plugins (`~/.config/omarchy/plugins/<id>/manifest.json + Widget.qml`)
built on `BarWidget` + `BarIconButton`, so they get the stock icon slot/canvas/font and
theme colours for free. Toggle look = stock indicators: `useActiveColor: false` +
`dimmed: !on` (never `active: true` alone — that paints the icon in `bar.urgent`, red).

## mr.local-llm — llama.cpp model state

`llama-local-status` JSON -> dim (off) / blinking (loading) / green (ready).
Left click `hermes-local-launch`, right click `llama-local-status toggle`.

## mr.big-monitor — big monitor (AORUS FO48U) on/off from the bar

```
omarchy/.config/omarchy/plugins/mr.big-monitor/  # bar widget (manifest.json + Widget.qml)
bin/.local/bin/omarchy-big-monitor                # on|off|toggle|status: flag + hyprctl reload
hypr/.config/hypr/monitors.lua                    # reads the flag, sets monitors + workspace rules
```

Flag: `$XDG_RUNTIME_DIR/omarchy-big-monitor-enabled` -> off after every reboot.

Monitors are matched by EDID description (`desc:` in Hyprland, `description`
prefix in the widget), never by connector name, so moving a cable to another
port changes nothing. Main = ASUS PA279CDV (always on), big = AORUS FO48U.

Workspaces are Omarchy's per-monitor ones (`default/hypr/monitor-workspaces.lua`):
every physical monitor has its own 1-10 (a block of ten Hyprland ids, assigned in
`~/.local/state/omarchy/monitor-workspaces`), SUPER + digit acts on the focused
monitor. Big monitor on -> it sits on top, the main one below, centered.

Bar entry `{"id": "mr.big-monitor"}` sits in `bar.layout.right` before `omarchy.monitor`.
Check: `omarchy plugin list | grep big-monitor` -> enabled.
