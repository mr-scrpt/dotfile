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
10x5 to 58x26 terminal cells. So the info column moved every time a terminal opened,
and a small Pokémon used about a quarter of the space the logo had.

**Decision.**

1. **Fixed box.** Centre every sprite in a 54x26 box, the size of Omarchy's own
   logo (`~/.config/omarchy/branding/about.txt`), and tell fastfetch the box
   size. The info column stays where stock fastfetch puts it (column 62), and the
   output is always the same height.
2. **Same size.** Scale each sprite so that its larger side (relative to the box)
   fills 65% of it. Before scaling, sprites filled from 26% to 107% of the box,
   with a median of 48%. After scaling, 709 of 905 fill exactly 65% and the rest
   are larger than that and left as they are: 65% at the 10th percentile and
   the median, 76% at the 90th, 100% at most. Typical factors are 1.35 (median)
   to 1.85 (90th percentile), up to 2.5 for the tiniest sprite. 65% leaves the
   free space the user asked for; `POKEFETCH_FILL` changes it.
3. **No quality loss.** Scaling is nearest neighbour on the sprite's own pixel
   grid. A half-block cell (`▀`/`▄`) holds two pixels, so the script reads the
   ANSI back into pixels, scales them and draws half-blocks again. Colours are
   never mixed and, since the script never scales down, no pixel is lost. With a
   fractional factor some pixels get one cell more than their neighbours; at
   terminal size it is not visible (checked on screenshots against 2x).
   Sprites are never shrunk: kyogre, guzzlord and eternatus do not fit the box
   and are rerolled (902 of 905 fit). After 5 misses, or without `pokego`,
   plain fastfetch runs.

Sprites come from `pokego` (AUR `pokego-bin`: prebuilt release binary, actively
maintained, sprites embedded, about 1 ms per call). The script is Python
(stdlib only): the pixel round-trip is too much for awk, and the whole greeting
still takes about 50 ms. Box size: `POKEFETCH_BOX=WxH`.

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
| Scale by whole factors only (1x/2x/3x) | sizes still vary: at the same 65% cap the box is filled from 33% to 100%, median 50% |
| Smooth (bilinear) scaling | averages neighbouring pixels, so new in-between colours appear at every edge of the pixel art |
| "Sharp" scaling (integer nearest prescale, then area average) | softer edges than nearest; nearest was chosen after a side-by-side comparison |
| Larger sources from PokeAPI/sprites: Pokémon HOME 3D renders 512x512, plain or pixelised (sharpen, 32 colours, 1 px outline) | other artwork: a 3D render, often in another pose (Charizard faces the viewer), not the box icon. The box icons are pixel art drawn at 68x56, and no larger version of them exists. The box icons won the side-by-side comparison |
| Gen 5 Black/White sprites 96x96 (PokeAPI/sprites) | noisy when scaled down to the box; sprites above #649 are fan-made (Smogon) |

**Test.** Run the script in a pty, not through a pipe: fastfetch drops the logo
when stdout is not a tty.

```bash
script -qc pokefetch /dev/null | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' | awk '/┌/{print index($0,"┌")-1; exit}'   # 62
```

To check a given sprite, put a `pokego` shim first on `PATH` that runs
`pokego --name <x> --no-title`. All 905 sprites were checked this way: none goes
past the box, none is off centre by more than one cell, and every sprite read
back from the script's own output gives the same pixels (lossless ANSI ↔ pixel
round-trip).
