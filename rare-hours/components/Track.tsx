"use client";
import { useEffect } from "react";

export function track(name: string, slug = "") {
  try { navigator.sendBeacon("/api/event", new Blob([JSON.stringify({ name, slug })], { type: "application/json" })); } catch {}
}
// Counts one page view. Renders nothing.
export default function Track({ name, slug }: { name: string; slug?: string }) {
  useEffect(() => { track(name, slug); }, [name, slug]);
  return null;
}
