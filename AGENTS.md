# funperiodictable — project instructions

Project name: **funperiodictable** — a fun periodic table of the elements.
Static web app: vanilla HTML/CSS/JS, no frameworks, no build step, no Node.
Migrated from a Claude Code project (2026-11-28). `SESSION-NOTES.md` is the
detailed handoff and is loaded into every session via `opencode.json`.

## Layout
- `www/` — the uploadable site: `index.html`, `css/styles.css`, `js/`
  (data-01..12.js, images.js, app.js), `img/` (98 jpgs).
  `www/index.html` works standalone — do not change relative paths.
- `tools/` — PowerShell 5.1 maintenance scripts (Wikipedia image fetching,
  downscaling, images.js repairs, audit). Do not hit the Wikimedia API without
  a user request.
- Root docs: `SESSION-NOTES.md` (detailed handoff), `PLAN.md` (original plan),
  `Prompt.txt` (task queue from 2026-11-19, already completed).

## Standing rules (binding)
1. Image licensing: only CC0 / PD-* / CC-BY / CC-BY-SA / FAL / GFDL /
   "Attribution" / FairUse are allowed. Never nonfree, all-rights-reserved,
   copyrighted, or unknown license.
2. Every image in `js/images.js` must store author + license + source URL and
   they must display in the detail panel. Placeholder (element symbol) is the
   fallback when no image.
3. Keep each photo under ~1 MB.
4. PowerShell 5.1 only: write .ps1 files, keep them pure ASCII, run with
   `powershell.exe -ExecutionPolicy Bypass -File <path>`. The outer tool shell
   interpolates `$` inside double-quoted `-Command` strings — never rely on
   that for PS variables.
5. Respect Wikipedia 429 rate limits (no full backoff waits); descriptive
   User-Agent: `PeriodicTableWebApp/1.0 (personal static site, one-time image cache)`.
6. Do NOT retry downloads for z=61 (Promethium) and z=72 (Hafnium) —
   user-placed files, metadata already in images.js.
7. Do not chase image sources for z=87 (Francium) or z=100–118 without new
   user-supplied URLs.

## Current state (verified 2026-11-28 via tools/audit.ps1)
- 118/118 elements, z=1..118 unique, no gaps/dupes across data-01..12.js.
- 98 entries in images.js; every referenced file exists in img/; no orphans.
- Site name "Interactive Periodic Table" is consistent in title, h1, JSON-LD,
  OG and Twitter tags; SEO meta (description, keywords, robots) present.
- Known intentional gaps: no photos for z=87 and z=100–118 (placeholders show).
- PLAN.md's last unchecked item is the manual browser check.

## Version control
- Git repo at project root, branch `main`, remote `origin` =
  https://github.com/swogmarksman/periodictable
- AUTO-SYNC: a `post-commit` hook (`.git/hooks/post-commit`) pushes every
  commit to origin automatically. Commit with `git add -A; git commit -m "..."`.
- Commit identity is repo-local: `swogmarksman <swogmarksman@users.noreply.github.com>`.

## Verify
- `powershell.exe -ExecutionPolicy Bypass -File tools\audit.ps1`
- Open `www/index.html` in a browser for the manual check.
