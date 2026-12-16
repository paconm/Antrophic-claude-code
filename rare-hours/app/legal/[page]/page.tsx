import { notFound } from "next/navigation";

// EMPTY TEMPLATES. Rare Hours fills these in before going live. Nothing here is legal advice.
const PAGES: Record<string, { title: string; sections: [string, string][] }> = {
  business: { title: "Business details", sections: [
    ["Company", "Trading name, legal form and registered address."],
    ["Registration", "KVK number and VAT (btw) number."],
    ["Contact", "Email address, and a phone number or other fast way to reach you."],
  ] },
  terms: { title: "Terms", sections: [
    ["Who we are", "Refer to the business details."],
    ["Ordering and payment", "How an order is made, when the contract exists, accepted payment methods, prices including VAT."],
    ["Second-hand goods and condition", "How condition grades and flaw photos describe each piece. Whether the VAT margin scheme applies."],
    ["Authenticity", "What you check, and what you promise if a piece turns out not to be genuine."],
    ["Delivery", "Carriers, delivery times, countries, shipping cost, risk in transit."],
    ["Complaints and law", "How to complain, response time, applicable law."],
  ] },
  privacy: { title: "Privacy", sections: [
    ["What we collect", "Order details, email or phone for drop reminders, payment data handled by Mollie."],
    ["Why and on what legal basis", "Contract, consent for reminders, legal obligations (tax records)."],
    ["Who receives it", "Mollie, the email provider, the hosting and database providers, the carrier."],
    ["How long we keep it", "Retention periods per kind of data."],
    ["Your rights", "Access, correction, deletion, objection, complaint to the Autoriteit Persoonsgegevens, and how to withdraw from reminders."],
  ] },
  returns: { title: "Returns", sections: [
    ["Right of withdrawal", "The 14-day period for online purchases, how to tell you, and the model withdrawal form."],
    ["Sending it back", "Address, who pays return shipping, the condition the piece must be in."],
    ["Refund", "How and when the money is returned."],
    ["Faults", "What a buyer can do if a piece is not as described."],
  ] },
};

export default async function Legal({ params }: { params: Promise<{ page: string }> }) {
  const page = PAGES[(await params).page];
  if (!page) notFound();
  return (
    <main className="page">
      <h1>{page.title}</h1>
      <p className="fill">Template. To be filled in by Rare Hours before the shop goes live.</p>
      {page.sections.map(([h, hint]) => (
        <section key={h}><h2>{h}</h2><p className="fill">To fill in: {hint}</p></section>
      ))}
    </main>
  );
}
