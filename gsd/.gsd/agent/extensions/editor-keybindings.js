// Hands ~/.gsd/agent/keybindings.json to the editor.
//
// gsd-pi 1.22 loads the file into its own KeybindingsManager but never calls
// setKeybindings(), so the input editor keeps pi-tui's built-in defaults and
// every tui.editor.* override is ignored (upstream pi-mono does the call in
// interactive-mode.ts). Once gsd installs its own manager globally, this
// extension sees an agent-core instance and steps aside.
import { getKeybindings, setKeybindings } from "@gsd/pi-tui";
import { KeybindingsManager } from "@gsd/agent-core";

export default function editorKeybindings() {
  if (getKeybindings() instanceof KeybindingsManager) return;
  setKeybindings(KeybindingsManager.create());
}
