import Link from "next/link";

export default function Menu() {
  return (
    <main className="page menu">
      <Link href="/">Home</Link>
      <Link href="/drop">The pieces</Link>
      <div className="small">
        <Link href="/legal/business">Business details</Link><Link href="/legal/terms">Terms</Link>
        <Link href="/legal/privacy">Privacy</Link><Link href="/legal/returns">Returns</Link>
      </div>
    </main>
  );
}
