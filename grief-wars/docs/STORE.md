# GRIEF WARS: the store (Phase 8, server side)

Code: `src/shared/StoreDefs.luau` (catalogue, data only) and `src/server/Store.luau` (rules). Saved data: `profile.store` in `Data.luau`.

Nothing here has run in Roblox Studio yet. It passes the Luau compile check, and the odds tables were simulated outside Studio (400 000 openings per capsule, measured within 0.1 points of the table). See "To test in Studio" at the end.

Lines marked **decision, owner may change** are choices I took from the proposals in `docs/phases/phase-08-monetization.md`. Prices marked **suggestion** are only that.

## 1. What each pass does, exactly

| Pass | Key | What it does | Random? |
| --- | --- | --- | --- |
| Legendary Pass | `LegendaryPass` | Every Legendary item appears in the "owned" list on the spin screen and can be picked at round start, without the 3 wins. Does not unlock them permanently in the save: the pass is the unlock. | no |
| Mythic Pass | `MythicPass` | The same for Mythic items, without the 10-win streak. | no |
| VIP | `VIP` | A VIP tag (player attribute `GW_VIP`), the Fancy Pants trail (`trail_vip`), +1 free daily spin, +20% coins from rounds. No power in a round. | only the extra spin |
| 2x Luck | `Luck2x` | Doubles the Epic, Legendary and Mythic chances of the **round spin only** (not capsules). The spin screen already receives the real, doubled odds from the server. | yes |
| Extra Reroll | `ExtraReroll` | Once per round, redraw the 3 choices (same rarity). | yes |

Details:
- VIP coins: `Progress` fires `"coins"` with what a round paid; `Store` listens and adds 20% (rounded) with `Data.addCoins`, plus a toast "VIP bonus: +N coins". The round-end screen shows the coins **without** the bonus. Private servers pay no coins, so no bonus there.
- VIP daily spin: the Daily module calls `Store.extraDailySpins(player)` (returns 1 or 0); the same number is in the view as `store.extraDailySpins`. The day it was used is stored in `daily.vipSpin`.
- Cosmetics that can be seen today: only **trails** (a coloured trail behind the character) and the **VIP tag** above the head. Skins, grief effects, fall animations, emotes and hats are "coming soon" (`StoreDefs.LiveCategories`): they cannot be bought or swapped for shards, and cannot be equipped. A random prize of those kinds (capsule, garden, daily spin, battle pass) is still handed out and kept, shown as "Wear it in a later update", so no odds table changed. Do not create the Mega Capsule products in the Creator Dashboard before these categories are built: most of the pool would not be wearable.
- The VIP trail is never saved: it counts as owned for as long as the pass is owned.
- Pass ownership is asked from Roblox on join (`UserOwnsGamePassAsync`, in `pcall`, one retry) and kept per player. After Roblox's purchase prompt closes we ask Roblox again (up to 6 times, 5 s apart); the "purchase finished" signal alone is never trusted.
- A pass with id 0 is owned by nobody and cannot be bought.

## 2. Capsules and their odds

Both capsules draw from the same pool: all 45 cosmetics (9 skins, 9 trails, 9 grief effects, 9 fall animations, 9 emotes; per rarity 15 Common, 15 Rare, 10 Epic, 5 Legendary). The VIP trail is not in the pool. First the rarity is rolled, then every cosmetic of that rarity is equally likely.

| Rarity | Goofy Capsule (250 coins) | Mega Capsule (Robux) | Chance of one named cosmetic: Goofy / Mega | Duplicate gives |
| --- | --- | --- | --- | --- |
| Common | 60% | 40% | 4.00% / 2.67% | 2 shards |
| Rare | 30% | 38% | 2.00% / 2.53% | 5 shards |
| Epic | 8.5% | 17% | 0.85% / 1.70% | 15 shards |
| Legendary | 1.5% | 5% | 0.30% / 1.00% | 40 shards |

No pity counter, no guaranteed item, no "x10 bonus": ten capsules are ten independent openings with these odds. The UI must show this table on the screen where a capsule is bought and opened; the server sends it (`odds`, `chanceEach`) with `store.get`, `store.intent` and every `capsule.open` answer.

