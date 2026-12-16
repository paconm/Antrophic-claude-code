"use client";
import { useState } from "react";

// "Hold my spot": one field, email or phone.
export default function HoldForm({ slug, label = "Hold my spot", button = "Hold my spot" }: { slug?: string; label?: string; button?: string }) {
  const [value, setValue] = useState("");
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);
  const [code, setCode] = useState<{ code: string; percent: number } | null>(null);
  async function submit(e: React.FormEvent) {
    e.preventDefault(); setBusy(true); setNote("");
    const r = await fetch("/api/hold", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ contact: value, slug }) }).catch(() => null);
    setBusy(false);
    if (r?.ok) {
      const j = await r.json().catch(() => null);
      if (j?.code) setCode({ code: j.code, percent: j.percent });
      setNote("Done. We'll tell you before the doors open."); setValue("");
    }
    else setNote(r?.status === 400 ? "That doesn't look like an email address or a phone number." : "That didn't go through. Please try again.");
  }
  return (
    <form className="hold" onSubmit={submit}>
      <label htmlFor={`hold-${slug ?? "drop"}`}>{label}</label>
      <div className="row">
        <input id={`hold-${slug ?? "drop"}`} value={value} onChange={(e) => setValue(e.target.value)} placeholder="Email or phone" autoComplete="email" inputMode="email" required />
        <button disabled={busy}>{button}</button>
      </div>
      <p className="note" role="status">{note}</p>
      {code && <p className="got" role="status">Your code: <b>{code.code}</b><span>{code.percent}% off one order. Enter it at checkout.</span></p>}
    </form>
  );
}
