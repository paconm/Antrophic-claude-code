# GRIEF WARS: decisions made without the owner

On 17 December 2026 the owner said: build every phase without stopping for approval, then ask questions at the end. Everything below is a choice the brief did not make. Each one is easy to change; the place to change it is named.

## Phase 1: arena and round
| Decision | Where |
| --- | --- |
| The goo starts to rise 75 s into a round at 1 stud/s; at once and 4× faster when only bots are alive | `Config.Hazard` |
| Dropping into a running round closes when the goo starts to rise; never in team rounds | `Match.canJoin` |
| Bots do not become ghosts | `Match.loseLife` |
| Bots have original joke names and a `[BOT]` tag | `Config.Bots.Names` |
| Bots roll item rarity with the base odds but never above Epic (Common only in the starter round) | `Match.addBot` |

## Phase 2: credit and scoring
| Decision | Where |
| --- | --- |
| Standing on a tile that someone else is breaking counts as being affected by them | `Match.step` |
| If everyone falls, whoever fell last wins | `Match.run` |
| No assists | not built |
| A grief on a bot pays 5 coins, a ghost grief 15, a win 50, each player outlasted 2, a round award 20, a coin tile 5 | `Config.Coins` |
| Round awards: Most Griefs, So Close (last one out before the winner), Biggest Fail (first out with no griefs) | `Match.run` |
| Griefs within 4 s of each other count as a double, triple and so on | `Config.Credit.MultiWindow` |

## Phase 3: items
| Decision | Where |
| --- | --- |
| Every start item has a 12 s cooldown; no item may be faster | `Config.Items.Cooldown` |
| Items are locked for the first 3 s of a round | `Match.run` |
| One pickup held at a time, in its own slot | `Match.stepPickups` |
| The owner's item names are kept as written; suggested renames are listed in `ITEMS.md` | `shared/ItemDefs.luau` |

## Phase 4: spin and unlocks
| Decision | Where |
| --- | --- |
| Extra pity chance is taken from Common first, then Rare | `shared/Odds.luau` |
| A win counts as a round played too (+0.4% in total) | `Progress.applyResult` |
| Pity is neither used nor built in private servers and chaos rounds | `Spin.offer`, `Progress.applyResult` |
| Item levels are permanent, +1 per win with a Common or Rare item, top level 5 | `Config.Items.MaxLevel` |
| A kept item is offered as a fourth card next to the three new ones | `Spin.offer` |
| A Mythic streak breaks only when you lose a round while holding that Mythic | `Progress.applyResult` |
| No pick in time: the middle card is chosen | `Spin.resolve` |

## Phase 5: data, rank, pass
| Decision | Where |
| --- | --- |
| Unlock progress needs at least 3 real players in the round; rank, leaderboards and win points need 6 | `Config.Counts` |
| Private servers pay no coins and no progress of any kind | `Progress.applyResult` |
| Seasons last 28 days | `Config.Season` |
| Ranks: Bronze, Silver, Gold, Platinum, Diamond, Menace, Chaos Lord, Grief God at 0 / 30 / 80 / 160 / 280 / 450 / 700 / 1000 points | `Config.Ranks` |
| Season reward: 150 coins per rank reached, plus spin tickets | `Progress.rollSeason` |
| Battle pass: 30 levels, 100 XP each, 10 XP per point plus 5 XP per round played | `Config.Pass`, `Progress.passReward` |
| Two extra coin sources: round awards and outlast pay | `Config.Coins` |
| Win streak bonus: 10 coins × streak, capped at 5 | `Config.Coins` |

## Phase 6: garden and daily systems
See `docs/GARDEN.md` for the decisions taken there.

## Phase 7: UI
| Decision | Where |
| --- | --- |
| Direction A, "Sticker Bomb", is built. The three directions are in `docs/mockups/ui-directions.html`; switching later changes one file | `docs/UI_STYLE.md`, `src/client/Ui.luau` |

## Phase 8: monetization
See `docs/STORE.md` for the decisions taken there.

## Phase 9: modes and chaos
| Decision | Where |
| --- | --- |
| Public servers play solo; duos and squads of 4 are chosen by the owner of a private server | `Main.server`, `Config.Modes` |
| Every 5th round is a chaos round with a random modifier, announced during the intermission | `Config.Chaos` |
| In team rounds items do not affect teammates; every member of the winning team gets the win | `Match.canHit`, `Match.run` |
| Low gravity is 70 (normal is 196.2); big heads are 2.5× | `Config.Chaos` |

