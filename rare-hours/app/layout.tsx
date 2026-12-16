import type { Metadata, Viewport } from "next";
import { Instrument_Serif, Inter } from "next/font/google";
import Link from "next/link";
import "./globals.css";
import Atmosphere from "@/components/Atmosphere";
import { siteUrl } from "@/lib/config";

const serif = Instrument_Serif({ subsets: ["latin"], weight: "400", variable: "--font-serif", display: "swap" });
const sans = Inter({ subsets: ["latin"], variable: "--font-sans", display: "swap" });

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl()),
  openGraph: { siteName: "Rare Hours", type: "website" },
  title: "Rare Hours",
  description: "Checked second-hand designer pieces, sold in short timed drops. Each piece exists once.",
};
export const viewport: Viewport = { width: "device-width", initialScale: 1, viewportFit: "cover", themeColor: "#0b0b0a" };
// Every page reads the real clock and live stock, so nothing is prebuilt.
export const dynamic = "force-dynamic";

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${serif.variable} ${sans.variable}`}>
      <body>
        <Atmosphere />
        <header className="top">
          <Link href="/" aria-label="Rare Hours, home"><img src="/brand/monogram-one-colour-white.svg" alt="Rare Hours" width="34" height="30" /></Link>
          <Link href="/menu">Menu</Link>
        </header>
        {children}
      </body>
    </html>
  );
}
