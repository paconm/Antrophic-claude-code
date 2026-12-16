"use client";
import { useCallback, useState } from "react";
import SpinViewer from "./SpinViewer";
import { track } from "./Track";
import type { RailItem } from "@/lib/pieces";

// Full-screen photo first. "View in 360" appears only when the piece has an approved spin set.
export default function PieceStage({ main, photos, sold, sub, rail, nextDoor }: { main: RailItem; photos: string[]; sold: boolean; sub: string; rail: RailItem[]; nextDoor: string | null }) {
  const [open, setOpen] = useState(false);
  const close = useCallback(() => setOpen(false), []);
  return (
    <section className={`hero${sold ? " is-sold" : ""}`}>
      <div className="shots">
        {photos.map((src, i) => <img key={src} src={src} alt={`${main.name}, photo ${i + 1} of ${photos.length}`} fetchPriority={i === 0 ? "high" : "auto"} loading={i === 0 ? "eager" : "lazy"} />)}
      </div>
      <div className="title"><h1>{main.name}</h1><p>{sub}</p></div>
      {main.frames && <button className="spin-btn" onClick={() => { setOpen(true); track("spin_open", main.slug); }}>View in 360</button>}
      {open && <SpinViewer main={main} rail={rail} nextDoor={nextDoor} onClose={close} />}
    </section>
  );
}
