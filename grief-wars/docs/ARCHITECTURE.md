# GRIEF WARS: how the code fits together

Read this before changing or adding code. It is the contract between the modules.

## Layout (Rojo)

| Folder | Lands in Studio | What lives there |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.Shared` | Config, Hex, Items, ItemDefs, Odds, Lines, Remotes, catalogues both sides need |
| `src/server` | `ServerScriptService.Server` | all game logic |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | input, HUD, screens, effects |

Requires: server code uses `require(script.Parent.X)` and `require(ReplicatedStorage.Shared.X)`. Client code uses `require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("X"))`.

Rules that hold everywhere:
- The server decides everything. A client sends a wish ("use my item, aiming there", "buy this"); the server checks it.
- Every tuning number is in `shared/Config.luau`, mirrored from `docs/CORE_NUMBERS.md`.
- Every file starts with `--!strict` and must pass `luau-compile`.
- Nothing harsh or scary; original jokes only; no other games' or brands' names.

## Server modules

| Module | Job |
| --- | --- |
| `Main.server` | builds the lobby, starts services, runs the round loop, starter rounds, chaos and modes |
| `Arena` | hex tiles, permanent islands, coin tiles, goo, break patterns |
| `Match` | one round: lives, ghosts, bots, grief credit, scoring, items, traps, pickups, teams |
| `ItemEffects` | turns an item's `effect` data into what happens |
| `Spin` | round-start spin, pity, pick 1 of 3 |
| `Data` | saved profile per player (DataStore, session lock) |
| `Progress` | applies a round result: coins, pity, unlocks, levels, rank, pass, leaderboards |
| `Actions` | the one doorway for menu requests |
| `Store` (optional) | passes, Robux products, capsules, cosmetics, policy checks |
| `Daily` (optional) | login streak, daily spin, bounties, restocking coin shop |
| `Garden` (optional) | Grief Garden: seeds, offline growth, visits, gifts, raids |

`Main` starts `Store`, `Daily` and `Garden` if the module exists and has a `start()` function. Each returns a table with `start()`.

### Data API (`require(script.Parent.Data)`)
- `Data.get(player) -> profile?`: the live profile table. Change it directly, then call `Data.changed(player)`.
- `Data.changed(player)`: marks it for saving and sends the new view to the client.
- `Data.addCoins(player, amount, reason) -> boolean`: negative amounts fail if the player cannot pay.
- `Data.addShards(player, id, amount)`.
- `Data.onLoaded(function(player, profile))`: runs once per join, after loading.
- `Data.addView(function(player, profile, view))`: add fields to what the client receives.
- `Data.isSaved(player)`: false when DataStores are down and the profile is memory-only.
- The full list of profile fields is the `template()` function in `Data.luau`. Add new fields there.

### Actions API (`require(script.Parent.Actions)`)
```lua
Actions.register("garden.plant", function(player, args)
	-- check everything; args is always a table
	return true, { anything = "the client needs" }   -- or: return false, "Short reason shown to the player"
end)
```
Client side: `local ok, data = Remotes.request():InvokeServer("garden.plant", { plot = 1 })`.
All registered actions (exact arguments and replies for garden, daily and shop are in `GARDEN.md`, for the store in `STORE.md`):

| Group | Actions | Module |
| --- | --- | --- |
| Lobby and server | `lobby.sitOut`, `mode.set`, `server.info` | `Main.server.luau` |
| Progress | `board.get`, `pass.info`, `pass.claim`, `settings.set` | `Progress.luau` |
| Daily | `daily.get`, `daily.claimLogin`, `daily.spin`, `daily.claimBounty` | `Daily.luau` |
| Coin shop | `shop.get`, `shop.buy` | `Daily.luau` |
| Garden | `garden.get`, `garden.plant`, `garden.harvest`, `garden.harvestAll`, `garden.buyPlot`, `garden.placeTrap`, `garden.removeTrap`, `garden.visitList`, `garden.water`, `garden.gift`, `garden.raidPreview`, `garden.raid`, `garden.revenge`, `garden.setRaids` | `Garden.luau` |
| Store | `store.get`, `store.intent`, `store.redeem`, `capsule.open`, `cosmetic.equip`, `cosmetic.buy`, `shards.exchange` | `Store.luau` |

- `lobby.sitOut { on = boolean }` sets the player attribute `GW_SitOut`. A sitting-out player is skipped when a round is filled, gets no spin, and keeps `GW_State = "lobby"`, so the menus stay usable. Refused during the starter round and while in a round. Not saved: off again on rejoin. Switching it on drops the spin already offered for the coming round, and no new spin is offered in that intermission.
- `board.get` answers `{ server, griefs, streak }`. `server` rows are `{ name, griefs, streak }` (players in this server, most griefs first). `griefs` and `streak` are the global boards, rows `{ rank, name, value }`.
- The Profile view also carries `tutorialDone` (false until the starter round is finished).

### Progress API
- `Progress.listen(function(player, event, amount))`: events are `"round"`, `"grief"`, `"ghostGrief"`, `"win"`, `"coins"`. Not fired in private servers or chaos rounds (except `"coins"`).
- `Progress.seasonNow()`, `Progress.seasonEnds()`, `Progress.rankOf(points)`.

### Spin hooks (set by Store)
`Spin.hooks.luck(player) -> number`, `Spin.hooks.ownsRarity(player, rarity) -> boolean`, `Spin.hooks.canReroll(player) -> boolean`.

## Remotes (`shared/Remotes.luau`)

Client to server:
- `GhostAction(action)`: `"Push"` or `"Shake"`.
- `UseItem(slot, aim)`: slot is `"main"` or `"pickup"`, aim is a Vector3 (the server flattens and checks it).
- `PickItem(choice)`: `{ kind = "card", index }`, `{ kind = "kept" }`, `{ kind = "owned", id }` or `{ kind = "reroll" }`.
- `Request` (RemoteFunction): `InvokeServer(action, args) -> ok, data`.

Server to client:
- `Knock(velocity)`: add this velocity to your own character (after switching it to Freefall).
- `Settle()`: you were just moved; zero your velocity.
- `Feed(entry)`: `{ line, killer, victim, cause, multi, youGriefed, youFell }`. `cause` is `knockback`, `tiles`, `trap`, `debuff`, `ghost` or `self`. `multi` is nil or a banner text like `"DOUBLE GRIEF"`.
- `Fx(name, data)`: an effect to draw. Names: `use` `{ item, from, aim, user, delay }`, `projectile` `{ item, from, to, speed }`, `warn` `{ item, at, radius, delay }`, `trap` `{ item, at }`, `swap` `{ a, b }`, `coin` `{ at, who }`, `grief` `{ at, victim }`.
- `Spin(offer)`: `{ rarity, odds = { Common = %, ... }, cards = { card, card, card }, kept = card?, owned = { card, ... }, pickTime, canReroll, pity, cardChance }`. A card is `{ id, name, rarity, type, desc, counter, level }`.
- `RoundEnd(summary)`: `{ winner, you = { won, points, griefs, griefsOnHumans, ghostGriefs, coins, awards, itemId, itemLevel, placement, humans, participants, rankPoints }, board = { { name, isBot, griefs, points, won } }, chaos }`. `points` is the round score (bot griefs and the win always count); `rankPoints` is what the round added to the seasonal rank (0 when the round did not count). Show them as two numbers.
- No `Spin` payload is sent before an "EveryoneMythic" chaos round (`GW_Chaos` says so): the item is handed out, not picked.
- `Data.onLeaving(callback)` runs before a leaving player's last save; `Progress.forfeit` uses it so that leaving a running round counts as a loss.
- `Profile(view)`: the saved data the screen needs; see `Data.view` plus fields added with `Data.addView` (`rank`, `season`, `passLevel`, and whatever Store, Daily and Garden add).
- `Toast(text)`: a short message.

## Player attributes (read by the client HUD)

Set on the Player object by the server:

| Attribute | Meaning |
| --- | --- |
| `GW_Phase` | `waiting`, `intermission`, `countdown`, `play`, `ended` |
| `GW_PhaseEnds` | server time (`workspace:GetServerTimeNow()`) the phase ends; in `play` it is when the goo starts to rise |
| `GW_State` | `lobby`, `alive`, `ghost` |
| `GW_Lives`, `GW_Alive`, `GW_Griefs` | lives left, participants still alive, your griefs this round |
| `GW_Banner` | winner text while the round-end banner shows |
| `GW_Item`, `GW_ItemLevel`, `GW_ItemReady` | your start item id, its level, server time it is ready again |
| `GW_Pickup` | id of the pickup you hold, or `""` |
| `GW_PushReady`, `GW_ShakeReady` | ghost cooldowns (server time) |
| `GW_D_stun`, `GW_D_slow`, `GW_D_blind`, `GW_D_invert`, `GW_D_freeze`, `GW_D_walk` | server time each debuff ends (0 = none) |
| `GW_WalkDir` | Vector3: direction a mind-controlled player must walk while `GW_D_walk` is active |
| `GW_Team` | team number in team modes, 0 in solo |
| `GW_SitOut` | true while the player sits out rounds (set by `lobby.sitOut`) |
| `GW_Chaos`, `GW_Mode` | this round's chaos modifier (`""` if none) and the server's mode |

The server already enforces stun, slow and freeze. The client must apply `invert` (flip the move direction), `walk` (move along `GW_WalkDir`) and `blind` (a silly overlay that still shows the player's own feet; never a black screen).

Workspace objects the client may dress up: `workspace.Arena` holds parts named `Tile`, `PermanentTile`, `Coin`, `Goo`, `Trap`, `Roamer` and `Pickup`. `Trap`, `Roamer` and `Pickup` carry an `Item` attribute (item id); `Pickup` also has `Rarity`.

## Items

Format and effect kinds: see the comment at the top of `shared/Items.luau`. The list is `shared/ItemDefs.luau` (data only). Rarity colours and shapes: `Config.RarityColors`, `Config.RarityShapes`.

## Checking code without Studio

```
/tmp/claude-0/s/875111388865/scratchpad/luau/luau-compile --null path/to/file.luau
```
This only checks syntax. Nothing here has run in Roblox Studio yet; write defensively and say so where behaviour is a guess.