Fixed prices (pick the exact cosmetic, no luck), open to every player:

| Rarity | Shards | Coins |
| --- | --- | --- |
| Common | 10 | 400 |
| Rare | 25 | 1000 |
| Epic | 60 | 3000 |
| Legendary | 150 | 9000 |

Shards for items, the slow free road: 400 shards unlock one Legendary item, 1200 one Mythic item (same save flag as earning it with wins). Divine items cannot be bought with shards or coins.

Shards used are the `"any"` shards (`profile.shards.any`), which also come from the paid pass track.

## 3. Robux purchases: confirm step and receipts

Flow for every Robux purchase:
1. The player taps a price. The client shows **our** confirm screen (name, what it does, for capsules the odds table).
2. On "yes" the client calls `store.intent`. The server checks: item exists, right tier, not owned already, not covered by a pass the player owns, product configured, policy allows, saving works. For developer products it stores the intent for 60 seconds.
3. Only if the answer is ok, the client opens Roblox's own prompt: `MarketplaceService:PromptProductPurchase(player, data.robloxId)` when `data.prompt == "product"`, `PromptGamePassPurchase` when `"gamepass"`.
4. Roblox calls `ProcessReceipt` on the server.

`ProcessReceipt`:
- Player not in this server, profile not loaded (waits up to 20 s), or `Data.isSaved(player)` false: returns `NotProcessedYet`. Roblox asks again later, at the latest on the next join.
- Purchase id already in `profile.store.receipts` (last 50 kept): nothing is given again; returns `PurchaseGranted`.
- Unknown product id, or the grant fails: `NotProcessedYet`.
- Otherwise the grant and the receipt id are written to the profile in one step with no waiting in between, and the profile is saved at once. `PurchaseGranted` is returned only when that save was really written; if it was not, Roblox is told "not yet" and asks again, and the stored receipt id stops a second grant.

What each product gives:

| Product | With a valid intent | Without one (prompt took longer than 60 s, receipt replayed on a later join, item got owned meanwhile) |
| --- | --- | --- |
| `DirectLegendary` / `DirectMythic` / `DirectDivine` | `profile.purchasedItems[id] = true` for the chosen item | +1 token of that tier in `profile.store.tokens`; spend it with `store.redeem` |
| `PaidPass` | `profile.pass.paid = true` for the current season | the same; if the track is already paid or the season changed mid-session: +1 `PaidPass` token |
| `CapsuleRobux1` / `CapsuleRobux10` | +1 / +10 in `profile.store.capsules` | the same |

The UI should offer "pick your item" whenever `store.tokens` has a token, so a slow parent-approval never looks like a lost purchase.

This was tightened after the first draft: `Data.save` now reports whether the write happened, and a purchase only counts as granted after a confirmed save.

## 4. The policy rule

On join the server calls `PolicyService:GetPolicyInfoForPlayerAsync` (in `pcall`, 3 tries). Until Roblox answers "not restricted", and whenever the call fails, the player counts as **restricted**.

For a restricted player the server refuses (not just hides):

| Thing | What happens |
| --- | --- |
| Mega Capsule products | `store.intent` refused; `capsule.open` with `kind = "robux"` refused |
| 2x Luck, Extra Reroll | `store.intent` refused; if already owned they have **no effect** (`passes.Luck2x = false`) |
| VIP's extra daily spin | 0 extra spins; tag, trail and coin bonus stay |
| Mega Capsules already owned | swapped for 30 shards each with `store.redeem { kind = "capsules" }` |

What they see instead: the same cosmetics at the fixed shard and coin prices above, and the free Goofy Capsule. The UI must not draw anything whose key is in `view.store.hidden` or whose `hidden` flag is true in `store.get`.

Known side effect: a paying player's 2x Luck and Extra Reroll are off for the first second or two after joining, until Roblox has answered the policy check.

## 5. Actions (the UI codes against this)

Call: `local ok, data = Remotes.request():InvokeServer(action, args)`. When `ok` is false, `data` is a short text for the player.

