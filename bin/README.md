# bin — own scripts in ~/.local/bin

Shared directory (mise and other tools also install there): stow links the
scripts one by one. The one-line summary of every script is in the root
README's package table; scripts whose design needed a decision are described
here.

## pokefetch — terminal greeting with a Pokémon

The last line of `fish/.config/fish/config.fish` runs `pokefetch` instead of
`fastfetch`. It runs fastfetch with the stock Omarchy config
(`/etc/fastfetch/config.jsonc`), with a random Pokémon in place of the Omarchy logo.

**Problems it solves.**

1. The ready-made sprite tools (pokego, pokeget, pokemon-colorscripts) crop every
   sprite to its own outline: 10x5 to 58x26 terminal cells. The info column
   moved every time a terminal opened, and small Pokémon looked tiny.
2. Those sprites are the Sword/Shield box icons, pixel art drawn at 68x56 px.
   Making them larger by repeating pixels (nearest neighbour) at fractional
   factors turned many of them into pixel mush. No larger version of these icons
   exists.

**Decision.**

1. **Fixed box.** Every sprite is centred in a 54x26 box, the size of Omarchy's
   own logo (`~/.config/omarchy/branding/about.txt`), and fastfetch is told the
   box size. The info column stays where stock fastfetch puts it (column 62), and
   the output is always the same height.
2. **Large source, pixelised once at the final size.** Source: the Pokémon HOME
   renders from [PokeAPI/sprites](https://github.com/PokeAPI/sprites)
   (`sprites/pokemon/other/home/<dex>.png`, 512x512, all 1025 species). Each
   render is cropped to its outline and **shrunk** (Lanczos) straight to the size it
   takes in the box. Then it is sharpened (unsharp mask r=1, 80%), reduced to 32
   colours (median cut), cut to hard transparency and given a 1 px dark outline.
   One text cell (`▀`/`▄`) holds two pixels, so the box is 54x52 pixels.
3. **Same size.** The larger side of every sprite fills 65% of the box (about
   35x34 pixels; `POKEFETCH_FILL` changes it). Measured over all 1025: 65% at the
   median, 63% at the 10th percentile, 54% at the minimum (thin wisps at the edge,
   e.g. smoke, fall away at the transparency cut). No sprite goes past the box, and
   none is off centre by more than one cell.
4. **Built once, cached.** `pokefetch --build` downloads the renders (123 MB,
   `~/.cache/pokefetch/src/`) and writes ready ANSI files
   (`~/.cache/pokefetch/54x26-0.65/NNNN.txt`, 14 MB). That takes about 50 s. The
   greeting only picks a random file, about 70 ms in total with fastfetch.
   On a new machine the first greeting starts the build in the background (lock
   file `.building`, log `build.log`) and shows plain fastfetch until the cache
   is complete. Another box/fill gets its own cache directory, so changing them
   never shows stale sprites.

Needs `python-pillow` for `--build` only (it is in the repos; here it is already
installed as a pyprland dependency). The greeting itself is stdlib Python.

**How the algorithm was chosen.** The user compared, on the same HOME render of
15 Pokémon at the final size: (1) plain area-average downscale — soft and
outline-less, blends into the dark background; (2) the chosen one; (3) pyxelate
(edge-aware downscale, learned 16-colour palette) — the most "hand-drawn" look,
but small details vanish (Pikachu's eyes). Sheets and the script that makes them:
`~/Work/pokefetch/sheet.py` (not in the repo).

**fastfetch details the script relies on** (2.70, `src/logo/logo.c`):

- for text logos (`--file-raw`), `--logo-width` / `--logo-height` set a
  **minimum** size, not an exact one: a wider sprite still pushes the info right;
- the width **includes** `padding-left`, so the script passes `box + padding-left`
  together with the stock paddings (left 2, right 6, top 2) given explicitly;
- trailing spaces and colour resets in sprite lines count as cells, so the
  rendered lines end at the last visible pixel.

**Rejected:**

| Option | Why not |
|---|---|
| `pokeget`, `krabby`, `pokemon-colorscripts`, `pokego` as they are | no fixed-size or centring option; cropping is hardcoded (pokeget `.trim()`); pokemon-colorscripts unmaintained since 2024-10, its padding MR !13 still open |
| `pokeget … \| fastfetch --file-raw - --logo-width 54 --logo-height 26` | fixed box but the sprite sits top-left, and large sprites still push the info right |
| Discomanfulanito/pokefetch | centres in width 38 only; larger sprites still push the info right |
| PNG sprites through the kitty graphics protocol | images do not show in herdr panes under Ghostty 1.4.0 (herdr#5985, open) |
| Box icons (pokego) upscaled by nearest neighbour — the previous version, commit `d93e15c` | fractional factors make many sprites look like pixel mush |
| Box icons, whole-factor or smooth upscaling | whole factors leave sizes uneven (33%–100% of the box); smooth scaling mixes colours |
| Official artwork (Sugimori, 475x475) as the source | paler colours than the HOME renders at this size |
| Gen 5 Black/White sprites 96x96 | noisy when shrunk; sprites above #649 are fan-made (Smogon) |

**Test.** Run the script in a pty, not through a pipe: fastfetch drops the logo
when stdout is not a tty.

```bash
script -qc pokefetch /dev/null | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' | awk '/┌/{print index($0,"┌")-1; exit}'   # 62
```

Fresh-machine path: `XDG_CACHE_HOME=/tmp/x pokefetch` shows plain fastfetch and
starts the background build; when `/tmp/x/pokefetch/.building` is gone, the
next run shows a Pokémon. Checked: the background build gives byte-identical
files to `pokefetch --build`.
