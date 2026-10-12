# nvim

Our additions on top of Omarchy's LazyVim (`omarchy-nvim` seeds `~/.config/nvim`
from `/etc/skel`). Shared package: Omarchy migrations, `:LazyExtras` and lazy.nvim
write into that directory, so only our own files live here, linked one by one.

| file | what |
|------|------|
| `lua/config/keymaps.lua` | global keys (replaces the stock 3-line stub): `<leader><C-s>` copy a path of the current file |
| `lua/mrscrpt/path.lua` | the copy-path picker: absolute / project / cwd / home / name / name without ext / ext; project root = LazyVim's root (same as `<leader>ff`) |
| `lua/plugins/neo-tree.lua` | explorer as a float: `<leader>e` float, `<leader>E` right panel; in tree `Y` copy-path picker, `l` focus preview, `P` float preview, `o` system open, `R` grug-far in dir, `b` buffers float; size/date/type columns appear as the window widens |
| `lua/plugins/neo-tree-fav.lua` | own plugin mr-scrpt/neo-tree-fav: `F` in tree toggles a favorite (⭐), `<leader>F` favorites float, Favorites tab in the source bar; lists per project in `~/.local/state/nvim/neo-tree-fav/` |
| `lua/plugins/markdown.lua` | render-markdown.nvim: rendered headings/tables/code in the buffer, `<leader>um` toggle |
| `plugin/mouse-copy.lua` | releasing a mouse selection (drag, double/triple click) copies it to the clipboard, like herdr/Ghostty (`clipboard=autoselect` is unimplemented, neovim#2325; mapping from `:h faq`) |
| `plugin/spell.lua` | `spelllang = en,ru` (LazyVim spell-checks markdown in English only) |

## Where keys go

LazyVim's documented places, one per kind:

- global keys and overrides of LazyVim defaults: `lua/config/keymaps.lua`, plain
  `vim.keymap.set` (LazyVim loads it right after its own defaults, so ours win;
  never `LazyVim.safe_keymap_set` — it skips keys a plugin spec manages);
- a plugin's keys: that plugin's spec, `keys = { ... }` (`{ "<lhs>", false }` disables one);
- LSP keys: `nvim-lspconfig` → `opts.servers["*"].keys` (all servers) or
  `opts.servers.<name>.keys`, with `has = "<method>"`;
- our own functions: `lua/mrscrpt/*.lua`, required from the key, so they load on first use.

LSP navigation is LazyVim's own (`gd` definition, `gr` references, `gI`, `gy`, `gD`,
`K`); it exists only in buffers where a language server is attached.

## Extras

Enabled through `:LazyExtras`, stored in the stock `lazyvim.json` (not in the
repo): `editor.neo-tree`, `lang.typescript` (vtsls), `linting.eslint`,
`formatting.prettier`. Mason installs their servers on the next start.

## Install / restore

    rm ~/.config/nvim/lua/config/keymaps.lua   # stock stub, replaced by ours
    stow --no-folding -t ~ nvim
    jq --indent 2 '.extras = (.extras + ["lazyvim.plugins.extras.editor.neo-tree","lazyvim.plugins.extras.lang.typescript","lazyvim.plugins.extras.linting.eslint","lazyvim.plugins.extras.formatting.prettier"] | unique)' ~/.config/nvim/lazyvim.json > /tmp/lazyvim.json && mv /tmp/lazyvim.json ~/.config/nvim/lazyvim.json
    nvim --headless -u NONE +'lua require("nvim.spellfile").config({confirm=false}); require("nvim.spellfile").get("ru")' +'sleep 20' +qa

Configure through `opts`/`keys` only; a `config` field replaces LazyVim's and
drops its handlers.

`omarchy-nvim-refresh` moves `~/.config/nvim` to a backup, links included —
run the steps above again after it.
