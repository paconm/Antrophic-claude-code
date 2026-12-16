# Rare Hours shop

Web shop for timed drops of checked second-hand designer pieces. Next.js (App Router), TypeScript, Postgres.
It lives in this folder and shares nothing with the game in the rest of the repo.

## Run it here

```
cd rare-hours
npm install
npm run dev        # http://localhost:3000, admin at /admin (password "rarehours" locally)
```

With no settings it uses a built-in database and stores files in `.data/`. Payments run as a marked test payment.

## Put it on Vercel with Neon (about five minutes, no terminal)

1. vercel.com > Add New > Project > import this GitHub repo. Set **Root Directory** to `rare-hours`. Deploy (the first build may fail until step 2; that is fine).
2. In the project: **Storage** > Create Database > **Neon** (pick an EU region) > connect to all environments. This adds `DATABASE_URL` by itself.
3. **Storage** > Create > **Blob** > connect. This adds `BLOB_READ_WRITE_TOKEN` by itself. Uploaded photos and spin frames go here.
4. **Settings > Environment Variables**: add `ADMIN_PASSWORD` and `SESSION_SECRET` (any long random text). Later: `MOLLIE_API_KEY`
   (a `test_` key for Preview, the `live_` key for Production only), `RESEND_API_KEY`, `EMAIL_FROM`, `ORDERS_EMAIL`, `SITE_URL`.
5. Deployments > Redeploy. Tables and the test pieces are created on the first visit. Every push to a branch gets its own preview link.

All settings are listed in `.env.example`. Keys are only ever read from the environment.

## Where things are

| What | File |
| --- | --- |
| "Wear it with" rules (edit to tune) | `lib/matching-rules.ts` (`npm run test:rules` checks them) |
| Shop settings: shipping price, checkout hold, minimum spin angles | `lib/config.ts` |
| Background (haze and lamp shader) | `components/Atmosphere.tsx` |
| Home film scenes and captions | `lib/film.ts`, frames in `public/film/m` and `public/film/d` |
| 360 pipeline: sort, cut out, centre, even light, export | `lib/spin/pipeline.ts`, `lib/spin/segment.ts` |
| Background job runner | `lib/jobs.ts` (started after upload; daily cron as backup) |
| Checkout lock and Mollie | `lib/checkout.ts`, `lib/mollie.ts` |
| Drop window logic | `lib/drops.ts` |
| Test pieces | `lib/seed.ts` |
| Legal templates (empty, to fill in) | `app/legal/[page]/page.tsx` |

## Test images: what is real and what is not

Nothing in the test shop is real stock. `/test-assets` was empty, so:

- **Two example jackets and film scenes 3 to 6** come from two AI-generated clips of unbranded jackets
  (`example-footage/`, made with vidIQ's MiniMax H3 video model on 2026-12-16). `npm run examples` cuts each clip
  into 24 frames and runs them through the real 360 pipeline. They show the look only.
- **Everything else** (film scenes 1, 2 and 7, the third jacket, trousers, knits, shoes, flaw close-ups) is a plain
  generated frame from `npm run placeholders`. `placeholder-photos/` holds fake source photos for trying the upload.

Before going live: delete every test piece in the admin and replace the film frames with your own shoot.
The live shop must only show real photos of real stock; the pipeline never generates or fills in angles.

## Third-party model

`models/u2netp.onnx` is U2-Net (small), Apache-2.0, from the rembg project releases. It only predicts a
garment outline on photos with a busy background. It does not create or alter image content.
