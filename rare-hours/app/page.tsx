import Link from "next/link";
import Film from "@/components/Film";
import HoldForm from "@/components/HoldForm";
import Track from "@/components/Track";
import { SCENES } from "@/lib/film";
import { dropState } from "@/lib/drops";
import { doorTime } from "@/lib/config";
import { getOffers } from "@/lib/offers";
import { getSocial, socialLinks } from "@/lib/social";
import { siteUrl } from "@/lib/config";

export default async function Home() {
  const { current, next } = await dropState();
  const offers = await getOffers();
  const social = socialLinks(await getSocial());
  return (
    <main>
      <link rel="preload" as="image" href="/film/m/001.webp" media="(max-width: 799px)" />
      <Film skip={current ? { href: "/drop", label: "Enter the drop" } : { href: "#doors", label: "Hold my spot" }} />
      <Track name="home_view" />
      {/* Shown instead of the film when the visitor asks for reduced motion. */}
      <div className="stills">
        {SCENES.map((s) => {
          const f = String(Math.round((s.from + s.to) / 2)).padStart(3, "0");
          return (
            <figure key={s.name}>
              <picture>
                <source media="(min-width: 800px) and (orientation: landscape)" srcSet={`/film/d/${f}.webp`} />
                <img src={`/film/m/${f}.webp`} alt={s.name} loading="lazy" />
              </picture>
              <figcaption><span>{s.caption[0]}</span><span>{s.caption[1]}</span></figcaption>
            </figure>
          );
        })}
      </div>
      <section className="doors" id="doors">
        {current ? (
          <>
            <h2>The doors are open.</h2>
            <p className="when">They close {doorTime(current.closes_at)}, Amsterdam time.</p>
            <Link className="enter" href="/drop">Enter the drop</Link>
          </>
        ) : next ? (
          <>
            <h2>Doors open {doorTime(next.opens_at)}.</h2>
            <p className="when">Amsterdam time. They close {doorTime(next.closes_at)}. Each piece exists once.</p>
          </>
        ) : (
          <>
            <h2>The doors are closed.</h2>
            <p className="when">The next drop has no date yet.</p>
          </>
        )}
        {offers.codePercent > 0
          ? <HoldForm label={`Exclusive: ${offers.codePercent}% off one order for people on the list. Leave your email or phone.`} button="Get my code" />
          : <HoldForm label={current ? "Hold my spot for the next drop" : "Hold my spot"} />}
      </section>
      <img className="footlogo" src="/brand/logo-on-dark.svg" alt="Rare Hours" width="230" height="140" loading="lazy" />
      <footer className="foot">
        <Link href="/drop">The pieces</Link>{social.map((l) => <a key={l.name} href={l.url} target="_blank" rel="me noopener">{l.name}</a>)}<Link href="/legal/business">Business details</Link><Link href="/legal/terms">Terms</Link>
        <Link href="/legal/privacy">Privacy</Link><Link href="/legal/returns">Returns</Link>
      </footer>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify({ "@context": "https://schema.org", "@type": "Organization", name: "Rare Hours", url: siteUrl(), logo: `${siteUrl()}/brand/logo-on-dark.svg`, sameAs: social.map((l) => l.url) }).replace(/</g, "\\u003c") }} />
    </main>
  );
}
