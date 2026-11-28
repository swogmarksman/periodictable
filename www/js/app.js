/* Periodic Table — app logic (vanilla JS, no deps) */
(function () {
"use strict";

const ELS = window.ELEMENTS || [];
const CATS = [
  ["alkali","Alkali metals"],["alkaline","Alkaline earth"],["transition","Transition metals"],
  ["post-transition","Post-transition"],["metalloid","Metalloids"],["nonmetal","Reactive nonmetals"],
  ["halogen","Halogens"],["noble","Noble gases"],["lanthanide","Lanthanides"],["actinide","Actinides"]
];
const byZ = new Map(ELS.map(e => [e.z, e]));
const table = document.getElementById("table");
const detail = document.getElementById("detail");
const searchBox = document.getElementById("search");
const sortSel = document.getElementById("sort");
const legend = document.getElementById("legend");
const themeBtn = document.getElementById("theme");

let activeCats = new Set(CATS.map(c => c[0]));
let selected = null;
const mqMobile = matchMedia("(max-width: 899px)");

/* ---------- position ---------- */
function posOf(z) {
  if (z >= 57 && z <= 71) return { col: z - 57 + 3, row: 9 };   // lanthanide row
  if (z >= 89 && z <= 103) return { col: z - 89 + 3, row: 10 };  // actinide row
  const e = byZ.get(z);
  return { col: e.group, row: e.period };
}

function fmt(v, unit) {
  if (v === null || v === undefined) return "—";
  return v + (unit ? " " + unit : "");
}

/* ---------- legend ---------- */
CATS.forEach(([key, label]) => {
  const b = document.createElement("button");
  b.type = "button";
  b.setAttribute("aria-pressed", "true");
  b.innerHTML = `<span class="swatch" style="background:var(--cat)"></span><span style="position:static"></span>`;
  b.firstElementChild.className = `swatch cat-${key}`;
  b.lastElementChild.textContent = label;
  b.onclick = () => {
    if (activeCats.has(key)) activeCats.delete(key); else activeCats.add(key);
    b.setAttribute("aria-pressed", activeCats.has(key) ? "true" : "false");
    applyFilters();
  };
  legend.appendChild(b);
});

/* ---------- tiles ---------- */
function makeTile(e) {
  const t = document.createElement("button");
  t.type = "button";
  t.className = `tile cat-${e.cat}`;
  t.dataset.z = e.z;
  t.setAttribute("aria-label", `${e.name}, atomic number ${e.z}`);
  t.innerHTML = `<span class="num">${e.z}</span><span class="sym">${e.sym}</span><span class="nm">${e.name}</span>`;
  t.onclick = () => select(e);
  return t;
}


function fMarker(col, row, cat, label) {
  const d = document.createElement("div");
  d.className = `tile f-marker cat-${cat}`;
  d.style.gridColumn = col; d.style.gridRow = row;
  d.textContent = "↓";
  d.title = label;
  return d;
}

function fConnector(col, row) {
  const d = document.createElement("div");
  d.className = "f-connector";
  d.style.gridColumn = col; d.style.gridRow = row;
  return d;
}

function buildGrid() {
  table.innerHTML = "";
  ELS.forEach(e => {
    const { col, row } = posOf(e.z);
    const t = makeTile(e);
    t.style.gridColumn = col; t.style.gridRow = row;
    table.appendChild(t);
  });
  table.appendChild(fMarker(3, 6, "lanthanide", "Lanthanides (57–71) are shown in the row below"));
  table.appendChild(fMarker(3, 7, "actinide", "Actinides (89–103) are shown in the row below"));
  table.appendChild(fConnector(3, 8));
  applyFilters();
}

/* ---------- sort view (flat) ---------- */
function buildSortView() {
  const list = ELS.slice();
  const key = sortSel.value;
  const cmp = {
    name:  (a, b) => a.name.localeCompare(b.name),
    mass:  (a, b) => (a.mass ?? 1e9) - (b.mass ?? 1e9),
    disc:  (a, b) => (a.disc ?? 9999) - (b.disc ?? 9999) || a.z - b.z,
    eneg:  (a, b) => (b.eneg ?? -1) - (a.eneg ?? -1) || a.z - b.z
  }[key] || ((a, b) => a.z - b.z);
  list.sort(cmp);

  table.innerHTML = "";
  table.style.gridTemplateColumns = "repeat(auto-fill, minmax(74px, 1fr))";
  table.style.minWidth = "0";
  table.style.gridAutoRows = "auto";
  list.forEach(e => {
    const t = makeTile(e);
    t.innerHTML = `<span class="num">${e.z} · ${e.sym}</span><span class="nm" style="white-space:normal">${e.name}</span>`;
    table.appendChild(t);
  });
  applyFilters();
}

function restoreGrid() {
  table.style.gridTemplateColumns = "";
  table.style.minWidth = "";
  table.style.gridAutoRows = "";
  buildGrid();
}

/* ---------- filters ---------- */
function matches(e) {
  const q = searchBox.value.trim().toLowerCase();
  if (!q) return true;
  return e.name.toLowerCase().includes(q)
      || e.sym.toLowerCase() === q
      || String(e.z) === q;
}
function applyFilters() {
  table.querySelectorAll(".tile[data-z]").forEach(t => {
    const e = byZ.get(+t.dataset.z);
    const ok = activeCats.has(e.cat) && matches(e);
    t.classList.toggle("dimmed", !ok);
  });
}

/* ---------- detail ---------- */
function select(e) {
  selected = e;
  table.querySelectorAll(".tile.sel").forEach(t => t.classList.remove("sel"));
  const t = table.querySelector(`.tile[data-z="${e.z}"]`);
  if (t) t.classList.add("sel");
  const rows = [
    ["Standard atomic mass", fmt(e.mass, "u")],
    ["Category", e.cat],
    ["Group / Period", `${e.group ?? "f-block"} / ${e.period}`],
    ["Block", e.block + "-block"],
    ["Phase (STP)", e.phase],
    ["Melting point", fmt(e.melt, "°C")],
    ["Boiling point", fmt(e.boil, "°C")],
    ["Density", fmt(e.dens, "g/cm³")],
    ["1st ionization energy", fmt(e.ion, "kJ/mol")],
    ["Electronegativity (χ)", e.eneg ?? "—"],
    ["Atomic radius", fmt(e.radius, "pm")],
    ["Covalent radius", fmt(e.cov, "pm")],
    ["Discovered", e.disc ?? "Antiquity / unknown"]
  ];
  const img = (window.ELIMAGES || {})[e.z];
  let credit = "";
  if (img && img.f) {
    const a = img.a ? ` — ${img.a}` : "";
    const l = img.l ? ` (${img.l})` : "";
    const u = img.u ? ` · <a href="${img.u}" target="_blank" rel="noopener">source</a>` : "";
    credit = `<figcaption class="el-cred">Photo${a}${l}${u}</figcaption>`;
  }
  const photo = img && img.f
    ? `<figure class="el-photo"><img src="img/${img.f}" alt="Photo of ${e.name}" loading="lazy">${credit}</figure>`
    : `<figure class="el-photo"><div class="el-ph">${e.sym}</div></figure>`;
  detail.className = `detail cat-${e.cat}`;
  detail.innerHTML = `
    <button type="button" class="detail-x" aria-label="Close details">×</button>
    <h2>${e.sym} <span class="z">Z = ${e.z} · ${e.name}</span></h2>
    <span class="badge">${e.cat}</span>
    ${photo}
    <dl class="dl">${rows.map(([k, v]) => `<dt>${k}</dt><dd>${v}</dd>`).join("")}</dl>
    <div class="shells-row">${e.shells.map((s, i) => `<span>shell ${i + 1}: ${s}</span>`).join("")}</div>
    <dl class="dl"><dt>Electron config</dt><dd>${e.config}</dd></dl>
    <p class="fact">${e.fact}</p>`;
  detail.querySelector(".detail-x").onclick = closeDetail;
  if (mqMobile.matches) { detail.classList.add("open"); document.body.classList.add("sheet-open"); }
}

/* ---------- close / bottom sheet ---------- */
function closeDetail() {
  if (mqMobile.matches) {
    detail.classList.remove("open");
    document.body.classList.remove("sheet-open");
    return;
  }
  selected = null;
  table.querySelectorAll(".tile.sel").forEach(t => t.classList.remove("sel"));
  detail.className = "detail";
  detail.innerHTML = '<div class="detail-empty">Select an element to see its details.</div>';
}
addEventListener("keydown", e => { if (e.key === "Escape") closeDetail(); });
mqMobile.addEventListener("change", () => {
  detail.classList.remove("open");
  document.body.classList.remove("sheet-open");
});

/* ---------- theme ---------- */
const root = document.documentElement;
function setTheme(t) {
  root.setAttribute("data-theme", t);
  try { localStorage.setItem("pt-theme", t); } catch (_) {}
}
themeBtn.onclick = () =>
  setTheme(root.getAttribute("data-theme") === "dark" ? "light" : "dark");
try {
  const saved = localStorage.getItem("pt-theme");
  if (saved) setTheme(saved);
  else setTheme(matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
} catch (_) { setTheme("light"); }

/* ---------- wiring ---------- */
searchBox.addEventListener("input", applyFilters);
sortSel.addEventListener("change", () => sortSel.value === "position" ? restoreGrid() : buildSortView());

buildGrid();
})();
