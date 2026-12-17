# Grief Garden and daily systems (Phase 6, server side)

Code: `src/shared/GardenDefs.luau` (all catalogues, odds and limits), `src/server/Daily.luau`, `src/server/Garden.luau`. Profile fields: the `daily` and `garden` tables in `Data.luau`'s `template()`.

Nothing here has run in Roblox Studio. It passes `luau-compile` only. See "Known limits".

All times are the server's `os.time()` in UTC. A "day" is `floor(os.time() / 86400)`; a shop "block" is `floor(os.time() / 14400)`. The player's device clock is never read.

## (a) What changes while the player is away?

| Feature | What changes while the player is away |
| --- | --- |
| Plots and seeds | Plants keep growing from their server planting time; anything whose time has passed is ripe on return. |
| Watering | Friends may have watered: each water makes the least-grown plant ripe 10 minutes sooner, with a message naming the friend. |
| Gifts | Gifts from friends are waiting and are handed over on join, one message per gift. |
| Raids | Someone may have nibbled coin crops (at most 20% per day) or been caught by a trap; either way there is a silly message and a new line in the raid log. |
| Revenge | Each raid that took coins leaves one revenge raid waiting in the raid log. |
| Garden traps | Nothing changes: traps are never used up, they just keep catching raiders. |
| Raids on/off sign | Nothing changes; the sign stays as the player left it and other servers respect it. |
| Login streak | The next, bigger reward is waiting. One missed day is forgiven; after two missed days the ladder starts again at day 1. |
| Daily spin | A new free spin is ready after 00:00 UTC. |
| Bounties | Three new bounties replace yesterday's at 00:00 UTC (unclaimed ones are gone). |
| Coin shop | The stock has changed (every 4 hours) and the player's purchase limits are fresh. |

## (b) Actions

Client call: `local ok, data = Remotes.request():InvokeServer(action, args)`. When `ok` is false, `data` is a short text to show the player. All ids are strings from `GardenDefs`. A **reward** is `{ kind, amount?, id?, name?, dupeCoins? }` with `kind` one of `coins`, `tickets`, `shards`, `seed`, `trap`, `cosmetic`, `nothing`; `GardenDefs.describe(reward)` gives its text.

### Daily (`Daily.luau`)

| Action | Args | Returns on success |
| --- | --- | --- |
| `daily.get` | none | `{ now, secondsToReset, secondsToRestock, login = { streak, ladderDay (1-7), ready, ladder = { { day, rewards = { reward }, text = { string } } x7 } }, spin = { freeReady, coinPrice, ticketPrice, extraLeft, odds = { { id, name, percent } } }, bounties = { { id, text, event, target, progress, coins, claimed, ready } x3 } }` |
| `daily.claimLogin` | none | `{ streak, rewards = { reward }, text = { string } }`. Fails if already claimed today. |
| `daily.spin` | `{ pay = nil \| "ticket" \| "coins" }` | `{ id, name, percent, reward, text, duplicate, paid = "free" \| "ticket" \| "coins", extraLeft, odds = { { id, name, percent } } }`. The free spin is used first even if `pay` is sent. `duplicate` is true when an owned cosmetic was turned into coins. |
| `daily.claimBounty` | `{ id }` | `{ id, coins }` |
| `shop.get` | none | `{ block, secondsToRestock, offers = { { id, name, price, limit, bought, reward } x6 } }` |
| `shop.buy` | `{ id }` (an offer id) | `{ id, reward, text, bought, limit }` |

### Garden (`Garden.luau`)

