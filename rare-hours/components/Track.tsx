"use client";
import { useEffect } from "react";

// Where this visit came from: "tiktok" or "instagram" when the link said so (?utm_source=...) or the visitor
// arrived from one of those sites. Kept for this browser tab only (sessionStorage); no cookie, no visitor id.
function source(): string {
  try {
    const saved = sessionStorage.getItem("src"); if (saved !== null) return saved;
    const hint = (new URLSearchParams(location.search).get("utm_source") ?? "") + " " + document.referrer;
    const s = /tiktok/i.test(hint) ? "tiktok" : /instagram/i.test(hint) ? "instagram" : "";
    sessionStorage.setItem("src", s); return s;
  } catch { return ""; }
}
export function track(name: string, slug = "") {
  try { navigator.sendBeacon("/api/event", new Blob([JSON.stringify({ name, slug, src: source() })], { type: "application/json" })); } catch {}
}
// Counts one page view. Renders nothing.
export default function Track({ name, slug }: { name: string; slug?: string }) {
  useEffect(() => { track(name, slug); }, [name, slug]);
  return null;
}
