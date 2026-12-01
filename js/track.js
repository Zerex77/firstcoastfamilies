// Privacy-friendly traffic counter for the admin Traffic tab.
// Stores a random browser id, the page, the referring site and device type. No IPs, names or emails.
(function () {
  "use strict";
  const sb = window.FCF && FCF.client && FCF.client();
  if (!sb || navigator.webdriver || /bot|crawl|spider|preview|facebookexternalhit/i.test(navigator.userAgent)) { window.FCF_track = () => {}; return; }
  let visitor = null;
  try { visitor = localStorage.getItem("fcf-v"); } catch (e) { }
  if (!visitor) {
    visitor = (crypto.randomUUID ? crypto.randomUUID() : Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 12)).toLowerCase();
    try { localStorage.setItem("fcf-v", visitor); } catch (e) { }
  }
  const page = (location.pathname.replace(/\/index\.html$/, "/").replace(/\.html$/, "") || "/").slice(0, 60);
  const w = Math.min(screen.width || innerWidth, innerWidth);
  const device = /iPad|Tablet/i.test(navigator.userAgent) || (w >= 600 && w < 1024 && "ontouchstart" in window) ? "tablet" : w < 600 ? "phone" : "desktop";
  let referrer = null;
  try {
    const r = document.referrer ? new URL(document.referrer).hostname.replace(/^www\./, "") : "";
    if (r && r !== location.hostname.replace(/^www\./, "")) {
      referrer = /facebook|fb\.|messenger/.test(r) ? "Facebook" : /instagram/.test(r) ? "Instagram" : /google\./.test(r) ? "Google" :
        /bing\./.test(r) ? "Bing" : /nextdoor/.test(r) ? "Nextdoor" : /tiktok/.test(r) ? "TikTok" : /t\.co$|twitter|x\.com/.test(r) ? "X / Twitter" :
        /reddit/.test(r) ? "Reddit" : /duckduckgo/.test(r) ? "DuckDuckGo" : r.slice(0, 100);
    }
  } catch (e) { }
  const qs = new URLSearchParams(location.search), src = qs.get("utm_source") || qs.get("ref");
  if (src) referrer = src.slice(0, 100);

  const sentOnce = new Set();
  window.FCF_track = function (event, target) {
    if (event === "search") { const k = "s:" + String(target).toLowerCase(); if (sentOnce.has(k)) return; sentOnce.add(k); }
    sb.from("page_events").insert({ visitor, page, event, target: target ? String(target).slice(0, 160) : null, referrer, device }).then(() => {}, () => {});
  };
  window.FCF_track("view");
})();
