import Link from "next/link";
import { getSocial, socialLinks } from "@/lib/social";

export default async function Menu() {
  const links = socialLinks(await getSocial());
  return (
    <main className="page menu">
      <Link href="/">Home</Link>
      <Link href="/drop">The pieces</Link>
      {links.map((l) => <a key={l.name} href={l.url} target="_blank" rel="me noopener">{l.name}</a>)}
      <div className="small">
        <Link href="/legal/business">Business details</Link><Link href="/legal/terms">Terms</Link>
        <Link href="/legal/privacy">Privacy</Link><Link href="/legal/returns">Returns</Link>
      </div>
    </main>
  );
}