| Action | Args | Returns when ok |
| --- | --- | --- |
| `store.get` | none | see below |
| `store.intent` | `{ kind = "item", id = itemId }`, `{ kind = "pass" }` (paid battle pass track), `{ kind = "capsule", id = "CapsuleRobux1" or "CapsuleRobux10" }`, `{ kind = "gamepass", id = passKey }` | `{ kind, id, prompt = "product" or "gamepass", robloxId, name, desc }`; for products also `product` (key), `expiresIn = 60`; for capsules also `odds`, `chanceEach` |
| `store.redeem` | `{ kind = "item", id = itemId }` (uses a token of the item's tier), `{ kind = "pass" }`, `{ kind = "capsules" }` (restricted players only) | item: `{ kind, id, name, rarity, tokens }`; pass: `{ kind, tokens }`; capsules: `{ kind, shardsGiven, shards }` |
| `capsule.open` | `{ kind = "coin" or "robux", count = 1..10 }` (`count` optional, default 1). `coin` costs 250 coins each; `robux` uses owned Mega Capsules | `{ kind, results = { { id, name, category, rarity, duplicate, shards } }, shardsTotal, odds, chanceEach, coins, capsules, shards }` |
| `cosmetic.equip` | `{ id = cosmeticId }`; to take off: `{ id = "", category = "skin" }` | `{ category, id, equipped }` |
| `cosmetic.buy` | `{ id = cosmeticId, currency = "coins" or "shards" }` | `{ id, name, category, rarity, currency, price, coins, shards }` |
| `shards.exchange` | `{ kind = "cosmetic", id = cosmeticId }` or `{ kind = "item", id = itemId }` (Legendary or Mythic only) | cosmetic: as `cosmetic.buy`; item: `{ id, name, rarity, price, shards }` |

`store.get` returns:
```
restricted, saved                      booleans
passes   = { { key, name, desc, passId, owned, active, forSale, hidden } }
products = { { key, name, desc, productId, rarity?, capsules?, forSale, hidden } }
items    = { { id, name, rarity, type, desc, counter, owned, product, forSale, canBuy, reason?, shardPrice? } }
           every Legendary, Mythic and Divine item, read live from the item list
capsules = { coin = { kind, name, coinPrice, maxPerOpen, odds, chanceEach, hidden },
             robux = { kind, name, maxPerOpen, odds, chanceEach, hidden, owned } }
duplicateShards, cosmeticShardPrice, cosmeticCoinPrice, itemShardPrice   tables by rarity
capsuleShardValue, coins, shards       numbers
tokens   = { DirectLegendary, DirectMythic, DirectDivine, PaidPass }
cosmetics = { owned = { [id] = true }, equipped = { [category] = id }, vipTrail = boolean }
```
`forSale` is false while the Roblox id is still 0: show the entry greyed out or not at all. `odds` and `chanceEach` are percent by rarity. The cosmetic catalogue itself (names, categories, rarities) is `StoreDefs.Cosmetics`, readable on the client.

Pushed with every profile update (remote `Profile`), field `store`:
```
passes = { LegendaryPass = bool, ... }   true = owned and working for this player
hidden = { [passKey or productKey] = true }
restricted, hideCoinCapsule, vip         booleans
capsules, extraDailySpins                numbers
tokens, opened = { coin, robux }
```
Player attributes any client can read: `GW_VIP` (boolean) and `GW_Cos_skin`, `GW_Cos_trail`, `GW_Cos_grief`, `GW_Cos_fall`, `GW_Cos_emote` (cosmetic id or `""`).

## 6. Ids the owner must create in the Creator Dashboard

Put each id in `StoreDefs.luau` in place of the 0. All Robux prices are a **suggestion**.

| Kind | Key | Name | Price (suggestion) |
| --- | --- | --- | --- |
| Game pass | `LegendaryPass` | Legendary Pass | 399 R$ |
| Game pass | `MythicPass` | Mythic Pass | 799 R$ |
| Game pass | `VIP` | VIP | 299 R$ |
| Game pass | `Luck2x` | 2x Luck | 249 R$ |
| Game pass | `ExtraReroll` | Extra Reroll | 149 R$ |
| Developer product | `DirectLegendary` | Legendary item | 99 R$ |
| Developer product | `DirectMythic` | Mythic item | 249 R$ |
| Developer product | `DirectDivine` | Divine item | 499 R$ |
| Developer product | `PaidPass` | Battle pass: paid track | 199 R$ |
| Developer product | `CapsuleRobux1` | 1 Mega Capsule | 25 R$ |
| Developer product | `CapsuleRobux10` | 10 Mega Capsules | 225 R$ |

## 7. Decisions taken (decision, owner may change)

1. Coins cannot be bought with Robux. There is no coin product.
2. 2x Luck applies to the round spin only, never to capsules.
3. Both ways to get Legendary and Mythic items are sold (passes and single items). To protect players, a single item cannot be bought while its pass is owned.
4. Direct sales use three price tiers, not one product per item.
5. Shards: prices in section 2; shards can also unlock Legendary and Mythic items.
6. Any cosmetic can be bought at a fixed price by everyone, not only by restricted players. Added action `cosmetic.buy` for the coin price.
7. No exclusive cosmetics in the Mega Capsule: it has better odds, not a different pool.
8. Random passes a restricted player already owns are switched off, not just hidden.
9. A purchase with no usable intent becomes a token instead of a guess.
10. The paid battle pass track is sold as a developer product per season (the existing season reset clears it).
11. No trading, no limited-time flags, no stock counts, no countdowns anywhere in the store. Nothing paid touches the garden or raids.

## 8. Open questions for the owner

- **Pay-to-win, said plainly.** The Legendary and Mythic passes, single item sales and above all Divine items sell power in a game played mostly by children. Every item has a counter and a free player can win every round, but some players and parents will still call it pay-to-win, and they will have a point. Mitigations to choose from: keep Divine items out of ranked rounds (nothing is built for this yet), show the counter on the kill feed when a Divine item is used, or sell cosmetics only. Your call before launch.
- Restricted players and coins: VIP's coin bonus and the paid pass track (coins, spin tickets) are a Robux road to coins, and coins open Goofy Capsules and may buy spins. Is that inside the paid-random-items rule? If yes, set `StoreDefs.RestrictedBlocksCoinCapsule = true` (built, off by default) and decide the same for ticket spins in the Daily module. Roblox's current policy text must be read before launch; I could not check it from here.
- The paid pass track ends with the season: a deadline on a paid product. Inside your "no pressure" rule?
- Divine items: none exist in the item list yet. The store sells whatever has rarity `Divine` as soon as it is added.
- Battle pass cosmetics (`pass_s<season>_<level>`) are given by `Progress` but are not in the cosmetic catalogue, so they cannot be equipped yet.
- Should the 60-second intent be longer? Asking a parent can take more than a minute; today that purchase becomes a token.

## 9. To test in Studio (unverified guesses)

- `UserOwnsGamePassAsync` can keep answering "no" for a while after a purchase in the same server. If it outlasts the 30 s of re-asking, the pass only starts working on the next join.
- `ProcessReceipt` waits (profile load, save). Check that test purchases, an interrupted purchase and a rejoin each deliver exactly once.
- `GetPolicyInfoForPlayerAsync` in Studio: use the test policy settings to confirm that nothing with `hidden` is drawn.
- Roblox requires `ProcessReceipt` to be set in exactly one script: no other module may set it.

## Cosmetics that do not come from the store

- `trail_melon_sparkle`, `skin_cactus_tophat` (garden) and `hat_wobbly_crown` (daily spin) are in `StoreDefs.Cosmetics` with a `source`, so they can be equipped but never bought or pulled from a capsule. `hat` is a sixth category (attribute `GW_Cos_hat`).
- Battle pass cosmetics are named `pass_s<season>_<level>` (levels 10, 20, 30 of the paid track: a trail, a grief effect, a skin). `StoreDefs.CosmeticById[id]` builds their entry on demand for any season; they are not in the `StoreDefs.Cosmetics` list, so a screen that lists owned cosmetics must also walk `profile.cosmetics.owned`.
