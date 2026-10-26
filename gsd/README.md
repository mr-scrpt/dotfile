# gsd

Editor keys for gsd-pi (`@opengsd/gsd-pi`, command `gsd`). Restart `gsd` to
apply a change.

Shared directory: gsd writes auth, sessions, settings and its bundled
extensions into `~/.gsd/agent`, so only our two files are linked:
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
