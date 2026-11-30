# nvim

Our additions on top of Omarchy's LazyVim (`omarchy-nvim` seeds `~/.config/nvim`
from `/etc/skel`). Shared package: Omarchy migrations, `:LazyExtras` and lazy.nvim
write into that directory, so only our own files live here, linked one by one.

| file | what |
|------|------|
| `lua/config/keymaps.lua` | global keys (replaces the stock 3-line stub), see "Keys" below |
| `lua/mrscrpt/path.lua` | the copy-path picker: absolute / project / cwd / home / name / name without ext / ext; project root = LazyVim's root (same as `<leader>ff`) |
| `lua/mrscrpt/diagnostics.lua` | copy diagnostics as `[ERROR] Line N: message (source)`; jump to a diagnostic and show it as virtual lines until the cursor leaves the line (`:h diagnostic-on-jump-example`) |
| `lua/mrscrpt/imports.lua` | `<leader>ci` import each unresolved name, picker when several modules export it (local first); `<leader>cf` re-import what a move outside nvim broke |
| `lua/mrscrpt/comments.lua` | `<leader>cc` remove all comments (treesitter); keeps shebang and tool directives (`@ts-*`, `eslint-disable`, `prettier-ignore`, `/// <reference>`); one undo step |
| `lua/plugins/lsp.lua` | LSP keys, appended in an `opts` function (see "Where keys go"); inlay hints off by default |
| `lua/plugins/flash.lua` | treesitter incremental selection on `Ctrl+N` (`Ctrl+N` grows, `Backspace` shrinks) instead of LazyVim's `Ctrl+Space`, which is the layout toggle |
| `lua/plugins/current-coder.lua` | own plugin mr-scrpt/current_coder.nvim: `<leader>oo`/`oh`/`ol` show the current file at the same line in the next/left/right window; with one editor window a split opens, never a third |
| `lua/plugins/chronovimus.lua` | own plugin mr-scrpt/chronovimus: `H`/`L` back/forward through files visited in this window (instead of LazyVim's cycling through open buffers), `<leader>bl` that history in a picker |
| `lua/plugins/bufferline.lua` | no buffer tabs row at the top |
| `lua/plugins/neo-tree.lua` | explorer as a float: `<leader>e` float, `<leader>E` right panel; in tree `Y` copy-path picker, `l` focus preview, `P` float preview, `o` system open, `R` grug-far in dir, `b` buffers float; size/date/type columns appear as the window widens |
| `lua/plugins/neo-tree-fav.lua` | own plugin mr-scrpt/neo-tree-fav: `F` in tree toggles a favorite (⭐), `<leader>F` favorites float, Favorites tab in the source bar; lists per project in `~/.local/state/nvim/neo-tree-fav/` |
| `lua/plugins/neo-tree-missing-file.lua` | neo-tree opens normally when the current file was renamed/moved/deleted outside nvim: the nearest still-existing folder of its path is highlighted, or the project root if nothing is left (stock: "ENOENT" + empty tree, upstream neo-tree#758). Wraps neo-tree's internal `get_path_to_reveal` — see "Checks" |
| `lua/plugins/markdown.lua` | render-markdown.nvim: rendered headings/tables/code in the buffer, `<leader>um` toggle |
| `plugin/clipboard.lua` | `y`/`d`/`x`/`p` use vim's registers only; the system clipboard is reached on purpose (keys below, mouse selection) |
| `plugin/mouse-copy.lua` | releasing a mouse selection (drag, double/triple click) copies it to the clipboard, like herdr/Ghostty (`clipboard=autoselect` is unimplemented, neovim#2325; mapping from `:h faq`) |
| `plugin/numbers.lua` | relative line numbers (Omarchy's `options.lua` turns LazyVim's default off); `<leader>uL` toggles |
| `plugin/autoformat.lua` | format on save (Omarchy's `options.lua` sets `vim.g.autoformat = false`, LazyVim's default is on): prettier via conform (project's `.prettierrc`, its own `node_modules` prettier first), stylua, shfmt, eslint fixes where an eslint config exists; `<leader>uf` / `<leader>uF` toggle globally / per buffer |
| `plugin/spell.lua` | `spelllang = en,ru,uk` (LazyVim spell-checks markdown in English only). Russian from Vim's mirror; Ukrainian built by `nvim-spell-uk` (package `bin`) from the current brown-uk dictionary, because Vim's `uk.utf-8.spl` (2019) lacks everyday words (налаштування, застосунок, вебсайт) and the ʼ/’ apostrophe |
| `plugin/herdr-resume.lua` | nvim comes back after a herdr restart/reboot with its files and splits: reports `nvim -c 'lua require("persistence").load()'` to herdr as the pane's resume command (herdr ≥ 0.9.2), persistence.nvim (LazyVim core) restores the per-directory session. Only an nvim started from the pane's shell reports; `:q` releases the pane, so a closed nvim stays closed. Shows up as `nvim` in herdr's agent list |

## Keys (ours, on top of LazyVim)

- `Ctrl+S` save all modified files (LazyVim: current only). After a move in
  neo-tree, LSP fixes imports in other files without saving them — this saves them too.
- `<leader><C-s>` copy a path of the current file (picker).
- Clipboard: `<leader>y` / `<leader>Y` copy, visual `<leader>xx` cut, `<leader>XX`
  cut line(s); paste from it with `"+p`. Normal `<leader>xx` stays Trouble's list.
- `K` error under the cursor in a float (`<leader>ck` hover); `<leader>l` / `<leader>h`
  next/prev diagnostic with its text under the line (the Lazy UI is `:Lazy` only);
  `<leader>uv` all diagnostics as lines under the code (toggle);
  `<leader>cy` / `<leader>cY` copy line/buffer diagnostics.
- Inlay hints (grey types after arguments) are off by default; `<leader>uh` (LazyVim)
  toggles them in the current buffer.
- `<leader>cp` format (LazyVim's `<leader>cf`), `<leader>cc` remove all comments
  (LazyVim's codelens run is switched off; codelens display is off anyway).
- TypeScript (vtsls): `<leader>ci` import with choice, `<leader>cI` import all missing,
  `<leader>cu` remove unused, `<leader>cf` fix broken import paths.
- `Alt+H` / `Alt+L` older/newer change; visual `gy` yank + comment;
  `<leader>j` / `<leader>k` quickfix next/prev centred, `<leader>qf` close quickfix,
  `<leader>qb` quit window.
- Windows: `<leader>wh` / `<leader>wl` swap with the left/right window (cursor follows),
  `<leader>mh` / `<leader>ml` move to the far left/right, `<leader>oo/oh/ol` file into a
  neighbouring window.
- `H` / `L` file history, `<leader>bl` history list; `[b` / `]b` cycle buffers.

## Where keys go

LazyVim's documented places, one per kind:

- global keys and overrides of LazyVim defaults: `lua/config/keymaps.lua`, plain
  `vim.keymap.set` (LazyVim loads it right after its own defaults, so ours win;
  never `LazyVim.safe_keymap_set` — it skips keys a plugin spec manages);
- a plugin's keys: that plugin's spec, `keys = { ... }` (`{ "<lhs>", false }` disables one);
- LSP keys: `nvim-lspconfig` → `opts.servers["*"].keys` (all servers) or
  `opts.servers.<name>.keys`, with `has = "<method>"`. Only the literal `["*"]`
  list is appended across specs (`opts_extend = { "servers.*.keys" }`); a static
  `servers.vtsls.keys` table **replaces** the TypeScript extra's own keys, so
  `lua/plugins/lsp.lua` appends in an `opts` function;
- our own functions: `lua/mrscrpt/*.lua`, required from the key, so they load on first use.

LSP navigation is LazyVim's own (`gd` definition, `gr` references, `gI`, `gy`, `gD`);
it exists only in buffers where a language server is attached.

## Extras

Enabled through `:LazyExtras`, stored in the stock `lazyvim.json` (not in the
repo): `editor.neo-tree`, `lang.typescript` (vtsls), `linting.eslint`,
`formatting.prettier`. Mason installs their servers on the next start.

TypeScript server: LazyVim 16 offers vtsls (default) or `tsc` (TypeScript 7's
native `tsc --lsp`, renamed from tsgo in 16.0.1). vtsls stays: `tsc --lsp`
exists only from TS 7, while most projects here pin TS 5.x; vtsls serves both,
and LazyVim's TS keys (`gD` source definition, `gR` file references, `<leader>cM`,
`<leader>cD`) are defined for vtsls only.

## Install / restore

    rm ~/.config/nvim/lua/config/keymaps.lua   # stock stub, replaced by ours
    stow --no-folding -t ~ nvim
    jq --indent 2 '.extras = (.extras + ["lazyvim.plugins.extras.editor.neo-tree","lazyvim.plugins.extras.lang.typescript","lazyvim.plugins.extras.linting.eslint","lazyvim.plugins.extras.formatting.prettier"] | unique)' ~/.config/nvim/lazyvim.json > /tmp/lazyvim.json && mv /tmp/lazyvim.json ~/.config/nvim/lazyvim.json
    nvim --headless -u NONE +'lua require("nvim.spellfile").config({confirm=false}); require("nvim.spellfile").get("ru")' +'sleep 20' +qa
    nvim-spell-uk   # Ukrainian spell file from brown-uk (package bin); re-run to pick up a new release

Configure through `opts`/`keys` only; a `config` field replaces LazyVim's and
drops its handlers.

`omarchy-nvim-refresh` moves `~/.config/nvim` to a backup, links included —
run the steps above again after it.

## Checks

After a neo-tree update, the missing-file fix must still be applied (it relies
on neo-tree's internal `sources.manager.get_path_to_reveal`); this prints `true`:

    nvim --headless "+lua require('lazy').load({ plugins = { 'neo-tree.nvim' } }); io.stdout:write(tostring(require('neo-tree.sources.manager')._missing_file_wrapped), '\n')" +qa

If neo-tree#758 is closed as fixed, delete `lua/plugins/neo-tree-missing-file.lua`.
