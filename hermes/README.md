# hermes — stow package

Custom Hermes Agent extensions (plugins + skills), linked into `~/.hermes/` with stow.
Bundled Hermes skills stay in `~/.hermes/skills/` unmanaged; only our own live here.

    stow -t ~ hermes                                     # from the repo root
    hermes plugins enable shopping                       # once per machine
    ~/.hermes/hermes-agent/venv/bin/python -m unittest discover -s ~/.hermes/plugins/shopping/tests

## Contents

| path (under ~/.hermes)                     | what                                                                 |
|--------------------------------------------|----------------------------------------------------------------------|
| plugins/shopping/                          | `shop_*` tools + `/shop` + CLI over `~/shopping` research sessions   |
| skills/research/shopping-research/         | workflow skill the agent follows when the user shops for goods in UA |
| patches/*.patch + patches/apply.sh         | local edits to the Hermes checkout, re-applied after `hermes update` |

## Local patches (patches/)

`tui-linux-copy.patch` (TUI, `display.interface: tui`): copy-on-select on Linux — mouse
selection goes to the clipboard on release, like ghostty's `copy-on-select = clipboard`
(upstream keeps it macOS-only; PR NousResearch/hermes-agent#94938) — and Ctrl+Insert copies
the selection, never interrupts (Hyprland SUPER+C sends Ctrl+Insert to terminals).

`tui-linux-paste.patch` (TUI): Ctrl+V and Shift+Insert (= Hyprland SUPER+V in terminals)
run the TUI paste handler, which attaches a clipboard image as `[[ Image N ]]` and pastes
text as before. Stock TUI matched only the raw `\x16`, but Ghostty (modifyOtherKeys) sends
Ctrl+V as `CSI 27;5;118~` and Shift+Insert carried no image, so an image never arrived
(upstream PR NousResearch/hermes-agent#88193 covers Ctrl+V only).
Shift+Insert also needs `keybind = performable:shift+insert=paste_from_clipboard` in the
ghostty config (package `ghostty`): without `performable:` ghostty swallows the key even
when the clipboard has no text. nvim maps `<S-Insert>` to `<Nop>` for the same case.

`tui-linux-wordkill.patch` (TUI): Ctrl+Backspace deletes a word. Ghostty with
modifyOtherKeys (and herdr, which re-encodes keys with libghostty) sends Ctrl+Backspace as
a bare `^H` (0x08) and Backspace as DEL (0x7f); hermes-ink decodes both as backspace
without ctrl, so it deleted one char. `^H` now counts as the word modifier. Ctrl+Delete
(`CSI 3;5~`) already worked.

`hermes update` carries the edit through its autostash. If it reports a conflict or the
behaviour is gone: `~/.hermes/patches/apply.sh` (idempotent; the TUI rebuilds `ui-tui/dist`
on its next launch). Drop a patch once upstream merges the change.

## Plugin layering (plugins/shopping)

    core/fs.py             io primitives: root(), atomic json/jsonl, slugify, err()
    core/http.py           curl GET, headless-Chromium DOM (Cloudflare sites), HTML/JSON/Nuxt helpers
    core/model.py          domain constants (GROUPS/GEO/STATUSES) + SessionPaths layout
    core/sources/<key>/    ONE FOLDER PER SITE (declarative):
        source.yaml          key, title, group, fetch (script|chromium|browser), search URL, order, notes, filters
        fetcher.py           optional: parse_search(page, meta) + search(query, meta) [+ reviews(url) / card(url) / offers]
    core/sources/__init__  registry: scans the folders (+ ~/shopping/.config/sources/), validate()
    core/catalog.py        shop_sources document = registry + data/{geo,reviews}.yaml
    core/sessions.py       topics, sessions, params (incl. user-chosen `sites`), journal, summary
    core/findings.py       finding schema/coercion, URL dedup + merge, resume context
    core/fetch.py          shop_fetch (scripted offers per model; category/condition filters)
    core/candidates.py     shop_candidates (universal shortlist from hotline + e-katalog)
    core/spec.py           STRUCTURE only: spec line → key/value pairs, observe() what a result
                           set contains, evaluate() the model-authored criteria (no unit tables)
    core/plans.py          shop_source_plan: source capabilities, per-site sample, probe & run plans
    core/throttle.py       politeness: per-host delay+jitter, response cache, cooldown after a block
    core/query.py          AND-ish site search: widen a query until the source answers
    core/recon.py          shop_recon: contract (schema+prompt+validate) for the topic-research subagent
    core/compare.py        shop_compare: offers+reviews for EVERY survivor → one comparison table
    core/bugs.py           shop_bugreport: defects are reported to ~/shopping/.bugs, never patched live
    core/resolve.py        shop_resolve (owned device → title/spec, reference mode)
    core/reviews.py        shop_reviews (parallel buyer reviews → token-cheap digest)
    core/probe.py          parallel hit-count probe over scripted sites (status per site)
    core/reviews.py        buyer-review digest: parallel per-site reviews(url) → stats + signal sentences
    core/menus.py          pure menu builders (topics/sessions/probe/sources/candidates)
    core/report.py         report.md + followups rendering (presentation only)
    core/__init__.py       public API — the only thing adapters import
    ui.py                  the only module touching the host choice panel (no 4-choice cap)
    schemas.py             tool schemas (what the model sees)
    tools.py               Hermes tool + slash adapters (dict in → JSON out); /shop starts the flow
    cli.py                 CLI adapter for subagents / manual use (`cli.py probe "<q>" --table`)
    data/geo.yaml, data/reviews.yaml   shared config (override: ~/shopping/.config/<name>.yaml)
    tests/                 unittest suite (SHOPPING_HOME → temp dir; fixtures in tests/fixtures/*.gz)

Adding a site: `mkdir core/sources/<key>`, write `source.yaml` + `fetcher.py` (+ a gzipped fixture
and a parser test); `fetch: script` = curl, `fetch: chromium` = local headless Chromium (Cloudflare
sites). Nothing else changes — the registry, probe, menus and `shop_fetch` pick it up. Policy: a
site stays only while its scripted probe works (tests assert every source is scripted); small
shops are reached through the aggregators (hotline, ek.ua, pn).

Rules: behaviour changes go into `core/` with a test; adapters stay thin; no state is
written under the plugin directory (`~/shopping` is the data root, `$SHOPPING_HOME` overrides).