| Action | Args | Returns on success |
| --- | --- | --- |
| `garden.get` | none | `{ now, plots = { row }, ripe, plotCount, maxPlots, nextPlotPrice (nil when full), seeds = { [seedId] = count }, trapBag = { [trapId] = count }, traps = { { id, name, catch } }, trapSlots, passChance (percent a raider gets through), value (coins a raid is measured against), raidLog = { { index, userId, name, at, loot, caught, canRevenge } } (newest first), raidsOn, watersLeft, raidsLeft, visitsOpen }`. A plot row is `{ slot, empty = true }` or `{ slot, seed, name, growSeconds, remaining, ready, stolen (0-0.2), coins }`. |
| `garden.plant` | `{ plot = 1..plotCount, seed = seedId }` | `{ slot, seed, paid, readyAt }`. Uses a seed from the bag if there is one, otherwise buys it at the catalogue price (`paid`). Shop-only seeds must be in the bag. |
| `garden.harvest` | `{ plot }` | `{ slot, seed, reward, text }` |
| `garden.harvestAll` | none | `{ harvested = { { slot, seed, reward, text } } }`. Fails if nothing is ripe. |
| `garden.buyPlot` | none | `{ plotCount, paid, nextPlotPrice }` |
| `garden.placeTrap` | `{ trap = trapId }` | `{ trap, paid, traps = { trapId }, passChance }`. From the bag if owned, otherwise bought. 3 slots, each trap once. |
| `garden.removeTrap` | `{ trap = trapId }` | `{ trap, traps = { trapId }, passChance }`. The trap goes back into the bag. |
| `garden.setRaids` | `{ on = boolean }` | `{ raidsOn, canRaidAt (os.time, only when on) }` |
| `garden.visitList` | optional `{ friends = { userId, ... } }` (at most 50 ids the client knows are friends; each is checked on the server) | `{ players = { { userId, name, here, friend, hasGarden, plants, ripe, traps, raidsOn } } }`: everyone in this server plus up to 20 online friends. Must be called before raiding someone (it defines who may be raided). |
| `garden.water` | `{ userId }` | `{ watersLeft, coins (thank-you paid to the visitor), minutes }` |
| `garden.gift` | `{ userId, gift = giftId }` | `{ gift, name }` |
| `garden.raidPreview` | `{ userId }` | `{ userId, name, traps = { { id, name, catch } }, passChance, maxLoot, revenge, alreadyToday, validSeconds }`. Show this as the confirm screen. Required before `garden.raid` and `garden.revenge`; valid 120 s. |
| `garden.raid` | `{ userId }` | `{ caught, trap (name or nil), loot, passChance, text }` |
| `garden.revenge` | `{ index }` (the `index` from `raidLog`) | same as `garden.raid`. Call `garden.raidPreview { userId }` for that log line first. |

The actions `garden.visitList`, `garden.water`, `garden.gift`, `garden.raidPreview`, `garden.raid` and `garden.revenge` wait on DataStores (allow a few seconds, show a spinner), run one at a time per player, and need 1.5 s between calls.

### Profile view (sent with the `Profile` remote)

- `view.dailyView = { loginReady, spinReady, bountiesReady, ready (sum, for the badge), resetAt, restockAt }` (`os.time` values).
- `view.gardenView = { ripe, revenge }`: ripe plots and revenge raids waiting.
- `view.daily` and `view.garden` are the raw saved tables; prefer the actions above.

Messages about things that happened in the garden arrive through the `Toast` remote (at most 4, then one "and N more" line).

### How raids work (rules the server enforces)

1. Raiding costs nothing and there is no way to pay for more, faster or better raids. No Robux product, ticket or coin price is read anywhere in the raid code.
2. Loot is coins only, taken from plain coin crops. Ticket, shard and random-yield plants cannot be raided.
3. On the first raid of a UTC day the garden's coin crop value is fixed as that day's base. All raids of the day together take at most 20% of it; one raid takes 5% (or what is left). This is checked inside one `UpdateAsync` on the garden's inbox, so two servers cannot both slip under the cap.
4. The same raider can raid the same garden once per UTC day (also checked in that `UpdateAsync`). Being caught by a trap uses up that visit.
5. Traps: each placed trap rolls its own catch chance in order. `passChance` in the preview is the product of the misses, and the raid uses the exact trap list the preview showed.
6. Revenge skips rule 4 once per raid received, but not rule 3.
7. A garden with raids switched off cannot be raided, and its owner cannot raid.
8. When the owner's server merges the raid, each coin plot's `stolen` share goes up in proportion; no plot ever pays out less than 80%. The owner's coin balance is never touched.

## (c) Decisions on the open questions

Each one is a **decision, owner may change**.

