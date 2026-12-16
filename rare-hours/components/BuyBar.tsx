"use client";
import { useEffect, useState } from "react";

// On a phone the Buy button scrolls away while someone reads the facts. This keeps it one thumb away:
// a slim bar that appears only while the main button is out of view.
export default function BuyBar({ href, name, price }: { href: string; name: string; price: string }) {
  const [show, setShow] = useState(false);
  useEffect(() => {
    const main = document.getElementById("buy-main"); if (!main) return;
    const check = () => setShow(main.getBoundingClientRect().bottom < 0);
    check(); window.addEventListener("scroll", check, { passive: true });
    return () => window.removeEventListener("scroll", check);
  }, []);
  return (
    <div className={`buybar${show ? " on" : ""}`} aria-hidden={!show}>
      <span><b>{name}</b> {price}</span>
      <a href={href} tabIndex={show ? 0 : -1}>Buy now</a>
    </div>
  );
}
