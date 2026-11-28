# Periodic Table — modern remake of epicdomain.net/pt.swf

Goal: turn the 2010 Flash periodic table into a modern, dependency-free web app.

## Structure
- `index.html` — app shell
- `css/styles.css` — layout, theming, responsive
- `js/data-01.js` … `js/data-12.js` — 118 elements, ~10 per file (schema below)
- `js/app.js` — render grid, detail panel, search, filters, sorting, themes

## Data schema (one object per element, keys in this order)
z, sym, name, cat, group, period, block, phase, mass, melt, boil, dens,
ion, eneg, radius, cov, config, shells, disc, fact

## Categories used
alkali · alkaline · transition · post-transition · metalloid ·
nonmetal · halogen · noble · lanthanide · actinide

## Progress
- [x] data-01 (1–10)
- [x] data-02 (11–20)
- [x] data-03 (21–30)
- [x] data-04 (31–40)
- [x] data-05 (41–50)
- [x] data-06 (51–60)
- [x] data-07 (61–71)
- [x] data-08 (72–86)
- [x] data-09 (87–92)
- [x] data-10 (93–103)
- [x] data-11 (104–112)
- [x] data-12 (113–118)
- [x] index.html
- [x] css/styles.css
- [x] js/app.js
- [x] verify (PowerShell scan: 118/118 unique elements, no gaps/dupes)
- [ ] manual browser check (open index.html)