- **Where is the garden?** A menu/screen in the same server for now (no teleport, no separate place). The data model does not care; a walk-in garden can be added in the art phase. *Decision, owner may change.*
- **Who can raid?** Players in your current server and your online friends (whoever is on your visit list), plus revenge targets. No raiding of arbitrary strangers by user id. *Decision, owner may change.*
- **Switching raids off:** any player can, with `garden.setRaids`. With raids off you cannot raid either, and after switching back on you wait 24 hours before raiding (so nobody hops the sign up and down). A pending revenge is kept, not lost, while the target's sign is up. *Decision, owner may change.*
- **Blocked players:** the server cannot read the Roblox block list, so the raids on/off sign and friends-only visits stand in for it. *Decision, owner may change.*
- **Missed login day:** one missed day pauses the streak (it continues the next day); two or more reset it to day 1. *Decision, owner may change.*
- **Reward ladder:** 7 growing days, then day 7 repeats every day. An unclaimed day's reward is simply not collected; the streak still counts the login. *Decision, owner may change.*
- **What tickets and coin-bought spins spin:** the daily spin. 1 ticket or 200 coins per extra spin, at most 10 extra spins per day. *Decision, owner may change.*
- **Shards:** granted as generic shards (`profile.shards.any`); what they unlock is still the Phase 8 question. *Decision, owner may change.*
- **Coin shop contents:** seeds (some discounted, two shop-only), garden traps, spin tickets and shards, coins only, 6 offers per 4-hour block, per-player limits. No cosmetics pair in this phase. *Decision, owner may change.*
- **Gifts:** fixed list of four, free for the sender, friends only, one per friend per day, a garden receives at most 10 per day. *Decision, owner may change.*
- **Watering:** friends only, 5 per visitor per day (over all gardens), 10 minutes each, a garden receives at most 30 per day, and the visitor gets 5 coins per water as a thank-you (this is a new small coin source). *Decision, owner may change.*
- **Garden traps:** four garden-only stand-ins, 3 slots, each trap at most once, never used up. Best defence lets about 27% of raids through. *Decision, owner may change.*
- **Raid format:** an instant server roll with a result line, not a playable obstacle run yet. *Decision, owner may change.*
- **Raids per raider:** 10 per day in total, to keep things calm and inside DataStore budgets. Not purchasable. *Decision, owner may change.*
- **Revenge only for raids that took coins:** a raider who was caught took nothing, so there is nothing to avenge. *Decision, owner may change.*
- **Seeds can be bought while planting:** basic seeds are bought at catalogue price in the planting menu; the shop sells bundles cheaper and the two shop-only seeds. *Decision, owner may change.*
- **"Too pushy?"** Kept mild on purpose: a missed day is forgiven, shop limits are small, nothing here can be bought with Robux, and raids can be switched off. The owner should still judge this. *Decision, owner may change.*

All numbers (prices, grow times, yields, odds, limits) are in `GardenDefs.luau` and are proposals. They are not yet mirrored into `docs/CORE_NUMBERS.md` or `Config.luau`.

## (d) Known limits

- **Untested.** Nothing has run in Studio. Outside Studio only the pure parts of `GardenDefs` were run: every odds table sums to 100, and 200,000 simulated daily spins matched the listed percentages to within 0.15 points. Seed yields and trap rolls use the same `GardenDefs.pick` and per-trap chances but were not simulated separately.
- **`Garden.luau` is about 1000 lines**, twice the 500-line guideline. It should be split (for example `Garden` + `GardenVisits`) once adding a file is allowed.
- **DataStore budgets.** Per online player: one inbox read per minute, one write only when the inbox has events, and a snapshot write at most every 20 s after a change. `garden.visitList` reads up to 20 friend snapshots (cached 30 s); `garden.raidPreview` does one read; water, gift and raid do one `UpdateAsync`. A full 25-player server that plays with the garden menu a lot could hit the read budget; requests then queue and feel slow rather than fail.
- **Raid loot can be minted.** The raider is paid when the raid is recorded. If the owner harvests before their server merges the inbox, or has switched raids off in the meantime, or the plot is already at its 20% limit, the owner loses less than the raider gained. This always favours the owner.
- **The day's base is fixed at the first raid of the UTC day.** Crops planted later that day do not raise the cap. A long plant that spans several days can be raided on each of them in the inbox count, but its payout still never drops below 80%.
- **Inbox merge is not transactional with the profile save.** If a server crashes after clearing an inbox and before the profile autosave (up to 90 s), those waters, gifts or raid marks are lost. If the owner leaves in the middle of a merge the events are put back.
- **Inbox size.** At most 40 waiting events per garden; visitors are told the garden is busy until the owner's server merges (every 60 s online, or on next join).
- **Snapshots can be up to about 20 s old** (older if a write failed), so a visitor may see a plant as growing just after it was harvested. On server shutdown the last snapshot write may not finish.
- **Memory-only profiles** (DataStores down, or Studio without API access): planting, harvesting, the shop, spin, streak and bounties work in memory; visits, gifts and raids answer with "The garden gate is stuck right now".
- **Friends.** `IsFriendsWith` and `GetFriendsOnline` are web calls in `pcall`; when they fail the player is treated as not a friend and the friend part of the visit list is empty.
- **Day rollover while online** is handled by the actions (they refresh the day first), but `dailyView` is only re-sent on the next profile change; the client should call `daily.get` when `resetAt` passes.
- **Bounty events** come from `Progress.listen`, so they do not count in private servers or chaos rounds (except `coins`), as the architecture says.
- **Cosmetic ids** used as rewards (`trail_melon_sparkle`, `skin_cactus_tophat`, `hat_wobbly_crown`) are only marked as owned; the cosmetics themselves arrive in Phase 8.
- **The economy numbers are first guesses.** A garden full of 10-minute beans tended constantly pays roughly what playing rounds pays; the owner should tune yields after a playtest.