## Phase 10: polish and launch
| Decision | Where |
| --- | --- |
| No art, sound or animation assets exist yet. Effects are built from parts, tweens and default particles; every sound slot is empty and named, ready for audio | `src/client/Fx.client.luau`, `docs/EFFECTS_AND_SOUND.md` |
| Arena themes are proposals on paper only | `docs/EFFECTS_AND_SOUND.md` |

## Review fixes and known limits

A separate reviewer read all server code (nothing has run in Studio yet). Fixed after that review:

| # | What was wrong | Fix |
| --- | --- | --- |
| 1 | One fall could cost both lives on a slow phone | The one-second grace now counts from the real move |
| 2 | Up to 20 s of waiting when DataStores fail | At most two short tries on an error, then play from memory |
| 3 | A bot rig with an anchored root could stop every round | Root is unanchored, the call is guarded |
| 4 | Cosmetics from garden, daily spin and battle pass could not be equipped | Added to the cosmetics catalogue; pass cosmetics work for every season; new "hat" category |
| 5 | The leaderboard request could hang | Global boards refresh in the background; old rows stay when a read fails |
| 6 | One error could stop all rounds on a server | The round loop and the starter round restart after an error |
| 8 | A "%" in a player name could abort a round | Names are inserted as plain text |
| 9 | Leaving during loading locked the account for 2 minutes | The lock is given back at once |
| 10 | Quitting mid-round kept the win streak and the kept item | Leaving a round in play counts as a loss |
| 11 | A chaos or private round could hand out a kept item | Kept items only change in rounds that count |
| 12 | Wins against bots fed the global streak board | The board uses a streak that only counts rounds with 6+ real players |
| 13 | A save still locked by another server looked like a wiped account | Clear message; the real save is loaded as soon as the lock frees |
| 14 | Losing the save lock was silent | The player is told that saving is paused |
| 15, 16 | One failed save on leaving lost progress; shutdown did not wait for saves | Three tries on leave; shutdown waits for saves (up to 25 s) |
| 18 | Ticket spins were open where paid random items are restricted | Refused there (coin spins stay: owner question) |
| 19 | A never-harvested garden paid raiders every day | Loot is limited to what the owner can still really lose |
| 20 | A raid could be dodged by acting right at join | Garden actions wait for the first inbox merge |
| 21 | Season started at "13"; no rollover while online; unclaimed pass rewards were wiped | Season 1 starts 1 December 2026 (`Config.Season.Epoch`, set to the launch date); rollover is checked every round; unclaimed rewards are handed out |
| 22 | Round points and rank points were sent as one number | Round end now also carries `rankPoints` |
| 23 | The starter round paid coins in private servers | It pays nothing there |
| 24 | A spin was shown before an "everyone gets a Mythic" round | No spin in that round |
| 25 | Low gravity could hit a new player's starter round | Low gravity is not picked while a starter round is running (one that starts later in the same round is still affected) |
| 26 | Late joiners skipped the 3 s item lock | They get the same lock |
| 27 | A broken number could make coins "not a number" and everything free | Bad numbers are refused; coins, tickets and shards are cleaned on every change |
| 28 | A flying cheater always won; two could keep a round open forever | Staying outside or far above the arena costs a life; when the goo is far above the top layer everyone left is out |
| 30 | Broken aim directions were accepted | Refused |
| 31 | A slow server could overwrite newer data | Only the server holding the lock may write |
| 34, 35 | Many accounts could fill a garden's inbox; previews could eat the read budget | Raids refused at 20 waiting events; previews cached 10 s |
| 38 | Freeze, stun and giant stayed through the end banner | Cleared when the round ends |
| 39 | Permanent islands could stack two layers apart | Islands avoid every layer above |
| 40 | Bots used items less often than documented | 60% per think, as documented (bots are now more active: check in the playtest) |
| 44, 45, 47, 49 | Stale kept item after a Divine round; garden events lost on a crash; cooldown floor only in data; late arrivals not counted as real players | All fixed |

Left open on purpose:

| # | What | Why |
| --- | --- | --- |
| 7 | Friends list on the server may not work | Needs Studio; the client can now send friend ids as a fallback (each is checked) |
| 17 | Under 3 real players nothing unlocks, under 6 no rank | Owner decision |
| 29 | Knockback and some debuffs can be ignored by a modified client | Needs server-side physics checks; plan after the first playtest |
| 32, 33 | Alt accounts can farm coins with gifts and watering; server hopping gives more spins | Owner decision on how strict to be |
| 36, 37 | Three parts per tile; per-step cost | Fine for the greybox; one mesh per tile in the art pass, measure on a phone first |
| 41, 42, 43, 46, 48, 50 | Small edge cases (ghost push vs shield, bots and pickups, team rounds starting short, slow visit list, reserved servers, Studio stop button) | Low impact; listed in the review |
