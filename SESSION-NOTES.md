# FPT Session Notes / Handoff (updated 2026-11-19)

Read this first in a new session. It records the standing rules, current state,
lessons learned, and pending work for the periodic-table web app in this folder.

> 2026-11-28: Migrated from Claude Code to OpenCode. Project name: **funperiodictable**.
> Standing rules now live in `AGENTS.md`; this file is loaded via `opencode.json`.
> `tools/audit.ps1` added (integrity check; run: `powershell.exe -ExecutionPolicy Bypass -File tools\audit.ps1`).

## What this is
Remake of the 2010 Flash file `C:\Users\AJM\OneDrive\Documents\Websites\epicdomain.net\pt.swf`
as a modern, dependency-free static web app: vanilla HTML/CSS/JS, NO frameworks, NO Node.

SITE LAYOUT (since 2026-11-19): the uploadable site lives in `www\` —
`www\index.html`, `www\css\`, `www\js\` (data-01..12.js, images.js, app.js),
`www\img\` (98 jpgs). Relative paths unchanged, so `www\index.html` works standalone.
Everything else (tools\, SESSION-NOTES.md, PLAN.md, Prompt.txt) stays at the
folder root and is NOT uploaded.

Current app (all working): site named "Interactive Periodic Table" with an atom SVG
logo in the title bar. 118-element grid (18 cols; lanthanide/actinide rows below the
main table with f-block marker tiles), search by name/symbol/number, sort view
(name / mass / discovery year / electronegativity), category legend filter,
light/dark theme toggle (localStorage `pt-theme`, default from prefers-color-scheme),
per-element detail panel (photo + attribution, full property list, electron shells,
electron config, history fact). Fully responsive: desktop 2-col, tablet, phone and
folded-phone widths; detail panel becomes a bottom sheet under 900px.

## Standing rules (binding)
1. SMALL OUTPUT: user hit the 128k output-token API limit before. Keep every
   turn's output small; one file per Write; minimal prose.
2. Resume directly when continuing — no apology, no recap. Break work into small pieces.
3. Licensing for element photos: allow CC0 / PD-* / CC-BY / CC-BY-SA / FAL / GFDL /
   "Attribution" / FairUse (user added each amendment over time). NEVER: nonfree,
   all-rights-reserved, copyrighted, or unknown.
4. Every image must have author + license + source URL stored in js/images.js and
   displayed in the detail panel. FAL/GFDL require author value from wiki + a
   license hyperlink back to the wiki file page. Placeholder (element symbol) is the
   fallback when no image.
5. Respect 429 rate limits; do NOT wait full backoff windows (user: "dont wait for full 5 mins").
   Descriptive User-Agent: `PeriodicTableWebApp/1.0 (personal static site, one-time image cache)`.
6. Keep each photo under ~1 MB.

## Current state (as of this writing)
- js/images.js: VALID, 98 entries (z=1-61, 62-86, 88-99). Entry shape:
  `z: { f: "el-XXX.jpg", a: "author", l: "license", u: "https://host/wiki/File:name" },`
  Header line 1 = comment, line 2 = `window.ELIMAGES = {`, last entry has no comma, then `};`.
- Missing (placeholder shown): z=87 Francium, z=100-118 (Fermium..Oganesson).
  User has not provided sources; do not chase without new URLs.
- img/: 98 jpg files. All under 1 MB now (el-061 = 75 KB, el-072 = 126 KB after local
  downscale via tools/downscale-6172.ps1, max width 1280, JPEG q85, white-bg clear for alpha).
- app.js renders photo + figcaption credit (~lines 162-172); styles.css has .el-photo/.el-ph.
- index.html load order: data-01..12.js -> images.js -> app.js.
- 61 (Promethium, Public domain, E. J. Wheelwright) and 72 (Hafnium, CC BY-SA 3.0 de,
  Alchemist-hp) were placed manually by the user; metadata added via tools/meta-6172.ps1.
  Do NOT retry downloads for those two.

## Front-end work done (2026-11-19, in order)
All of this is in the current files; listed so it can be re-created from scratch.

1. SEO + branding (index.html head, ~lines 6-19): `<title>` =
   "Interactive Periodic Table — A Fun Periodic Table of the Elements"; meta description
   + keywords (periodic table, interactive periodic table, fun periodic table, elements,
   chemistry, element data); meta robots index,follow; `theme-color #3b6ef5` (MUST match
   `--accent` light value in styles.css); OG tags (og:type website, og:title, og:description);
   Twitter card summary + title + description; JSON-LD WebApplication
   (applicationCategory EducationalApplication, Offer price 0 USD). Site name renamed
   everywhere: title, h1, footer, JSON-LD, og/twitter.
2. Intro section: `<section class="intro">` right after `<header class="topbar">`,
   before `#legend`; h2 "Explore the Periodic Table of the Elements" + keyword-rich
   paragraph; styled small via `.intro h2 { font-size: .82rem }`,
   `.intro p { font-size: .76rem; color: var(--fg-dim) }`.
