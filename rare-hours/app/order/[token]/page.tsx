import Link from "next/link";
import { notFound, redirect } from "next/navigation";
import { one } from "@/lib/db";
import { settle, syncPayment } from "@/lib/checkout";
import { euro } from "@/lib/config";
import type { Order, Product } from "@/lib/types";

async function finishTest(token: string, result: "paid" | "failed") {
  "use server";
  const o = await one<Order>("SELECT * FROM orders WHERE token=$1", [token]);
  if (o?.test && !o.mollie_id) await settle(token, result); // only orders created without Mollie can be completed this way
  redirect(`/order/${token}`);
}

export default async function OrderPage({ params }: { params: Promise<{ token: string }> }) {
  const { token } = await params;
  let o = await one<Order>("SELECT * FROM orders WHERE token=$1", [token]);
  if (!o) notFound();
  if (o.status === "pending" && o.mollie_id) { // the buyer came back from Mollie: ask Mollie what happened
    try { await syncPayment(o.mollie_id); } catch (e) { console.error(e); }
    o = (await one<Order>("SELECT * FROM orders WHERE token=$1", [token]))!;
  }
  const p = (await one<Product>("SELECT * FROM products WHERE id=$1", [o.product_id]))!;
  const total = euro(o.price_cents + o.shipping_charge_cents);
  return (
    <main className="page">
      {o.status === "paid" && <><h1>It&apos;s yours.</h1><p>{p.name}, size {p.size}. {total} paid. Order #{o.id}.</p><p>A confirmation is on its way to {o.email}. We ship to {o.address}, {o.postcode} {o.city}.</p></>}
      {o.status === "pending" && o.mollie_id && <><h1>Waiting for your payment.</h1><p>We have not had the result from your bank yet. This page updates when you reload it.</p></>}
      {o.status === "pending" && !o.mollie_id && (
        <>
          <h1>Test payment</h1>
          <p>No payment provider is connected on this preview, so no money moves. {p.name}, {total}. The piece is held for you while this page is open.</p>
          <form action={finishTest.bind(null, token, "paid")}><button className="buy">Complete test payment</button></form>
          <form action={finishTest.bind(null, token, "failed")} style={{ marginTop: 16 }}><button className="linkbtn">Cancel and release the piece</button></form>
        </>
      )}
      {(o.status === "failed" || o.status === "expired") && <><h1>Not paid.</h1><p>The payment did not go through and nothing was charged. The piece has been released.</p><p><Link href={`/piece/${p.slug}`}>Back to the piece</Link></p></>}
      {o.status === "refunded" && <><h1>Refunded.</h1><p>Your payment arrived after the hold on this piece had ended and it went to someone else. The full amount is being returned to you.</p></>}
      {o.test && o.status === "paid" && <p className="quiet">Test order. No money moved.</p>}
    </main>
  );
}
