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
