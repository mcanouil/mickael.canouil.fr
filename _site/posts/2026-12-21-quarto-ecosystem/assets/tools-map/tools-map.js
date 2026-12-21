// Draws the tools map from the list in the "as a List" callout, so the drawing and the list share one source.
(() => {
  const figure = document.querySelector(".tools-map");
  const list = document.querySelector(".tm-list");
  if (!figure || !list) return;

  const layout = {
    wiz: [150, 120], dir: [480, 120], upd: [810, 120],
    ext: [480, 320], ate: [810, 320],
    lua: [150, 510], tst: [480, 510], wf: [810, 510],
  };
  const W = 220;
  const H = 72;
  const ns = "http://www.w3.org/2000/svg";
  const el = (tag, attrs, parent) => {
    const e = document.createElementNS(ns, tag);
    for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
    if (parent) parent.append(e);
    return e;
  };

  const pieces = [...list.querySelectorAll(".tm-pieces > li")].map((li) => {
    const a = li.querySelector("a");
    const id = li.dataset.id;
    if (!layout[id]) throw new Error(`tools map: no position for piece "${id}"`);
    return { id, kind: li.dataset.kind, short: li.dataset.short, hero: li.hasAttribute("data-hero"), name: a.textContent, href: a.href, x: layout[id][0], y: layout[id][1] };
  });
  const byId = Object.fromEntries(pieces.map((p) => [p.id, p]));
  const links = [...list.querySelectorAll(".tm-links > li")].map((li) => {
    const { from, to, label } = li.dataset;
    if (!byId[from] || !byId[to]) throw new Error(`tools map: unknown piece in link "${from}" to "${to}"`);
    return { from, to, label, shared: li.hasAttribute("data-shared") };
  });

  const svg = el("svg", { viewBox: "0 0 960 590", role: "group", "aria-label": figure.dataset.label }, null);
  const defs = el("defs", {}, svg);
  const marker = el("marker", { id: "tm-arrow", viewBox: "0 0 10 10", refX: 9, refY: 5, markerWidth: 7, markerHeight: 7, orient: "auto-start-reverse" }, defs);
  el("path", { d: "M0 0L10 5L0 10z" }, marker);
  const edges = el("g", { "aria-hidden": "true" }, svg);
  const nodes = el("g", {}, svg);

  const port = (a, b) => {
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    if (Math.abs(dy) * W > Math.abs(dx) * H) return { x: a.x + (dx * (H / 2)) / Math.abs(dy), y: a.y + Math.sign(dy) * (H / 2) };
    return { x: a.x + Math.sign(dx) * (W / 2), y: a.y + (dy * (W / 2)) / Math.abs(dx) };
  };

  for (const link of links) {
    const a = byId[link.from];
    const b = byId[link.to];
    const g = el("g", { class: `tm-edge${link.shared ? " tm-shared" : ""}`, "data-from": a.id, "data-to": b.id }, edges);
    let d;
    let lx;
    let ly;
    if (link.shared) {
      const top = 20;
      d = `M${a.x} ${a.y - H / 2} C ${a.x} ${top}, ${b.x} ${top}, ${b.x} ${b.y - H / 2}`;
      lx = (a.x + b.x) / 2;
      ly = top + 22;
    } else {
      const p = port(a, b);
      const q = port(b, a);
      d = `M${p.x} ${p.y}L${q.x} ${q.y}`;
      lx = (p.x + q.x) / 2;
      ly = (p.y + q.y) / 2 - 5;
    }
    el("path", { d, "marker-end": "url(#tm-arrow)", ...(link.shared ? { "marker-start": "url(#tm-arrow)" } : {}) }, g);
    el("text", { x: lx, y: ly }, g).textContent = link.label;
  }

  const trace = (id) => {
    svg.classList.add("tm-focus");
    svg.querySelector(`.tm-node[data-id="${id}"]`).classList.add("tm-on");
    for (const e of svg.querySelectorAll(".tm-edge")) {
      if (e.dataset.from !== id && e.dataset.to !== id) continue;
      e.classList.add("tm-on");
      for (const end of [e.dataset.from, e.dataset.to]) svg.querySelector(`.tm-node[data-id="${end}"]`).classList.add("tm-on");
    }
  };
  const clear = () => {
    svg.classList.remove("tm-focus");
    for (const e of svg.querySelectorAll(".tm-on")) e.classList.remove("tm-on");
  };

  for (const p of pieces) {
    const g = el("a", { class: `tm-node${p.hero ? " tm-hero" : ""}`, href: p.href, "data-id": p.id, "aria-label": `${p.name}, ${p.kind}: ${p.short}` }, nodes);
    el("rect", { x: p.x - W / 2, y: p.y - H / 2, width: W, height: H, rx: 6 }, g);
    el("text", { x: p.x, y: p.y - 14, class: "tm-kind" }, g).textContent = p.kind.toUpperCase();
    el("text", { x: p.x, y: p.y + 6, class: "tm-name" }, g).textContent = p.name;
    el("text", { x: p.x, y: p.y + 24, class: "tm-short" }, g).textContent = p.short;
    g.addEventListener("mouseenter", () => trace(p.id));
    g.addEventListener("focus", () => trace(p.id));
    g.addEventListener("mouseleave", clear);
    g.addEventListener("blur", clear);
  }

  figure.prepend(svg);

  if (window.matchMedia("(max-width: 599.98px)").matches) {
    const callout = list.closest(".callout");
    callout?.querySelector(".callout-collapse")?.classList.add("show");
    const header = callout?.querySelector(".callout-header");
    header?.classList.remove("collapsed");
    header?.setAttribute("aria-expanded", "true");
  }
})();
