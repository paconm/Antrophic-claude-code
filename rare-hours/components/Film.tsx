"use client";
import { useEffect, useRef, useState } from "react";
import { FILM_FRAMES, SCENES } from "@/lib/film";

// The home film. Native scrolling moves through a tall section; the scroll position picks the frame.
// No scroll-jacking: the page scrolls exactly as the browser wants, the canvas only follows.
export default function Film({ skip }: { skip: { href: string; label: string } }) {
  const section = useRef<HTMLElement>(null);
  const canvas = useRef<HTMLCanvasElement>(null);
  const [scene, setScene] = useState(0);
  const [shown, setShown] = useState(true);

  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return; // stills are shown instead
    const cv = canvas.current!, el = section.current!, ctx = cv.getContext("2d")!;
    const dir = window.innerWidth < 800 || window.innerHeight > window.innerWidth ? "m" : "d";
    const imgs: (HTMLImageElement | null)[] = new Array(FILM_FRAMES).fill(null);
    let cur = 0, target = 0, drawn = -1, raf = 0, alive = true, lastScene = 0;

    // Load order: first frame, then a coarse pass, then the gaps, so scrubbing works early.
    const order: number[] = [];
    for (const step of [16, 8, 4, 2, 1]) for (let i = 0; i < FILM_FRAMES; i += step) if (!order.includes(i)) order.push(i);
    let next = 0;
    const pump = () => {
      if (!alive || next >= order.length) return;
      const i = order[next++], im = new Image();
      im.decoding = "async";
      im.onload = () => { imgs[i] = im; drawn = -1; kick(); pump(); };
      im.onerror = pump;
      im.src = `/film/${dir}/${String(i + 1).padStart(3, "0")}.webp`;
    };
    for (let k = 0; k < 6; k++) pump();

    const size = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      cv.width = Math.round(cv.clientWidth * dpr); cv.height = Math.round(cv.clientHeight * dpr); drawn = -1; kick();
    };
    const nearest = (i: number) => {
      for (let d = 0; d < FILM_FRAMES; d++) { if (imgs[i - d]) return imgs[i - d]!; if (imgs[i + d]) return imgs[i + d]!; }
      return null;
    };
    const draw = () => {
      const i = Math.max(0, Math.min(FILM_FRAMES - 1, Math.round(cur)));
      if (i === drawn) return;
      const im = nearest(i); if (!im) return;
      const s = Math.max(cv.width / im.naturalWidth, cv.height / im.naturalHeight); // cover
      const w = im.naturalWidth * s, h = im.naturalHeight * s;
      ctx.drawImage(im, (cv.width - w) / 2, (cv.height - h) / 2, w, h);
      drawn = i;
      const sc = SCENES.findIndex((x) => i + 1 >= x.from && i + 1 <= x.to);
      if (sc !== lastScene && sc >= 0) { lastScene = sc; setShown(false); setTimeout(() => { if (alive) { setScene(sc); setShown(true); } }, 220); }
    };
    const tick = () => {
      raf = 0;
      cur += (target - cur) * 0.2;
      if (Math.abs(target - cur) < 0.05) cur = target;
      draw();
      if (cur !== target) kick();
    };
    const kick = () => { if (!raf && alive) raf = requestAnimationFrame(tick); };
    const onScroll = () => {
      const r = el.getBoundingClientRect(), span = r.height - window.innerHeight;
      target = Math.max(0, Math.min(1, -r.top / span)) * (FILM_FRAMES - 1);
      kick();
    };
    size(); onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", size);
    return () => { alive = false; cancelAnimationFrame(raf); window.removeEventListener("scroll", onScroll); window.removeEventListener("resize", size); };
  }, []);

  const c = SCENES[scene].caption;
  return (
    <section className="film" ref={section} aria-label="Film: one jacket, from sealed bag to worn">
      <div className="film-stage">
        <canvas ref={canvas} aria-hidden="true" />
        <p className={`cap${shown ? "" : " out"}`} aria-live="polite"><span>{c[0]}</span><span>{c[1]}</span></p>
        <a className="skip" href={skip.href}>{skip.label}</a>
      </div>
    </section>
  );
}
