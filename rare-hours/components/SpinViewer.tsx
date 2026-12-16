"use client";
import { useEffect, useRef, useState } from "react";
import type { RailItem } from "@/lib/pieces";
import { track } from "./Track";

const euro = (c: number) => new Intl.NumberFormat("en-NL", { style: "currency", currency: "EUR", minimumFractionDigits: c % 100 ? 2 : 0 }).format(c / 100);

// One piece's spin: real photos only, drawn to a canvas.
// Drag or swipe to turn (with inertia), pinch or wheel to zoom, arrow keys to step, one turn on open.
function SpinCanvas({ frames, poster, name }: { frames: string[]; poster: string; name: string }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const [loaded, setLoaded] = useState(0);
  const [touched, setTouched] = useState(false);

  useEffect(() => {
    const cv = canvas.current!, ctx = cv.getContext("2d")!, n = frames.length;
    const calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const imgs: (HTMLImageElement | null)[] = new Array(n).fill(null);
    let posterImg: HTMLImageElement | null = null;
    let pos = 0, vel = 0, zoom = 1, panX = 0, panY = 0, dirty = true, alive = true, raf = 0, count = 0;
    let auto: { t0: number } | null = null, userActed = false;
    const pts = new Map<number, { x: number; y: number }>();
    let pinch: { d: number; z: number } | null = null;

    const p = new Image(); p.onload = () => { posterImg = p; dirty = true; }; p.src = poster; // poster first
    let next = 0;
    const pump = () => {
      if (!alive || next >= n) return;
      const i = next++, im = new Image();
      im.decoding = "async";
      im.onload = () => { imgs[i] = im; count++; setLoaded(count); dirty = true; if (count === n && !userActed && !calm) auto = { t0: performance.now() }; pump(); };
      im.onerror = pump; im.src = frames[i];
    };
    for (let k = 0; k < 4; k++) pump(); // frames after

    const size = () => { const d = Math.min(window.devicePixelRatio || 1, 2); cv.width = Math.round(cv.clientWidth * d); cv.height = Math.round(cv.clientHeight * d); dirty = true; };
    const act = () => { userActed = true; auto = null; setTouched(true); };
    const clampPan = () => {
      const mx = (zoom - 1) * cv.clientWidth / 2, my = (zoom - 1) * cv.clientHeight / 2;
      panX = Math.max(-mx, Math.min(mx, panX)); panY = Math.max(-my, Math.min(my, panY));
      if (zoom <= 1.01) { zoom = 1; panX = panY = 0; }
    };
    const setZoom = (z: number) => { zoom = Math.max(1, Math.min(4, z)); clampPan(); dirty = true; };

    const frame = (now: number) => {
      raf = requestAnimationFrame(frame);
      if (auto) { // one full turn, eased, then stop
        const t = Math.min(1, (now - auto.t0) / 2600), e = t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
        pos = e * n; dirty = true; if (t >= 1) { auto = null; pos = 0; }
      } else if (!pts.size && Math.abs(vel) > 0.01) { pos += vel; vel *= calm ? 0 : 0.92; dirty = true; }
      if (!dirty) return; dirty = false;
      const i = ((Math.round(pos) % n) + n) % n;
      let im = imgs[i];
      if (!im) for (let d = 1; d < n && !im; d++) im = imgs[(i + d) % n] ?? imgs[(i - d + n) % n];
      im = im ?? posterImg; if (!im) return;
      const d = cv.width / cv.clientWidth;
      const s = Math.min(cv.width / im.naturalWidth, cv.height / im.naturalHeight) * zoom; // contain
      const w = im.naturalWidth * s, h = im.naturalHeight * s;
      ctx.fillStyle = "#e7e5e1"; ctx.fillRect(0, 0, cv.width, cv.height);
      ctx.drawImage(im, (cv.width - w) / 2 + panX * d, (cv.height - h) / 2 + panY * d, w, h);
      cv.setAttribute("aria-label", `${name}, 360 view, angle ${i + 1} of ${n}`);
    };

    const down = (e: PointerEvent) => { cv.setPointerCapture(e.pointerId); pts.set(e.pointerId, { x: e.clientX, y: e.clientY }); vel = 0; act(); cv.focus({ preventScroll: true });
      if (pts.size === 2) { const [a, b] = [...pts.values()]; pinch = { d: Math.hypot(a.x - b.x, a.y - b.y), z: zoom }; } };
    const move = (e: PointerEvent) => {
      const last = pts.get(e.pointerId); if (!last) return;
      const dx = e.clientX - last.x, dy = e.clientY - last.y; pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
      if (pts.size >= 2 && pinch) { const [a, b] = [...pts.values()]; setZoom(pinch.z * Math.hypot(a.x - b.x, a.y - b.y) / (pinch.d || 1)); return; }
      if (zoom > 1.02) { panX += dx; panY += dy; clampPan(); dirty = true; return; }
      const step = -dx / (cv.clientWidth / (n * 0.8)); // a swipe across the screen is most of a turn
      pos += step; vel = Math.max(-1.2, Math.min(1.2, vel * 0.5 + step * 0.5)); dirty = true;
    };
    const up = (e: PointerEvent) => { pts.delete(e.pointerId); if (pts.size < 2) pinch = null; };
    const wheel = (e: WheelEvent) => { e.preventDefault(); act(); setZoom(zoom * (e.deltaY < 0 ? 1.12 : 0.89)); };
    const dbl = () => { act(); setZoom(zoom > 1.05 ? 1 : 2.2); };
    const key = (e: KeyboardEvent) => {
      if (e.key === "ArrowLeft") { act(); vel = 0; pos = Math.round(pos) - 1; dirty = true; e.preventDefault(); }
      else if (e.key === "ArrowRight") { act(); vel = 0; pos = Math.round(pos) + 1; dirty = true; e.preventDefault(); }
      else if (e.key === "+" || e.key === "=") { act(); setZoom(zoom * 1.25); }
      else if (e.key === "-") { act(); setZoom(zoom / 1.25); }
      else if (e.key === "0") { act(); setZoom(1); }
    };
    size(); raf = requestAnimationFrame(frame);
    cv.addEventListener("pointerdown", down); cv.addEventListener("pointermove", move);
    cv.addEventListener("pointerup", up); cv.addEventListener("pointercancel", up);
    cv.addEventListener("wheel", wheel, { passive: false }); cv.addEventListener("dblclick", dbl);
    window.addEventListener("keydown", key); window.addEventListener("resize", size);
    return () => { alive = false; cancelAnimationFrame(raf); window.removeEventListener("keydown", key); window.removeEventListener("resize", size); };
  }, [frames, poster, name]);

  const pct = Math.round((loaded / frames.length) * 100);
  return (
    <>
      <canvas ref={canvas} role="img" tabIndex={0} aria-label={`${name}, 360 view`} />
      <span className="load" style={{ width: `${pct}%`, opacity: pct >= 100 ? 0 : 1 }} />
      <span className="hint" style={{ opacity: touched ? 0 : 1 }}>Drag to turn. Pinch to zoom.</span>
    </>
  );
}

