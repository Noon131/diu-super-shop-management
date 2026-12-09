/* Shared data store and helpers.
 * The front end runs without a server: it starts from a snapshot of the seeded
 * MySQL database (js/data.js) and keeps changes in localStorage. */
const STORE_KEY = "diu-super-shop-v1";

const Store = {
  load() {
    try {
      const saved = localStorage.getItem(STORE_KEY);
      if (saved) return JSON.parse(saved);
    } catch (e) { /* storage blocked: work in memory only */ }
    return JSON.parse(JSON.stringify(SEED));
  },
  save(db) { try { localStorage.setItem(STORE_KEY, JSON.stringify(db)); } catch (e) { /* ignore */ } },
  reset() { try { localStorage.removeItem(STORE_KEY); } catch (e) { /* ignore */ } location.reload(); }
};

const db = Store.load();

const tk = n => "৳ " + Number(n).toLocaleString("en-IN", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const byId = (list, id) => list.find(x => x.id === id);
const category = id => byId(db.categories, id)?.name ?? "-";
const esc = s => String(s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

function stockBadge(p) {
  if (p.stock === 0) return '<span class="badge out">Out of stock</span>';
  if (p.stock <= p.reorder) return '<span class="badge low">Low</span>';
  return '<span class="badge ok">In stock</span>';
}

function toast(msg) {
  let t = document.querySelector(".toast");
  if (!t) { t = document.createElement("div"); t.className = "toast"; document.body.appendChild(t); }
  t.textContent = msg; t.classList.add("show");
  clearTimeout(t._h); t._h = setTimeout(() => t.classList.remove("show"), 2200);
}

/* Same rules as sp_finalize_invoice in database/02_logic.sql */
function priceInvoice(lines, member) {
  const subtotal = lines.reduce((s, l) => s + l.qty * l.price, 0);
  const discount = member ? Math.round(subtotal * 5) / 100 : 0;
  const vat = Math.round((subtotal - discount) * 5) / 100;
  return { subtotal, discount, vat, total: subtotal - discount + vat };
}

/* Theme (light / dark), saved in the browser */
(function () {
  let t = null; try { t = localStorage.getItem("diu-shop-theme"); } catch (e) {}
  if (!t) t = matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
  document.documentElement.dataset.theme = t;
})();

/* Sidebar and top bar shared by every page */
function renderShell(active) {
  const links = [
    ["index.html", "📊", "Dashboard"], ["inventory.html", "📦", "Inventory"],
    ["billing.html", "🧾", "Billing"], ["reports.html", "📈", "Sales Report"], ["customers.html", "👥", "Customers"]
  ];
  document.querySelector(".sidebar").innerHTML = `
    <div class="brand"><div class="logo">DIU</div><div>Super Shop<small>Management System</small></div></div>
    <nav class="nav">${links.map(([href, icon, label]) =>
      `<a href="${href}" class="${label === active ? "active" : ""}"><span>${icon}</span>${label}</a>`).join("")}</nav>
    <div class="foot">Demo data is stored in your browser.<button class="small" id="reset">Reset demo data</button>
      <span class="by">Built by Mubas Sera Noon</span></div>`;
  document.getElementById("reset").onclick = () => { if (confirm("Reset all demo data?")) Store.reset(); };

  const h = new Date().getHours();
  const greet = h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening";
  const bar = document.createElement("div");
  bar.className = "topbar";
  bar.innerHTML = `
    <div class="hello">${greet} 👋<b>Counter 1 · DIU Super Shop</b></div>
    <div class="tools">
      <div class="chip clock"><i></i><span id="clock"></span></div>
      <button class="icon-btn" id="theme" title="Light / dark mode"></button>
    </div>`;
  document.querySelector("main").prepend(bar);
  const tick = () => document.getElementById("clock").textContent =
    new Date().toLocaleString("en-GB", { weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });
  tick(); setInterval(tick, 30000);
  const root = document.documentElement, btn = document.getElementById("theme");
  const icon = () => btn.textContent = root.dataset.theme === "dark" ? "☀️" : "🌙";
  icon();
  btn.onclick = () => { root.dataset.theme = root.dataset.theme === "dark" ? "light" : "dark"; icon();
    try { localStorage.setItem("diu-shop-theme", root.dataset.theme); } catch (e) {} };
}

/* Count-up animation for the KPI numbers */
window.addEventListener("load", () => {
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  document.querySelectorAll(".kpi .value").forEach(el => {
    const text = el.textContent, m = text.match(/^(\D*)([\d,]+(?:\.\d+)?)(.*)$/);
    if (!m) return;
    const end = parseFloat(m[2].replace(/,/g, "")), dec = (m[2].split(".")[1] || "").length, t0 = performance.now();
    const fmt = v => m[1] + v.toLocaleString("en-IN", { minimumFractionDigits: dec, maximumFractionDigits: dec }) + m[3];
    (function step(t) { const p = Math.min((t - t0) / 1100, 1), e = 1 - Math.pow(1 - p, 3);
      el.textContent = p < 1 ? fmt(end * e) : text; if (p < 1) requestAnimationFrame(step); })(t0);
  });
});
