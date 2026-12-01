// Shared helpers: database client and row <-> listing mapping.
(function () {
  const C = window.FCF_CONFIG || {};
  const ready = !!(C.url && C.anonKey && !C.url.includes("YOUR-") && !C.anonKey.includes("YOUR-") && window.supabase);

  function client() {
    return ready ? window.supabase.createClient(C.url, C.anonKey) : null;
  }

  const num = (v) => (v === null || v === undefined || v === "" ? undefined : Number(v));
  const str = (v) => (v === null || v === undefined ? undefined : v);

  // Database row -> the shape the pages use.
  function fromRow(r) {
    const todayIso = new Date(Date.now() - new Date().getTimezoneOffset() * 6e4).toISOString().slice(0, 10);
    if (r.sponsored && r.featured_until && r.featured_until < todayIso) r = { ...r, sponsored: false };
    return {
      id: r.id, kind: r.kind, name: r.name, county: str(r.county), area: str(r.area), venue: str(r.venue),
      lat: num(r.lat), lng: num(r.lng), price: num(r.price), priceNote: str(r.price_note), priceDetail: str(r.price_detail),
      hours: str(r.hours), ageNote: str(r.age_note), tips: str(r.tips), ages: r.ages || [], io: str(r.io),
      start: str(r.start_date), end: str(r.end_date), time: str(r.time_text), desc: str(r.description),
      tags: r.tags || [], url: str(r.url), image: str(r.image_url), sponsored: !!r.sponsored, source: str(r.source),
      days: Array.isArray(r.repeat_days) && r.repeat_days.length ? r.repeat_days.map(Number) : null, status: str(r.status), statusNote: str(r.status_note),
      booking: str(r.booking_url), featuredUntil: str(r.featured_until)
    };
  }

  // A listing (from the sweep file or a venue form) -> a database row.
  function toRow(x, id) {
    const n = (v) => (v === "" || v === undefined ? null : v);
    const areas = ["jax", "beaches", "pv", "wgv", "sa", "amelia", "clay"];
    return {
      id: id || x.id, kind: ["event", "concert", "place"].includes(x.kind) ? x.kind : "event", name: x.name,
      county: n(x.county), area: areas.includes(x.area) ? x.area : null, venue: n(x.venue),
      lat: typeof x.lat === "number" ? x.lat : null, lng: typeof x.lng === "number" ? x.lng : null,
      price: typeof x.price === "number" ? x.price : null, price_note: n(x.priceNote), price_detail: n(x.priceDetail),
      hours: n(x.hours), age_note: n(x.ageNote), tips: n(x.tips), ages: Array.isArray(x.ages) ? x.ages : [],
      io: x.io === "in" || x.io === "out" ? x.io : null, start_date: n(x.start), end_date: n(x.end), time_text: n(x.time),
      description: n(x.desc), tags: Array.isArray(x.tags) ? x.tags.slice(0, 4) : [], url: /^https?:\/\//i.test(x.url || "") ? x.url : null,
      sponsored: !!x.sponsored, source: n(x.source), image_url: /^https?:\/\//i.test(x.image || "") ? x.image : null,
      repeat_days: Array.isArray(x.days) && x.days.length ? x.days.filter(d => d >= 0 && d <= 6) : null
    };
  }

  function slug(s) {
    return (String(s).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 60) || "item") + "-" + Math.random().toString(36).slice(2, 6);
  }

  // Ticket links that earn a commission. IDs come from the site_settings table (admin → Money).
  let SET = {};
  function setSettings(rows) { SET = {}; (rows || []).forEach(r => { if (r && r.key) SET[r.key] = (r.value || "").trim(); }); }
  function affiliatize(u) {
    try {
      const x = new URL(u);
      if (/(^|\.)viator\.com$/i.test(x.hostname) && SET.viator_pid) {
        x.searchParams.set("pid", SET.viator_pid); if (SET.viator_mcid) x.searchParams.set("mcid", SET.viator_mcid); x.searchParams.set("medium", "link");
      } else if (/(^|\.)getyourguide\.com$/i.test(x.hostname) && SET.gyg_partner_id) {
        x.searchParams.set("partner_id", SET.gyg_partner_id);
      }
      return x.toString();
    } catch (e) { return u; }
  }
  const TICKETED = /tour|trolley|museum|zoo|alligator|aquarium|ripley|pirate|castillo|lighthouse|cruise|boat|train|wax|old jail|fountain of youth|distillery|ghost|kayak|paddle|dolphin|zipline|sea turtle|marineland/i;
  const STRONG = /\bzoo\b|alligator|trolley|cruise|boat tour|dolphin|kayak|paddleboard|ghost tour|marineland|segway/i;
  const CITY = { sa: "St. Augustine", amelia: "Amelia Island", beaches: "Jacksonville Beach", pv: "Ponte Vedra", wgv: "St. Augustine", jax: "Jacksonville", clay: "Jacksonville" };
  // The best ticket link for a listing, or null. An admin-set link wins; "none" turns tickets off.
  function ticketUrl(x) {
    if (!x || x.booking === "none") return null;
    if (x.booking) return affiliatize(x.booking);
    // Only listings with a hand-picked ticket page get a button: Viator doesn't sell admission
    // to most local attractions, and a search page is a poor landing spot.
    return null;
  }

  // Directions: Apple Maps on iPhone/iPad/Mac (unified Maps URLs, iOS 18.4+), Google Maps elsewhere.
  // A person can switch; the choice is kept on their device.
  const isApple = () => /iPhone|iPad|iPod|Macintosh/.test(navigator.userAgent);
  let mapApp = null; try { mapApp = localStorage.getItem("fcf-map-app"); } catch (e) { }
  const useApple = () => isApple() && mapApp !== "google";
  function setMapApp(v) { mapApp = v; try { localStorage.setItem("fcf-map-app", v); } catch (e) { } }
  function dirUrl(dest, opt) {
    opt = opt || {}; const way = opt.waypoints || [], enc = encodeURIComponent;
    if (useApple()) {
      let u = "https://maps.apple.com/directions?destination=" + enc(dest) + "&mode=driving";
      if (opt.source) u += "&source=" + enc(opt.source);
      way.forEach(w => { u += "&waypoint=" + enc(w); });
      return u;
    }
    let u = "https://www.google.com/maps/dir/?api=1&travelmode=driving&destination=" + enc(dest);
    if (opt.source) u += "&origin=" + enc(opt.source);
    if (way.length) u += "&waypoints=" + enc(way.join("|"));
    return u;
  }

  window.FCF = { ready, client, fromRow, toRow, setSettings, ticketUrl, affiliatize, settings: () => SET, dirUrl, useApple, setMapApp, isApple };
  window.slug = slug;
})();
