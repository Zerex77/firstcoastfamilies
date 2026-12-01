// Christmas Lights Map: map + ranked list + votes + driving tour + submissions.
(function () {
  "use strict";
  const AREAS = {
    jax: { n: "Jacksonville", c: [30.33, -81.66] }, beaches: { n: "Jax Beaches", c: [30.33, -81.41] },
    pv: { n: "Ponte Vedra & Nocatee", c: [30.15, -81.39] }, wgv: { n: "St. Johns & WGV", c: [30.02, -81.55] },
    sa: { n: "St. Augustine", c: [29.88, -81.30] }, amelia: { n: "Amelia Island & Nassau", c: [30.65, -81.50] },
    clay: { n: "Orange Park & Clay", c: [30.12, -81.74] }
  };
  const TOWNS = {
    pv: { n: "Ponte Vedra", c: [30.2397, -81.3856], a: "pv" }, noc: { n: "Nocatee", c: [30.1080, -81.4180], a: "pv" },
    wgv: { n: "World Golf Village", c: [29.9790, -81.4700], a: "wgv" }, sj: { n: "St. Johns / Julington Creek", c: [30.1110, -81.6230], a: "wgv" },
    sa: { n: "St. Augustine", c: [29.8947, -81.3145], a: "sa" }, sab: { n: "St. Augustine Beach", c: [29.8505, -81.2648], a: "sa" },
    dt: { n: "Downtown Jacksonville", c: [30.3322, -81.6557], a: "jax" }, jb: { n: "Jacksonville Beach", c: [30.2947, -81.3931], a: "beaches" },
    ab: { n: "Atlantic Beach", c: [30.3344, -81.3987], a: "beaches" }, mand: { n: "Mandarin", c: [30.1588, -81.6612], a: "jax" },
    arl: { n: "Arlington", c: [30.3436, -81.5900], a: "jax" }, ss: { n: "Southside", c: [30.2560, -81.5900], a: "jax" },
    ws: { n: "Westside Jacksonville", c: [30.2860, -81.7800], a: "jax" }, ns: { n: "Northside", c: [30.4700, -81.6500], a: "jax" },
    fb: { n: "Fernandina Beach", c: [30.6697, -81.4626], a: "amelia" }, yulee: { n: "Yulee", c: [30.6319, -81.6065], a: "amelia" },
    op: { n: "Orange Park", c: [30.1661, -81.7065], a: "clay" }, fi: { n: "Fleming Island", c: [30.0933, -81.7187], a: "clay" },
    gcs: { n: "Green Cove Springs", c: [29.9919, -81.6781], a: "clay" }, mb: { n: "Middleburg", c: [30.0688, -81.8604], a: "clay" }
  };
  const KIND = {
    house: { n: "House", color: "#FF5A5A" }, street: { n: "Neighborhood", color: "#3DDC84" },
    walk: { n: "Walk-through", color: "#FFC940" }, ticketed: { n: "Ticketed", color: "#6FB8E8" }
  };
  const MAX_TOUR = 10; // Google Maps links allow 9 waypoints + destination

  const $ = s => document.querySelector(s);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const safeUrl = u => /^https?:\/\//i.test(u || "") ? u : "";
  const pad = n => String(n).padStart(2, "0");
  const iso = d => d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
  const parse = s => { if (!s) return null; const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d); };
  const todayIso = () => iso(new Date());
  const fmtShort = s => parse(s).toLocaleDateString("en-US", { month: "short", day: "numeric" });
  function miles(a, b) { const R = 3958.8, r = x => x * Math.PI / 180; const dLa = r(b[0] - a[0]), dLo = r(b[1] - a[1]); const h = Math.sin(dLa / 2) ** 2 + Math.cos(r(a[0])) * Math.cos(r(b[0])) * Math.sin(dLo / 2) ** 2; return 2 * R * Math.asin(Math.sqrt(h)); }
  const hasPt = x => typeof x.lat === "number" && typeof x.lng === "number";
  const store = {
    get(k, d) { try { const v = localStorage.getItem(k); return v == null ? d : JSON.parse(v); } catch (e) { return d; } },
    set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { } }
  };

  const sb = window.FCF && FCF.client();
  const S = {
    rows: [], counts: {}, loaded: false, error: "",
    kind: "all", togs: new Set(), origin: store.get("fcf-lights-origin", "any"), me: null, sort: store.get("fcf-lights-sort", "votes"),
    tour: store.get("fcf-lights-tour", []), voted: new Set(store.get("fcf-lights-voted", [])), showRoute: false
  };
  if (S.origin !== "any" && S.origin !== "me" && !TOWNS[S.origin]) S.origin = "any";
  if (S.origin === "me") S.origin = "any";
  let voter = store.get("fcf-voter", null);
  if (!voter) { voter = (crypto.randomUUID ? crypto.randomUUID() : "10000000-1000-4000-8000-100000000000".replace(/[018]/g, c => (c ^ Math.random() * 16 >> c / 4).toString(16))); store.set("fcf-voter", voter); }

  // A shared tour link (#tour=id,id) replaces the saved tour.
  const hm = /tour=([0-9a-f,-]+)/i.exec(location.hash);
  if (hm) S.tour = hm[1].split(",").filter(Boolean).slice(0, MAX_TOUR);

  /* ---------- header bulbs ---------- */
  (function bulbs() {
    const g = $("#bulbs"), path = g && g.previousElementSibling; if (!path || !path.getTotalLength) return;
    const len = path.getTotalLength(), cols = ["#FF5A5A", "#3DDC84", "#FFC940", "#6FB8E8", "#C38BFF"], n = 24;
    let h = "";
    for (let i = 0; i < n; i++) {
      const p = path.getPointAtLength((i + .5) / n * len), c = cols[i % cols.length];
      h += `<g class="b"><circle cx="${p.x}" cy="${p.y + 9}" r="9" fill="${c}" opacity=".25"/><rect x="${p.x - 2}" y="${p.y}" width="4" height="4" rx="1" fill="#556B88"/><ellipse cx="${p.x}" cy="${p.y + 9}" rx="3.6" ry="5.4" fill="${c}"/></g>`;
    }
    g.innerHTML = h;
  })();

  /* ---------- data ---------- */
  async function load() {
    if (!sb) { S.error = "The lights map isn't connected yet. Check back soon."; S.loaded = true; render(); return; }
    const [{ data, error }, cnt, , spons] = await Promise.all([
      sb.from("light_displays").select("*").limit(1000),
      sb.rpc("light_vote_counts"),
      (() => { try { return Promise.resolve(sb.from("site_settings").select("key,value")).then(r => { if (window.FCF && FCF.setSettings) FCF.setSettings((r && r.data) || []); }, () => { }); } catch (e) { return Promise.resolve(); } })(),
      (() => { try { return Promise.resolve(sb.from("sponsors").select("*").eq("slot", "lights")).then(r => (r && r.data) || [], () => []); } catch (e) { return Promise.resolve([]); } })()
    ]);
    const t0 = todayIso();
    S.sponsor = (spons || []).find(s => s.slot === "lights" && (!s.starts || s.starts <= t0) && (!s.ends || s.ends >= t0)) || null;
    renderSponsor();
    if (error) { S.error = "Couldn't load the lights right now. Try again in a minute."; S.loaded = true; render(); return; }
    let IM = {};
    try { const r = await fetch("data/images.json?" + Math.floor(Date.now() / 36e5)); if (r.ok) IM = (await r.json()).lights || {}; } catch (e) { }
    S.rows = (data || []).map(x => x.image_url || !IM[x.name] ? x : { ...x, image_url: IM[x.name] });
    S.counts = {};
    (cnt.data || []).forEach(r => { S.counts[r.display_id] = Number(r.votes) || 0; });
    S.tour = S.tour.filter(id => S.rows.some(r => r.id === id));
    S.loaded = true;
    render();
  }

  /* ---------- sponsor ---------- */
  function renderSponsor() {
    const el = $("#lsponsor"); if (!el) return;
    const sp = S.sponsor;
    if (!sp) {
      el.innerHTML = `<a class="sponsorbar open" href="./#advertise" data-sponsor="cta"><span><small>Sponsor this map</small><b>Your business here</b><em>Put your name in front of every family driving the lights this month.</em></span></a>`;
      return;
    }
    const u = /^https?:\/\//i.test(sp.url || "") ? sp.url : "";
    el.innerHTML = `<a class="sponsorbar" ${u ? `href="${esc(u)}" target="_blank" rel="sponsored noopener"` : ""} data-sponsor="${esc(sp.name)}">${sp.logo_url && /^https:/i.test(sp.logo_url) ? `<img src="${esc(sp.logo_url)}" alt="" loading="lazy" onerror="this.remove()">` : ""}<span><small>The Lights Map is presented by</small><b>${esc(sp.name)}</b>${sp.tagline ? `<em>${esc(sp.tagline)}</em>` : ""}</span></a>`;
  }
  document.addEventListener("click", e => { const s = e.target.closest("[data-sponsor]"); if (s) (window.FCF_track || function () { })("sponsor", s.dataset.sponsor); });

  /* ---------- helpers ---------- */
  function status(x) {
    const t = todayIso();
    if (x.ends && x.ends < t) return null;
    if (x.starts && x.starts > t) return { cls: "soon", text: "Starts " + fmtShort(x.starts) };
    if (!x.starts && !x.ends) return { cls: "check", text: x.kind === "ticketed" ? "Select nights" : "Check dates" };
    if (x.kind === "ticketed" && !x.starts) return { cls: "check", text: "Select nights" };
    return { cls: "", text: "On tonight" + (x.ends ? " · thru " + fmtShort(x.ends) : "") };
  }
  const isFree = x => /^free/i.test(x.price_text || "") || (!x.price_text && x.kind !== "ticketed");
  const areaOf = x => {
    if (x.area && AREAS[x.area]) return x.area;
    if (!hasPt(x)) return "jax";
    let best = "jax", bd = 1e9; for (const [k, a] of Object.entries(AREAS)) { const d = (a.c[0] - x.lat) ** 2 + (a.c[1] - x.lng) ** 2; if (d < bd) { bd = d; best = k; } } return best;
  };
  const originPt = () => S.origin === "me" && S.me ? S.me : (TOWNS[S.origin] ? TOWNS[S.origin].c : null);
  const votes = x => S.counts[x.id] || 0;
  const dest = x => x.address ? x.address : hasPt(x) ? x.lat + "," + x.lng : x.name;
  const directions = x => FCF.dirUrl(dest(x));

  function visible() {
    const o = originPt(), t = todayIso();
    let rows = S.rows.map(x => ({ ...x, st: status(x), mi: o && hasPt(x) ? miles(o, [x.lat, x.lng]) : null })).filter(x => x.st);
    if (S.kind !== "all") rows = rows.filter(x => x.kind === S.kind);
    if (S.togs.has("free")) rows = rows.filter(isFree);
    if (S.togs.has("radio")) rows = rows.filter(x => x.radio);
    if (S.togs.has("tonight")) rows = rows.filter(x => (!x.starts || x.starts <= t) && x.st.cls === "");
    const byVotes = (a, b) => (b.featured - a.featured) || votes(b) - votes(a) || a.name.localeCompare(b.name);
    if (S.sort === "dist" && o) rows.sort((a, b) => (a.mi ?? 9e9) - (b.mi ?? 9e9));
    else if (S.sort === "name") rows.sort((a, b) => a.name.localeCompare(b.name));
    else rows.sort(byVotes);
    return rows;
  }

  /* ---------- map ---------- */
  let map = null, layer = null, routeLayer = null, youLayer = null, clusterLayer = null;
  let pinList = []; // {m, x, stop}
  const markers = {};
  function ensureMap() {
    if (map || !window.L) return;
    map = L.map("lightMap", { scrollWheelZoom: false, tap: true }).setView([30.15, -81.55], 9);
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", { maxZoom: 18, attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors' }).addTo(map);
    layer = L.layerGroup().addTo(map); clusterLayer = L.layerGroup().addTo(map); routeLayer = L.layerGroup().addTo(map); youLayer = L.layerGroup().addTo(map);
    map.on("zoomend", recluster);
    map.on("popupopen", e => {
      const el = e.popup.getElement(); if (!el) return;
      el.querySelectorAll("[data-tour]").forEach(b => b.addEventListener("click", () => { toggleTour(b.dataset.tour); map.closePopup(); }));
    });
  }
  function bulbIcon(x, stopNo) {
    const c = KIND[x.kind] ? KIND[x.kind].color : "#FFC940";
    const ring = x.featured ? `<circle cx="15" cy="17" r="13.5" fill="none" stroke="#FFC940" stroke-width="2" stroke-dasharray="3 3"/>` : "";
    return L.divIcon({
      className: "bulb-pin",
      html: `<span class="bp" role="img" aria-label="${esc(x.name)}"><svg width="30" height="40" viewBox="0 0 30 40" aria-hidden="true">
        <circle class="glow" cx="15" cy="17" r="14" fill="${c}" opacity=".5" style="filter:blur(4px)"/>${ring}
        <path d="M15 4c6 0 9.5 5 9.5 11 0 6.5-5 10-6.5 14h-6c-1.5-4-6.5-7.5-6.5-14C5.5 9 9 4 15 4z" fill="${c}" stroke="#0E1A2E" stroke-width="1.4"/>
        <path d="M11 9.5c1.5-1.6 3.5-2 5-1.6" stroke="#fff" stroke-width="2" stroke-linecap="round" opacity=".7" fill="none"/>
        <rect x="10.5" y="29" width="9" height="7" rx="1.5" fill="#8A9BB3" stroke="#0E1A2E" stroke-width="1.4"/>
        <path d="M10.5 31.5h9M10.5 34h9" stroke="#0E1A2E" stroke-width="1"/></svg>${stopNo ? `<b class="stop">${stopNo}</b>` : ""}</span>`,
      iconSize: [30, 40], iconAnchor: [15, 38], popupAnchor: [0, -32]
    });
  }
  // Viator/GetYourGuide links carry the site's partner ID and read "Tickets".
  const linkOf = x => { const u = safeUrl(x.url); if (!u) return null; const t = /viator\.com|getyourguide\.com/i.test(u);
    return { href: t && window.FCF && FCF.affiliatize ? FCF.affiliatize(u) : u, label: t ? "Tickets" : "More", rel: t ? "sponsored noopener" : "noopener" }; };
  function popupHTML(x) {
    const inTour = S.tour.includes(x.id), lk = linkOf(x);
    return `<div class="lpop"><b>${esc(x.name)}</b><span>${esc(KIND[x.kind].n)} · ${esc(x.st ? x.st.text : "")}</span>
      ${x.hours ? `<span class="v">${esc(x.hours)}</span>` : ""}${x.radio ? `<span class="v">Tune to ${esc(x.radio)}</span>` : ""}
      <span class="v">${esc(x.address || "")}</span>
      <span class="l"><button type="button" data-tour="${esc(x.id)}">${inTour ? "Remove from tour" : "Add to tour"}</button><a href="${esc(directions(x))}" target="_blank" rel="noopener">Directions</a>${lk ? `<a href="${esc(lk.href)}" target="_blank" rel="${lk.rel}">${lk.label}</a>` : ""}</span></div>`;
  }
  // Pins closer than this many pixels merge into one numbered bubble; tapping it zooms in to split them.
  const CLUSTER_PX = 40;
  function clusterIcon(group) {
    const cols = [...new Set(group.map(g => (KIND[g.x.kind] || KIND.walk).color))].slice(0, 4);
    const start = 22 - (cols.length * 8 - 2) / 2, dots = cols.map((c, i) => `<i style="background:${c};left:${start + i * 8}px"></i>`).join("");
    return L.divIcon({ className: "bulb-cluster", html: `<span class="bc"><b>${group.length}</b>${dots}</span>`, iconSize: [44, 44], iconAnchor: [22, 22] });
  }
  function recluster() {
    if (!map || !clusterLayer || typeof map.latLngToLayerPoint !== "function") return;
    clusterLayer.clearLayers();
    const pts = pinList.map(g => ({ ...g, p: map.latLngToLayerPoint(g.m.getLatLng()) }));
    pts.forEach(g => { if (!layer.hasLayer(g.m)) g.m.addTo(layer); });
    if (map.getZoom() >= 17) return; // street level: show every pin
    const used = new Set();
    pts.forEach((a, i) => {
      if (used.has(i) || a.stop) return;
      const group = [a];
      pts.forEach((b, j) => { if (j > i && !used.has(j) && !b.stop && Math.hypot(a.p.x - b.p.x, a.p.y - b.p.y) < CLUSTER_PX) { group.push(b); used.add(j); } });
      if (group.length < 2) return;
      used.add(i);
      group.forEach(g => layer.removeLayer(g.m));
      const lat = group.reduce((s, g) => s + g.m.getLatLng().lat, 0) / group.length, lng = group.reduce((s, g) => s + g.m.getLatLng().lng, 0) / group.length;
      const names = group.slice(0, 4).map(g => g.x.name).join(", ") + (group.length > 4 ? "…" : "");
      L.marker([lat, lng], { icon: clusterIcon(group), keyboard: true, title: `${group.length} displays: ${names}`, zIndexOffset: 800 })
        .on("click", () => {
          const b = L.latLngBounds(group.map(g => g.m.getLatLng()));
          if (map.getZoom() >= 16 || b.getNorthEast().equals(b.getSouthWest())) map.setView(b.getCenter(), 17); else map.fitBounds(b, { padding: [60, 60], maxZoom: 17 });
        }).addTo(clusterLayer);
    });
  }
  function drawMap(rows) {
    ensureMap();
    if (!map) { $("#lightMap").innerHTML = `<div class="empty"><p>The map couldn't load. The list below has every display.</p></div>`; return; }
    layer.clearLayers(); routeLayer.clearLayers(); youLayer.clearLayers(); if (clusterLayer) clusterLayer.clearLayers();
    for (const k in markers) delete markers[k];
    pinList = [];
    const ordered = S.showRoute ? orderedTour() : [];
    const stopNo = {}; ordered.forEach((x, i) => { stopNo[x.id] = i + 1; });
    const pts = [];
    // Tour stops stay on the map even if a filter would hide them.
    const shown = rows.slice(); ordered.forEach(x => { if (!shown.some(r => r.id === x.id)) shown.push({ ...x, st: status(x) }); });
    for (const x of shown) {
      if (!hasPt(x)) continue;
      const m = L.marker([x.lat, x.lng], { icon: bulbIcon(x, stopNo[x.id] || (S.tour.includes(x.id) && !S.showRoute ? "★" : 0)), keyboard: true, title: x.name, zIndexOffset: stopNo[x.id] ? 1000 : (x.featured ? 500 : 0) })
        .bindPopup(popupHTML(x), { maxWidth: 270 }).addTo(layer);
      markers[x.id] = m; pinList.push({ m, x, stop: !!stopNo[x.id] });
      if (!S.showRoute) pts.push([x.lat, x.lng]);
    }
    const sp = S.sponsor;
    if (sp && typeof sp.lat === "number" && typeof sp.lng === "number") {
      const u = /^https?:\/\//i.test(sp.url || "") ? sp.url : "";
      L.marker([sp.lat, sp.lng], { icon: L.divIcon({ className: "sponsor-pin", html: `<span>★</span>`, iconSize: [30, 30], iconAnchor: [15, 15] }), title: sp.name + " (sponsor)", zIndexOffset: 400 })
        .bindPopup(`<div class="lpop"><small>Map sponsor</small><b>${esc(sp.name)}</b>${sp.tagline ? `<p>${esc(sp.tagline)}</p>` : ""}${sp.address ? `<p>${esc(sp.address)}</p>` : ""}${u ? `<a href="${esc(u)}" target="_blank" rel="sponsored noopener" data-sponsor="${esc(sp.name)}">Visit website</a>` : ""}</div>`, { maxWidth: 240 })
        .addTo(youLayer);
    }
    const start = originPt();
    if (start) L.circleMarker(start, { radius: 8, color: "#FFC940", weight: 3, fillColor: "#0E1A2E", fillOpacity: 1 }).bindTooltip(S.origin === "me" ? "You" : TOWNS[S.origin].n).addTo(youLayer);
    if (S.showRoute && ordered.length) {
      const line = ordered.filter(hasPt).map(x => [x.lat, x.lng]);
      if (start) line.unshift(start);
      L.polyline(line, { color: "#FFC940", weight: 4, opacity: .9, dashArray: "2 9", lineCap: "round" }).addTo(routeLayer);
      pts.push(...line);
    } else if (start && S.sort === "dist") pts.push(start);
    setTimeout(() => {
      map.invalidateSize();
      if (pts.length > 1) map.fitBounds(pts, { padding: [34, 34], maxZoom: 13 });
      else if (pts.length === 1) map.setView(pts[0], 12);
      recluster();
    }, 30);
  }

  /* ---------- list ---------- */
  const bulbSvg = `<svg width="14" height="16" viewBox="0 0 30 40" aria-hidden="true"><path d="M15 4c6 0 9.5 5 9.5 11 0 6.5-5 10-6.5 14h-6c-1.5-4-6.5-7.5-6.5-14C5.5 9 9 4 15 4z" fill="currentColor"/><rect x="10.5" y="30" width="9" height="7" rx="1.5" fill="currentColor"/></svg>`;
  function card(x, i) {
    const url = safeUrl(x.url), v = votes(x), mine = S.voted.has(x.id), inTour = S.tour.includes(x.id);
    const facts = [x.hours ? ["Hours", x.hours] : null, x.radio ? ["Radio", x.radio] : null, x.price_text ? ["Cost", x.price_text] : null, x.tips ? ["Tip", x.tips] : null].filter(Boolean);
    return `<article class="card sticker lcard${x.featured ? " featured" : ""}" data-id="${esc(x.id)}">
      ${safeUrl(x.image_url) ? `<div class="lphotow"><img class="lphoto" src="${esc(x.image_url.replace(/#.*$/, ""))}" alt="" loading="lazy" decoding="async" onerror="this.parentNode.remove()">${/#wm=/.test(x.image_url) ? `<a class="pcredit" href="https://commons.wikimedia.org/wiki/File:${esc(decodeURIComponent(x.image_url.split("#wm=")[1]))}" target="_blank" rel="noopener">Photo: Wikimedia Commons</a>` : ""}</div>` : ""}
      <div class="ctop"><span style="display:flex;gap:6px;align-items:center;flex-wrap:wrap">${S.sort === "votes" && !S.togs.size && S.kind === "all" && i != null ? `<span class="rank">#${i + 1}</span>` : ""}<span class="lkind ${esc(x.kind)}">${esc(KIND[x.kind].n)}</span>${x.featured ? `<span class="spons">★ Featured</span>` : ""}</span><span class="carea">${esc(AREAS[areaOf(x)].n)}</span></div>
      <h3>${esc(x.name)}</h3>
      <div><span class="status ${x.st.cls}">${esc(x.st.text)}</span></div>
      <div class="venue">${esc(x.address || "")}</div>
      ${x.description ? `<p>${esc(x.description)}</p>` : ""}
      ${facts.length ? `<details class="kbyg"><summary>Know before you go</summary><dl>${facts.map(([k, val]) => `<dt>${k}</dt><dd>${esc(val)}</dd>`).join("")}</dl></details>` : ""}
      <div class="lacts">
        <button type="button" class="vote" data-vote="${esc(x.id)}" aria-pressed="${mine}" aria-label="${mine ? "Remove your vote" : "Vote this display lit"}">${bulbSvg}<span>${mine ? "Lit!" : "Lit"}</span><span>${v}</span></button>
        <button type="button" class="tourbtn" data-tour="${esc(x.id)}" aria-pressed="${inTour}">${inTour ? "✓ On tour" : "+ Add to tour"}</button>
      </div>
      <div class="cfoot"><span class="dist">${x.mi == null ? "" : x.mi.toFixed(1) + " mi"}</span>
        <span class="linky">${hasPt(x) ? `<button type="button" class="linkbtn" data-showmap="${esc(x.id)}">Map</button>` : ""}<a href="${esc(directions(x))}" target="_blank" rel="noopener">Directions</a>${(lk => lk ? `<a ${lk.label === "Tickets" ? 'class="ticketlink" ' : ""}href="${esc(lk.href)}" target="_blank" rel="${lk.rel}">${lk.label}</a>` : "")(linkOf(x))}</span></div>
      ${x.kind === "house" || x.kind === "street" ? `<div><button type="button" class="owner" data-owner="${esc(x.id)}">Is this your home?</button></div>` : ""}
    </article>`;
  }

  function render() {
    syncControls();
    if (!S.loaded) return;
    if (S.error) { $("#lcount").textContent = "Lights map"; $("#lgrid").innerHTML = `<div class="empty"><p>${esc(S.error)}</p></div>`; drawMap([]); renderTray(); return; }
    const rows = visible();
    const kindTxt = S.kind === "all" ? "light displays" : KIND[S.kind].n.toLowerCase() + (S.kind === "house" ? "s" : " displays");
    $("#lcount").textContent = `${rows.length} ${rows.length === 1 ? kindTxt.replace(/s$/, "") : kindTxt}${S.togs.has("tonight") ? " on tonight" : ""}`;
    let r = 0; const ranks = rows.map(x => x.featured ? null : r++);
    $("#lgrid").innerHTML = rows.length ? rows.map((x, i) => card(x, ranks[i])).join("") : `<div class="empty"><h3>Nothing matches</h3><p>Try fewer filters, or <a href="#add">add a display you know</a>.</p></div>`;
    drawMap(rows);
    renderTray();
  }
  function syncControls() {
    document.querySelectorAll("#kindSeg button").forEach(b => b.setAttribute("aria-pressed", b.dataset.v === S.kind));
    document.querySelectorAll("#togs button").forEach(b => b.setAttribute("aria-pressed", S.togs.has(b.dataset.t)));
    $("#nearMe").setAttribute("aria-pressed", S.origin === "me");
    $("#origin").value = S.origin === "me" ? "any" : S.origin;
    $("#sort").value = S.sort;
  }

  /* ---------- votes ---------- */
  async function vote(id, btn) {
    if (!sb) return;
    btn.disabled = true;
    const { data, error } = await sb.rpc("light_toggle_vote", { p_display: id, p_voter: voter });
    btn.disabled = false;
    if (error) { btn.title = /limit/.test(error.message) ? "You've used all your votes." : "Couldn't save your vote. Try again."; return; }
    S.counts[id] = Number(data) || 0;
    if (S.voted.has(id)) S.voted.delete(id); else { S.voted.add(id); const vx = S.rows.find(r => r.id === id); (window.FCF_track||function(){})("vote", vx ? vx.name : id); }
    store.set("fcf-lights-voted", [...S.voted]);
    const mine = S.voted.has(id);
    btn.setAttribute("aria-pressed", mine);
    btn.setAttribute("aria-label", mine ? "Remove your vote" : "Vote this display lit");
    const spans = btn.querySelectorAll("span"); spans[0].textContent = mine ? "Lit!" : "Lit"; spans[1].textContent = S.counts[id];
  }

  /* ---------- tour ---------- */
  function toggleTour(id) {
    const i = S.tour.indexOf(id);
    if (i >= 0) S.tour.splice(i, 1);
    else { if (S.tour.length >= MAX_TOUR) { flashTray(`A tour holds ${MAX_TOUR} stops. Remove one first.`); return; } S.tour.push(id); }
    store.set("fcf-lights-tour", S.tour);
    if (!S.tour.length) S.showRoute = false;
    if (location.hash.includes("tour=")) history.replaceState(null, "", location.pathname + location.search);
    render();
  }
  function orderedTour() {
    const stops = S.tour.map(id => S.rows.find(r => r.id === id)).filter(Boolean);
    const withPt = stops.filter(hasPt), without = stops.filter(x => !hasPt(x));
    let cur = originPt() || (withPt[0] ? [withPt[0].lat, withPt[0].lng] : null);
    const out = [], left = withPt.slice();
    while (left.length) {
      let bi = 0, bd = Infinity;
      left.forEach((x, i) => { const d = cur ? miles(cur, [x.lat, x.lng]) : 0; if (d < bd) { bd = d; bi = i; } });
      const nx = left.splice(bi, 1)[0]; out.push(nx); cur = [nx.lat, nx.lng];
    }
    // 2-opt: undo crossed legs that greedy ordering leaves behind (start point stays fixed).
    const start = originPt();
    const pt = x => [x.lat, x.lng];
    const len = arr => { let d = 0, prev = start; arr.forEach(x => { if (prev) d += miles(prev, pt(x)); prev = pt(x); }); return d; };
    let best = out, improved = true, guard = 0;
    while (improved && guard++ < 50) {
      improved = false;
      for (let i = 0; i < best.length - 1; i++) for (let k = i + 1; k < best.length; k++) {
        const cand = best.slice(0, i).concat(best.slice(i, k + 1).reverse(), best.slice(k + 1));
        if (len(cand) + 1e-9 < len(best)) { best = cand; improved = true; }
      }
    }
    return best.concat(without);
  }
  function tourMiles(list) {
    let total = 0, prev = originPt();
    list.filter(hasPt).forEach(x => { if (prev) total += miles(prev, [x.lat, x.lng]); prev = [x.lat, x.lng]; });
    return total;
  }
  function renderTray() {
    const n = S.tour.length, tray = $("#tray");
    tray.hidden = !n; document.body.classList.toggle("has-tray", !!n);
    if (!n) return;
    const list = orderedTour(), mi = tourMiles(list);
    $("#trayTitle").textContent = `Your tour · ${n} ${n === 1 ? "stop" : "stops"}`;
    $("#trayNote").textContent = mi > 0.5 ? `About ${Math.round(mi * 1.3)} driving miles, in the best order` : "We'll put the stops in the best order";
    $("#tourView").textContent = S.showRoute ? "Hide route" : "Show route";
    const a = FCF.useApple();
    $("#mapApp").hidden = !FCF.isApple();
    $("#mapApp").innerHTML = `Opens in ${a ? "Apple Maps" : "Google Maps"} · <u>use ${a ? "Google Maps" : "Apple Maps"}</u>`;
  }
  let flashT = null;
  function flashTray(text) {
    const note = $("#trayNote"); if (!note) return; const old = note.textContent; note.textContent = text;
    clearTimeout(flashT); flashT = setTimeout(() => { note.textContent = old; }, 2600);
  }
  function mapsLink() {
    const list = orderedTour(); if (!list.length) return "";
    const last = list[list.length - 1], mids = list.slice(0, -1);
    return FCF.dirUrl(dest(last), { source: S.origin !== "me" && TOWNS[S.origin] ? TOWNS[S.origin].c.join(",") : null, waypoints: mids.map(dest) });
  }
  async function share(url, title, text) {
    if (navigator.share) { try { await navigator.share({ title, text, url }); return true; } catch (e) { if (e && e.name === "AbortError") return true; } }
    try { await navigator.clipboard.writeText(url); return "copied"; } catch (e) { prompt("Copy this link:", url); return true; }
  }

  /* ---------- events ---------- */
  $("#kindSeg").addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; S.kind = b.dataset.v; render(); });
  $("#togs").addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; const t = b.dataset.t; S.togs.has(t) ? S.togs.delete(t) : S.togs.add(t); render(); });
  $("#origin").innerHTML = `<option value="any">Anywhere</option>` + Object.entries(TOWNS).map(([k, t]) => `<option value="${k}">${t.n}</option>`).join("");
  $("#origin").addEventListener("change", e => { S.origin = e.target.value; store.set("fcf-lights-origin", S.origin); if (S.origin !== "any" && S.sort === "votes") S.sort = "dist"; render(); });
  $("#sort").addEventListener("change", e => { S.sort = e.target.value; store.set("fcf-lights-sort", S.sort); render(); });
  $("#nearMe").addEventListener("click", () => {
    if (S.origin === "me") { S.origin = "any"; render(); return; }
    const b = $("#nearMe");
    if (!navigator.geolocation) { b.title = "Your browser can't share location. Pick a town instead."; return; }
    b.disabled = true;
    navigator.geolocation.getCurrentPosition(p => {
      b.disabled = false; S.me = [p.coords.latitude, p.coords.longitude]; S.origin = "me"; S.sort = "dist"; render();
    }, () => { b.disabled = false; b.title = "Location is off. Pick a town instead."; $("#origin").focus(); }, { enableHighAccuracy: false, timeout: 10000, maximumAge: 600000 });
  });
  $("#lgrid").addEventListener("click", e => {
    const v = e.target.closest("[data-vote]"); if (v) { vote(v.dataset.vote, v); return; }
    const t = e.target.closest("[data-tour]"); if (t) { toggleTour(t.dataset.tour); return; }
    const o = e.target.closest("[data-owner]"); if (o) { openOwner(o.dataset.owner); return; }
    const m = e.target.closest("[data-showmap]");
    if (m && markers[m.dataset.showmap] && map) {
      $("#lightMap").scrollIntoView({ behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth", block: "center" });
      const mk = markers[m.dataset.showmap]; map.setView(mk.getLatLng(), Math.max(map.getZoom(), 15), { animate: false }); recluster(); if (!layer.hasLayer(mk)) mk.addTo(layer); mk.openPopup();
    }
  });
  $("#tourView").addEventListener("click", () => { S.showRoute = !S.showRoute; render(); if (S.showRoute) $("#lightMap").scrollIntoView({ behavior: "smooth", block: "center" }); });
  $("#tourGo").addEventListener("click", () => { const u = mapsLink(); if (u) { (window.FCF_track||function(){})("tour", S.tour.length + " stops"); window.open(u, "_blank", "noopener"); } });
  $("#mapApp").addEventListener("click", () => { FCF.setMapApp(FCF.useApple() ? "google" : "apple"); render(); });
  $("#tourClear").addEventListener("click", () => { S.tour = []; S.showRoute = false; store.set("fcf-lights-tour", S.tour); render(); });
  $("#tourShare").addEventListener("click", async () => {
    const url = location.origin + location.pathname + "#tour=" + S.tour.join(",");
    (window.FCF_track||function(){})("share", "Lights tour");
    const r = await share(url, "Our Christmas lights tour", `${S.tour.length} light displays for tonight`);
    if (r === "copied") flashTray("Tour link copied.");
  });
  $("#sharePage").addEventListener("click", async () => {
    const r = await share(location.origin + location.pathname, "First Coast Christmas Lights Map", "The best light displays around Jacksonville & St. Augustine");
    if (r === "copied") $("#sharePage").textContent = "Link copied";
  });

  /* ---------- add a display ---------- */
  $("#af_town").innerHTML = Object.entries(TOWNS).map(([k, t]) => `<option value="${k}">${t.n}</option>`).join("");
  $("#addForm").addEventListener("submit", async e => {
    e.preventDefault();
    const msg = $("#afMsg"), btn = e.target.querySelector('button[type="submit"]');
    const name = $("#af_name").value.trim(), address = $("#af_address").value.trim(), kind = $("#af_kind").value;
    if (!name || !address) { msg.className = "err"; msg.textContent = "Add a name and an address or street."; return; }
    if (!$("#af_public").checked) { msg.className = "err"; msg.textContent = "Please confirm the display is meant for the public to visit."; return; }
    const ends = $("#af_ends").value, starts = $("#af_starts").value;
    if (ends && ends < todayIso()) { msg.className = "err"; msg.textContent = "That last night has already passed."; return; }
    if (!sb) { msg.className = "err"; msg.textContent = "Submissions aren't connected yet. Please try again soon."; return; }
    const town = TOWNS[$("#af_town").value], url = $("#af_url").value.trim();
    const item = {
      kind: "lights", lightKind: kind, name, address, town: town.n, area: town.a, lat: town.c[0], lng: town.c[1],
      starts: starts || null, ends: ends || null, hours: $("#af_hours").value.trim(), radio: $("#af_radio").value.trim(),
      desc: $("#af_desc").value.trim(), url: /^https?:\/\//i.test(url) ? url : "", contact: $("#af_contact").value.trim(),
      note: "Map pin is placed from the address when you approve."
    };
    btn.disabled = true;
    const { error } = await sb.from("submissions").insert({ source: "venue", item });
    btn.disabled = false;
    if (error) { msg.className = "err"; msg.textContent = "That didn't go through. Check your connection and try again."; return; }
    msg.className = "ok"; msg.textContent = "Thanks! It'll show on the map once it's checked, usually the same day.";
    (window.FCF_track||function(){})("lights_add", name);
    e.target.reset();
  });

  /* ---------- owner requests ---------- */
  const dlg = $("#ownerDlg"); let ownerId = null;
  function openOwner(id) {
    const x = S.rows.find(r => r.id === id); if (!x) return; ownerId = id;
    $("#odName").textContent = x.name + (x.address ? " · " + x.address : ""); $("#odMsg").textContent = ""; $("#ownerForm").reset();
    if (dlg.showModal) dlg.showModal(); else dlg.setAttribute("open", "");
  }
  $("#odCancel").addEventListener("click", () => dlg.close());
  $("#ownerForm").addEventListener("submit", async e => {
    e.preventDefault();
    const x = S.rows.find(r => r.id === ownerId), msg = $("#odMsg"); if (!x) return;
    if (!sb) { msg.className = "err"; msg.textContent = "Not connected yet. Please try again soon."; return; }
    const what = $("#od_what").value;
    const item = { kind: "lights-remove", what, displayId: x.id, name: (what === "remove" ? "Remove: " : "Fix: ") + x.name, address: x.address || "", desc: $("#od_note").value.trim(), contact: $("#od_contact").value.trim() };
    const { error } = await sb.from("submissions").insert({ source: "venue", item });
    if (error) { msg.className = "err"; msg.textContent = "That didn't go through. Try again."; return; }
    msg.className = "ok"; msg.textContent = "Got it. We'll take care of it within a day.";
    setTimeout(() => dlg.close(), 1600);
  });

  render();
  load();
})();
