# gsd

Editor keys and herdr session restore for gsd-pi (`@opengsd/gsd-pi`, command
`gsd`). Restart `gsd` to apply a change.

Shared directory: gsd writes auth, sessions, settings and its bundled
extensions into `~/.gsd/agent`, so only our files are linked:
`stow --no-folding -t ~ gsd`. gsd's resource sync on upgrade replaces only the
files it ships and leaves other files in `extensions/` alone.

- `.gsd/agent/keybindings.json`: Ctrl+Backspace / Ctrl+Delete delete a word
  backward / forward. pi-tui parses both keys (Ghostty and herdr send them as
  separate keys) but binds word deletion only to `ctrl+w`, `alt+backspace`,
  `alt+d`, `alt+delete`. A user entry REPLACES the action's default keys, so the
  defaults are repeated in the list. Action ids and defaults are in
  `packages/pi-tui/dist/keybindings.js` of the installed package.
- `.gsd/agent/extensions/editor-keybindings.js`: works around a gsd 1.22 bug.
  gsd reads `keybindings.json` but never passes it to the editor
  (`setKeybindings` is not called, unlike upstream pi-mono), so without this
  file every `tui.editor.*` override is ignored. Once gsd installs its own
  manager the extension does nothing, and it can then be deleted.
- Ctrl+Backspace in the session picker (`/resume`) still deletes a session
  when the search field is empty (`app.session.deleteNoninvasive`). With text in
  the field it deletes a word.

## herdr restore (`.gsd/agent/extensions/herdr-resume.js`)

After a herdr server restart (reboot, `herdr server stop`) a pane that ran
`gsd` comes back as `gsd --session <file>`, the same conversation. herdr has no
gsd integration (`herdr integration status` lists none); this uses herdr's
self-reported resume command (herdr >= 0.9.2), like `nvim/plugin/herdr-resume.lua`.
`/quit` releases the pane, so a closed gsd stays closed.

Why it also strips `HERDR_*` from gsd's environment: gsd talks to Claude Code
through the Agent SDK, which starts a `claude` child per turn
(`CLAUDE_CODE_ENTRYPOINT=sdk-ts`). That child inherits `HERDR_PANE_ID`, and
from the second turn its `SessionStart` has source `resume`, which herdr's
Claude hook accepts. The pane then got restored as `claude --resume <sdk
session>`: a Claude Code chat with gsd's internal prompt instead of gsd
(herdr issue #4919, open at 0.9.5). Without the variables no child can report.

Measured on herdr 0.9.5 / gsd 1.22 (throwaway `herdr --session`):
- Only the pane program reports: `hasUI`, a TTY, not `GSD_HEADLESS`, parent
  chain gsd -> shell -> `herdr`. `gsd headless` and gsd started by an agent stay
  silent.
- herdr still detects gsd's children by process (`cursor-agent` probes at
  startup, `claude` during a turn). While one is detected, herdr ignores
  another agent's report and drops its resume command; it forgets a gone child
  after ~30 s (6 misses x 5 s). Hence every report is repeated 40 s later.
  Kill gsd within ~40 s of a turn and the newest resume command may be missing.
- `/new`, `/resume`, `/fork` report the new session file (`session_switch`).
- Debug: `MRSCRPT_GSD_HERDR_DEBUG=/tmp/gsd-herdr.log gsd` logs every report and
  herdr's reply.

Delete the file once herdr ships a gsd integration or fixes #4919 and stops
treating SDK children as the pane's agent.
