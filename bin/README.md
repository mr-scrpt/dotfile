# bin — own scripts in ~/.local/bin

Shared directory (mise and other tools also install there): stow links the
scripts one by one. The one-line summary of every script is in the root
README's package table; scripts whose design needed a decision are described
here.

## pokefetch — terminal greeting with a Pokémon

The last line of `fish/.config/fish/config.fish` runs `pokefetch` instead of
`fastfetch`. It runs fastfetch with the stock Omarchy config
(`/etc/fastfetch/config.jsonc`), with a random Pokémon in place of the Omarchy logo.

**Problem.** The sprite tools crop every sprite to its own outline. The sprites
in pokesprite all use the same 68x56 px canvas, but after cropping they range from
10x5 to 58x26 terminal cells. So the info column moved every time a terminal opened.

**Decision.** Centre every sprite in a fixed 54x26 box, the size of Omarchy's
own logo (`~/.config/omarchy/branding/about.txt`), and tell fastfetch the box
size. The info column stays where stock fastfetch puts it (column 62), and the
output is always the same height. 902 of 905 sprites fit; kyogre, guzzlord and
eternatus are rerolled, and after 5 misses plain fastfetch runs. Without
`pokego` it also runs plain fastfetch.

Sprites come from `pokego` (AUR `pokego-bin`: prebuilt release binary, actively
maintained, sprites embedded, about 1 ms per call). Box size: `POKEFETCH_BOX=WxH`.

**fastfetch details the script relies on** (2.70, `src/logo/logo.c`):

- for text logos (`--file-raw`), `--logo-width` / `--logo-height` set a
  **minimum** size, not an exact one: a wider sprite still pushes the info right;
- the width **includes** `padding-left`, so the script passes `box + padding-left`
  together with the stock paddings (left 2, right 6, top 2) given explicitly;
- trailing spaces and colour resets in sprite lines count as cells, so the script
  strips them before measuring.

**Rejected:**

| Option | Why not |
|---|---|
| `pokeget`, `krabby`, `pokemon-colorscripts` as they are | no fixed-size or centring option; cropping is hardcoded (pokeget `.trim()`); pokemon-colorscripts unmaintained since 2024-10, its padding MR !13 still open |
| `pokeget … \| fastfetch --file-raw - --logo-width 54 --logo-height 26` | fixed box but the sprite sits top-left, and the 3 large sprites still push the info right |
| Discomanfulanito/pokefetch | centres in width 38 only; larger sprites still push the info right |
| PNG sprites through the kitty graphics protocol (common canvas) | images do not show in herdr panes under Ghostty 1.4.0 (herdr#5985, open) |

**Test.** Run the script in a pty, not through a pipe: fastfetch drops the logo
when stdout is not a tty.

```bash
script -qc pokefetch /dev/null | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' | awk '/┌/{print index($0,"┌")-1; exit}'   # 62
```

To check a given sprite, put a `pokego` shim first on `PATH` that runs
`pokego --name <x> --no-title`. All 905 sprites were checked this way: none goes
past the box, and none is off centre by more than one cell.
