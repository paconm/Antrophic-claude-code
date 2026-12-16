// Runs the static preview: page switching, the home film, the smoke background, the buy bar and the 360 viewer.
// It mirrors components/Film.tsx, Atmosphere.tsx, BuyBar.tsx and SpinViewer.tsx without a server.
(function () {
  var D = JSON.parse(document.getElementById("pv-data").textContent);
  var app = document.getElementById("app"), noteEl = document.querySelector(".pv-note"), cleanup = [], noteTimer = 0;
  var calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  function note(t) { noteEl.textContent = t; noteEl.classList.add("on"); clearTimeout(noteTimer); noteTimer = setTimeout(function () { noteEl.classList.remove("on"); }, 4200); }
  function euro(c) { return new Intl.NumberFormat("en-NL", { style: "currency", currency: "EUR", minimumFractionDigits: c % 100 ? 2 : 0 }).format(c / 100); }
  function el(tag, attrs, kids) { var e = document.createElement(tag); for (var k in attrs || {}) { if (k === "text") e.textContent = attrs[k]; else if (k.slice(0, 2) === "on") e.addEventListener(k.slice(2), attrs[k]); else e.setAttribute(k, attrs[k]); } (kids || []).forEach(function (c) { if (c) e.appendChild(c); }); return e; }

  // Smoke and light background.
  (function () {
    var cv = document.querySelector(".atmo canvas"), gl = cv.getContext("webgl", { antialias: false, alpha: false, powerPreference: "low-power" });
    if (!gl) return;
    function sh(type, src) { var s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); return s; }
    var pr = gl.createProgram();
    gl.attachShader(pr, sh(gl.VERTEX_SHADER, "attribute vec2 a; void main(){ gl_Position = vec4(a, 0.0, 1.0); }"));
    gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, D.frag)); gl.linkProgram(pr);
    if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) return;
    gl.useProgram(pr); gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    var a = gl.getAttribLocation(pr, "a"); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
    var ur = gl.getUniformLocation(pr, "r"), ut = gl.getUniformLocation(pr, "t"), t0 = performance.now(), last = 0;
    function draw() { gl.uniform2f(ur, cv.width, cv.height); gl.uniform1f(ut, calm ? 40 : 40 + (performance.now() - t0) / 1000); gl.drawArrays(gl.TRIANGLES, 0, 3); }
    function size() { cv.width = Math.max(2, Math.round(cv.clientWidth * 0.4)); cv.height = Math.max(2, Math.round(cv.clientHeight * 0.4)); gl.viewport(0, 0, cv.width, cv.height); draw(); }
    function covered() { var f = document.querySelector(".film"); if (!f) return false; var b = f.getBoundingClientRect(); return b.top <= 0 && b.bottom >= window.innerHeight; }
    function loop(now) { requestAnimationFrame(loop); if (now - last < 41 || document.hidden || covered()) return; last = now; draw(); }
    size(); cv.classList.add("on"); window.addEventListener("resize", size);
    if (!calm) requestAnimationFrame(loop);
  })();

  // Home film: the scroll position picks the frame.
  function film(sec) {
    if (calm) return;
    var cv = sec.querySelector("canvas"), cap = sec.querySelector(".cap"), ctx = cv.getContext("2d"), N = D.frames;
    var dir = D.sets.indexOf("d") < 0 || window.innerWidth < 800 || window.innerHeight > window.innerWidth ? "m" : "d";
    var imgs = new Array(N).fill(null), cur = 0, target = 0, drawn = -1, raf = 0, alive = true, lastScene = 0, order = [], next = 0;
    [16, 8, 4, 2, 1].forEach(function (step) { for (var i = 0; i < N; i += step) if (order.indexOf(i) < 0) order.push(i); });
    function pump() {
      if (!alive || next >= order.length) return;
      var i = order[next++], im = new Image(); im.decoding = "async";
      im.onload = function () { imgs[i] = im; drawn = -1; kick(); pump(); }; im.onerror = pump;
      im.src = "film/" + dir + "/" + String(i + 1).padStart(3, "0") + ".webp";
    }
    for (var k = 0; k < 6; k++) pump();
    function size() { var dpr = Math.min(window.devicePixelRatio || 1, 2); cv.width = Math.round(cv.clientWidth * dpr); cv.height = Math.round(cv.clientHeight * dpr); drawn = -1; kick(); }
    function nearest(i) { for (var d = 0; d < N; d++) { if (imgs[i - d]) return imgs[i - d]; if (imgs[i + d]) return imgs[i + d]; } return null; }
    function setCap(sc) { var s = cap.querySelectorAll("span"); s[0].textContent = D.scenes[sc].caption[0]; s[1].textContent = D.scenes[sc].caption[1]; }
    function draw() {
      var i = Math.max(0, Math.min(N - 1, Math.round(cur)));
      if (i === drawn) return;
      var im = nearest(i); if (!im) return;
      var s = Math.max(cv.width / im.naturalWidth, cv.height / im.naturalHeight), w = im.naturalWidth * s, h = im.naturalHeight * s;
      ctx.drawImage(im, (cv.width - w) / 2, (cv.height - h) / 2, w, h); drawn = i;
      var sc = D.scenes.findIndex(function (x) { return i + 1 >= x.from && i + 1 <= x.to; });
      if (sc !== lastScene && sc >= 0) { lastScene = sc; cap.classList.add("out"); setTimeout(function () { if (alive && lastScene === sc) { setCap(sc); cap.classList.remove("out"); } }, 220); }
    }
    function tick() { raf = 0; cur += (target - cur) * 0.2; if (Math.abs(target - cur) < 0.05) cur = target; draw(); if (cur !== target) kick(); }
    function kick() { if (!raf && alive) raf = requestAnimationFrame(tick); }
    function onScroll() { var r = sec.getBoundingClientRect(), span = r.height - window.innerHeight; target = Math.max(0, Math.min(1, -r.top / span)) * (N - 1); kick(); }
    setCap(0); cap.classList.remove("out"); size(); onScroll();
    window.addEventListener("scroll", onScroll, { passive: true }); window.addEventListener("resize", size);
    cleanup.push(function () { alive = false; cancelAnimationFrame(raf); window.removeEventListener("scroll", onScroll); window.removeEventListener("resize", size); });
  }

  // One piece turning: real photos on a canvas. Drag with inertia, pinch or wheel to zoom, arrow keys, one turn on open.
  function spinCanvas(stage, item) {
    var frames = item.frames, n = frames.length;
    var cv = el("canvas", { role: "img", tabindex: "0", "aria-label": item.name + ", 360 view" }), load = el("span", { class: "load" }), hint = el("span", { class: "hint", text: "Drag to turn. Pinch to zoom." });
    stage.appendChild(cv); stage.appendChild(load); stage.appendChild(hint);
    var ctx = cv.getContext("2d"), imgs = new Array(n).fill(null), posterImg = null;
    var pos = 0, vel = 0, zoom = 1, panX = 0, panY = 0, dirty = true, alive = true, raf = 0, count = 0, auto = null, userActed = false, pts = new Map(), pinch = null;
    var p = new Image(); p.onload = function () { posterImg = p; dirty = true; }; p.src = item.image;
    var next = 0;
    function pump() {
      if (!alive || next >= n) return;
      var i = next++, im = new Image(); im.decoding = "async";
      im.onload = function () { imgs[i] = im; count++; var pct = Math.round(count / n * 100); load.style.width = pct + "%"; load.style.opacity = pct >= 100 ? 0 : 1; dirty = true; if (count === n && !userActed && !calm) auto = { t0: performance.now() }; pump(); };
      im.onerror = pump; im.src = frames[i];
    }
    for (var k = 0; k < 4; k++) pump();
    function size() { var d = Math.min(window.devicePixelRatio || 1, 2); cv.width = Math.round(cv.clientWidth * d); cv.height = Math.round(cv.clientHeight * d); dirty = true; }
    function act() { userActed = true; auto = null; hint.style.opacity = 0; }
    function clampPan() { var mx = (zoom - 1) * cv.clientWidth / 2, my = (zoom - 1) * cv.clientHeight / 2; panX = Math.max(-mx, Math.min(mx, panX)); panY = Math.max(-my, Math.min(my, panY)); if (zoom <= 1.01) { zoom = 1; panX = panY = 0; } }
    function setZoom(z) { zoom = Math.max(1, Math.min(4, z)); clampPan(); dirty = true; }
    function frame(now) {
      raf = requestAnimationFrame(frame);
      if (auto) { var t = Math.min(1, (now - auto.t0) / 2600), e = t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2; pos = e * n; dirty = true; if (t >= 1) { auto = null; pos = 0; } }
      else if (!pts.size && Math.abs(vel) > 0.01) { pos += vel; vel *= calm ? 0 : 0.92; dirty = true; }
      if (!dirty || !cv.clientWidth) return; dirty = false;
      var i = ((Math.round(pos) % n) + n) % n, im = imgs[i];
      if (!im) for (var d = 1; d < n && !im; d++) im = imgs[(i + d) % n] || imgs[(i - d + n) % n];
      im = im || posterImg; if (!im) return;
      var dd = cv.width / cv.clientWidth, s = Math.min(cv.width / im.naturalWidth, cv.height / im.naturalHeight) * zoom, w = im.naturalWidth * s, h = im.naturalHeight * s;
      ctx.fillStyle = "#e7e5e1"; ctx.fillRect(0, 0, cv.width, cv.height);
      ctx.drawImage(im, (cv.width - w) / 2 + panX * dd, (cv.height - h) / 2 + panY * dd, w, h);
      cv.setAttribute("aria-label", item.name + ", 360 view, angle " + (i + 1) + " of " + n);
    }
    function two() { var v = Array.from(pts.values()); return Math.hypot(v[0].x - v[1].x, v[0].y - v[1].y); }
    cv.addEventListener("pointerdown", function (e) { cv.setPointerCapture(e.pointerId); pts.set(e.pointerId, { x: e.clientX, y: e.clientY }); vel = 0; act(); cv.focus({ preventScroll: true }); if (pts.size === 2) pinch = { d: two(), z: zoom }; });
    cv.addEventListener("pointermove", function (e) {
      var last = pts.get(e.pointerId); if (!last) return;
      var dx = e.clientX - last.x, dy = e.clientY - last.y; pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
      if (pts.size >= 2 && pinch) { setZoom(pinch.z * two() / (pinch.d || 1)); return; }
      if (zoom > 1.02) { panX += dx; panY += dy; clampPan(); dirty = true; return; }
      var step = -dx / (cv.clientWidth / (n * 0.8)); pos += step; vel = Math.max(-1.2, Math.min(1.2, vel * 0.5 + step * 0.5)); dirty = true;
    });
    function up(e) { pts.delete(e.pointerId); if (pts.size < 2) pinch = null; }
    cv.addEventListener("pointerup", up); cv.addEventListener("pointercancel", up);
    cv.addEventListener("wheel", function (e) { e.preventDefault(); act(); setZoom(zoom * (e.deltaY < 0 ? 1.12 : 0.89)); }, { passive: false });
    cv.addEventListener("dblclick", function () { act(); setZoom(zoom > 1.05 ? 1 : 2.2); });
    function key(e) {
      if (e.key === "ArrowLeft") { act(); vel = 0; pos = Math.round(pos) - 1; dirty = true; e.preventDefault(); }
      else if (e.key === "ArrowRight") { act(); vel = 0; pos = Math.round(pos) + 1; dirty = true; e.preventDefault(); }
      else if (e.key === "+" || e.key === "=") { act(); setZoom(zoom * 1.25); }
      else if (e.key === "-") { act(); setZoom(zoom / 1.25); }
      else if (e.key === "0") { act(); setZoom(1); }
    }
    size(); raf = requestAnimationFrame(frame);
    window.addEventListener("keydown", key); window.addEventListener("resize", size);
    return function () { alive = false; cancelAnimationFrame(raf); window.removeEventListener("keydown", key); window.removeEventListener("resize", size); };
  }

  // Full-screen 360 mode with the "Wear it with" rail.
  function viewer(host, data) {
    var main = data.main, cur = main, stop = null;
    var barLeft = el("span"), stage = el("div", { class: "stage" }), info = el("div", { class: "info" }), list = el("ul");
    var box = el("div", { class: "viewer", role: "dialog", "aria-modal": "true", "aria-label": "360 view" }, [
      el("div", { class: "bar" }, [barLeft, el("button", { text: "Close", onclick: close })]), stage, info,
      data.rail.length ? el("div", { class: "rail" }, [el("p", { text: "Wear it with" }), list]) : null]);
    function show(item) {
      cur = item; if (stop) stop(); stop = null; stage.textContent = ""; barLeft.textContent = ""; info.textContent = "";
      var isMain = cur.slug === main.slug;
      if (isMain) barLeft.textContent = "360"; else barLeft.appendChild(el("button", { text: "Back to " + main.name, onclick: function () { show(main); } }));
      if (cur.frames) stop = spinCanvas(stage, cur); else stage.appendChild(el("img", { class: "still", src: cur.image, alt: cur.name }));
      var left = el("span"); left.appendChild(el("b", { text: cur.name })); left.appendChild(document.createTextNode(" \u00a0" + cur.size + " \u00b7 " + euro(cur.priceCents)));
      var act = el("span", { class: "act" });
      if (!cur.frames) act.appendChild(el("span", { text: "No 360 for this piece yet." }));
      if (cur.availability === "future") { act.appendChild(el("span", { text: "In a future drop" + (cur.doorTime ? ", doors open " + cur.doorTime : "") + "." })); act.appendChild(el("button", { text: "Tell me when it drops", onclick: function () { note("Preview only: on the real site this asks for an email or phone and saves it."); } })); }
      if (cur.availability === "held") act.appendChild(el("span", { text: "In someone's checkout right now." }));
      if (cur.availability === "closed") act.appendChild(el("span", { text: "View only." + (data.nextDoor ? " Doors open " + data.nextDoor + "." : " The doors are closed.") }));
      if (!isMain) act.appendChild(el("a", { href: "#piece-" + cur.slug, text: cur.availability === "open" ? "View and buy" : "View piece" }));
      info.appendChild(left); info.appendChild(act);
      list.querySelectorAll("button").forEach(function (b) { b.setAttribute("aria-pressed", b.dataset.slug === cur.slug ? "true" : "false"); });
    }
    [main].concat(data.rail).forEach(function (r) {
      var b = el("button", { title: r.name, "data-slug": r.slug, onclick: function () { show(r); } }, [el("img", { src: r.image, alt: r.name })]);
      list.appendChild(el("li", {}, [b]));
    });
    function esc(e) { if (e.key === "Escape") close(); }
    function close() { if (stop) stop(); stop = null; window.removeEventListener("keydown", esc); document.body.style.overflow = ""; box.remove(); }
    window.addEventListener("keydown", esc); document.body.style.overflow = "hidden";
    host.appendChild(box); show(main);
    cleanup.push(close);
  }

  function render() {
    var name = location.hash.slice(1) || "home";
    if (name === "off") { note("Preview only: this part needs the real server (admin, orders, payments)."); history.replaceState(null, "", "#" + (app.dataset.view || "home")); return; }
    if (!D.views[name]) { if (app.dataset.view && document.getElementById(name)) return; name = "home"; }
    cleanup.forEach(function (f) { f(); }); cleanup = [];
    app.innerHTML = D.views[name]; app.dataset.view = name; window.scrollTo(0, 0);
    var f = app.querySelector(".film"); if (f) film(f);
    var slug = name.indexOf("piece-") === 0 ? name.slice(6) : "", data = D.pieces[slug], btn = app.querySelector(".spin-btn");
    if (btn && data) btn.addEventListener("click", function () { viewer(app.querySelector(".hero"), data); });
    var bar = app.querySelector(".buybar"), mainBuy = document.getElementById("buy-main");
    if (bar && mainBuy) {
      var check = function () { var on = mainBuy.getBoundingClientRect().bottom < 0; bar.classList.toggle("on", on); bar.setAttribute("aria-hidden", String(!on)); };
      check(); window.addEventListener("scroll", check, { passive: true }); cleanup.push(function () { window.removeEventListener("scroll", check); });
    }
  }
  document.addEventListener("submit", function (e) {
    e.preventDefault();
    var pay = /checkout/.test(app.dataset.view || "");
    note(pay ? "Preview only: paying is switched off here. On the real site this goes to Mollie." : "Preview only: nothing was saved. On the real site this saves your email or phone.");
  });
  window.addEventListener("hashchange", render);
  render();
})();