3. Responsive design (styles.css + app.js): base `main` = 2-col grid
   `grid-template-columns: minmax(0,1fr) 320px` with sticky detail panel.
   - ≤900px: main -> 1 col.
   - ≤899px: `.detail` becomes a FIXED BOTTOM SHEET: `position:fixed; left/right/bottom:0;
     width:100%; max-height:78vh; max-height:78dvh; transform:translateY(105%);
     transition:transform .25s ease; border-radius:14px 14px 0 0; z-index:50;
     padding-bottom:calc(1rem + env(safe-area-inset-bottom))`; `.detail.open{transform:translateY(0)}`;
     `body.sheet-open{overflow:hidden}`.
   - ≤700px (tablet): tiles min 30px/38px, smaller fonts, grid min-width 620px
     (scrolls inside `.table-wrap { overflow-x:auto }`).
   - ≤430px (phone/folded): tiles min 26px/34px, `.tile .nm{display:none}`, grid min-width 540px.
   - ≤640px: topbar h1 width 100% / 1rem; controls full-width (search + select flex:1).
   - `@media (hover:none)`: `-webkit-tap-highlight-color:transparent; touch-action:manipulation`.
   - app.js: `const mqMobile = matchMedia("(max-width: 899px)")`; `select(e)` adds
     `.open` + `body.sheet-open` when `mqMobile.matches`; `closeDetail()` removes them;
     Escape key -> closeDetail; `mqMobile` "change" listener clears sheet state;
     `.detail-x` (×) close button always rendered in detail.
4. Atom logo (inline SVG, no image file): inside `<h1>` before title text:
   `<svg class="logo" viewBox="0 0 48 48" width="26" height="26">` with two
   `<g class="logo-spin">` groups — group 1: 3 ellipse orbits (cx/cy 24, rx 20, ry 8,
   rotate 0/60/120, stroke var(--fg-dim), stroke-width 2); group 2: 3 electron circles
   r 2.6 at (43.7,25.4) / (8.7,29.1)+rotate 60 / (17.2,16.5)+rotate 120, fill var(--accent);
   plus nucleus circle r 5.5 fill var(--accent) and white highlight r 1.8 opacity .35
   at (22.4,22.2). CSS (styles.css lines 50-56): `.topbar h1` inline-flex gap .5rem;
   `.topbar .logo { width:1.6em; height:1.6em; flex-shrink:0 }`;
   `.topbar .logo .logo-spin { transform-origin:24px 24px; animation:logo-spin 28s linear infinite }`;
   `@keyframes logo-spin { to { transform:rotate(360deg) } }`;
   `@media (prefers-reduced-motion: reduce) { .topbar .logo .logo-spin { animation:none } }`.
   CSS vars in SVG attributes = auto-themes with light/dark.

## PowerShell environment lessons (proven, repeat)
- Windows PowerShell 5.1 only: no &&/||, no ternary/??/?.
- powershell.exe 5.1 decodes BOM-less .ps1 with the system ANSI codepage:
  keep .ps1 files PURE ASCII.
- The outer tool shell interpolates `$` in double-quoted -Command strings:
  always write a .ps1 and run `powershell.exe -ExecutionPolicy Bypass -File <path>`.
- `$lines[-1]` is invalid in PS 5.1; use `$lines[$lines.Count - 1]`.
- [System.Drawing.Image]::FromFile holds a file lock: Dispose() the source BEFORE
  Move-Item onto the same path, or the move fails with "Cannot create a file when that
  file already exists".
- Set-Content -Encoding utf8 (BOM is fine for JS).
- When rebuilding images.js from entry lines: join lines with ",\n" between entries
  (last line without comma). A prior bug stripped commas from all lines -> invalid JS
  -> ALL images broke. All 5 merge scripts in tools/ now use the fixed `$body` loop.
- Background task output goes to task .output files, NOT the user's terminal.
- Browser may cache broken images.js: tell user to hard-refresh (Ctrl+Shift+R) after JS fixes.

## Tooling (tools/)
- get-images.ps1 — full 118-element fetch (Wikipedia REST summary -> 480px thumb),
  license gate, writes images.js. Idempotent (reuses existing >1KB files).
- retry-6172.ps1 / retry-6172b.ps1 / retry-8696.ps1 — targeted retries (429 backoff variants).
- meta-6172.ps1 — metadata-only fetch (no download) for user-placed files.
- fix-images-js.ps1 — repairs images.js comma/syntax issues (prints ENTRIES count).
- downscale-6172.ps1 — System.Drawing downscale to <1 MB (see lock lesson above).

## Wikimedia API notes
- imageinfo: `https://<host>/w/api.php?action=query&format=json&prop=imageinfo&iiprop=extmetadata|url&titles=File%3A<name>`
- License: `extmetadata.LicenseShortName.value`; author: `extmetadata.Artist.value`.
- 429 = throttle; 400 = bad URL (fail fast, don't retry).
- Summary API: `https://en.wikipedia.org/api/rest_v1/page/summary/<element name>`.
- Thumb URL: rewrite upload.wikimedia.org original into /thumb/<...>/<name>/480px-<name>.

## Remaining possible work
- Fill 87 + 100-118 if the user supplies wiki sources (placeholders currently shown).
- Optional SEO extras, only once a real domain exists: canonical link, absolute
  og:image URL, sitemap.xml.
- Any other app polish the user asks for (the base app is functional).