function Notify({ slug }: { slug: string }) {
  const [open, setOpen] = useState(false), [v, setV] = useState(""), [msg, setMsg] = useState("");
  if (msg) return <span role="status">{msg}</span>;
  if (!open) return <button onClick={() => setOpen(true)}>Tell me when it drops</button>;
  return (
    <form onSubmit={async (e) => {
      e.preventDefault();
      const r = await fetch("/api/hold", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ contact: v, slug }) }).catch(() => null);
      setMsg(r?.ok ? "Done. We'll tell you." : ""); if (!r?.ok) alert("Enter an email address or a phone number.");
    }}>
      <input autoFocus value={v} onChange={(e) => setV(e.target.value)} placeholder="Email or phone" aria-label="Email or phone" required />
      <button>Tell me</button>
    </form>
  );
}

// The full-screen 360 mode, with the "wear it with" rail. Tapping a rail piece swaps it in without leaving.
export default function SpinViewer({ main, rail, nextDoor, onClose }: { main: RailItem; rail: RailItem[]; nextDoor: string | null; onClose: () => void }) {
  const [cur, setCur] = useState<RailItem>(main);
  useEffect(() => {
    const k = (e: KeyboardEvent) => { if (e.key === "Escape") onClose(); };
    window.addEventListener("keydown", k); const o = document.body.style.overflow; document.body.style.overflow = "hidden";
    return () => { window.removeEventListener("keydown", k); document.body.style.overflow = o; };
  }, [onClose]);
  const isMain = cur.slug === main.slug;
  return (
    <div className="viewer" role="dialog" aria-modal="true" aria-label="360 view">
      <div className="bar">
        <span>{isMain ? "360" : <button onClick={() => setCur(main)}>Back to {main.name}</button>}</span>
        <button onClick={onClose}>Close</button>
      </div>
      <div className="stage">
        {cur.frames ? <SpinCanvas key={cur.slug} frames={cur.frames} poster={cur.image} name={cur.name} /> : <img className="still" src={cur.image} alt={cur.name} />}
      </div>
      <div className="info">
        <span><b>{cur.name}</b> &nbsp;{cur.size} · {euro(cur.priceCents)}</span>
        <span className="act">
          {!cur.frames && <span>No 360 for this piece yet.</span>}
          {cur.availability === "future" && <><span>In a future drop{cur.doorTime ? `, doors open ${cur.doorTime}` : ""}.</span><Notify key={cur.slug} slug={cur.slug} /></>}
          {cur.availability === "held" && <span>In someone&apos;s checkout right now.</span>}
          {cur.availability === "closed" && <span>View only.{nextDoor ? ` Doors open ${nextDoor}.` : " The doors are closed."}</span>}
          {!isMain && <a href={`/piece/${cur.slug}`}>{cur.availability === "open" ? "View and buy" : "View piece"}</a>}
        </span>
      </div>
      {rail.length > 0 && (
        <div className="rail">
          <p>Wear it with</p>
          <ul>
            {[main, ...rail].map((r) => (
              <li key={r.slug}><button aria-pressed={r.slug === cur.slug} onClick={() => { setCur(r); if (r.slug !== main.slug) track("rail_tap", r.slug); }} title={r.name}><img src={r.image} alt={r.name} /></button></li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}
