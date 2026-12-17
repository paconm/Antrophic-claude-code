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
| Round awards: Most Griefs, So Close (last one out before the winner), Biggest Oops (first out with no griefs) | `Match.run` |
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


## Client review fixes and known limits

A separate reviewer checked the whole client against the server. All action names, arguments, replies, remotes and attributes matched except three points (friends list, rank points, cosmetics). Fixed:

| What was wrong | Now |
| --- | --- |
| Friends tab only listed players in the same server | The phone sends its online friends; the server checks each one |
| Round-end card showed no rank points | Subtitle says "Rank +n" or "No rank points this round" |
| Equipped cosmetics and VIP changed nothing on screen | Trails and the VIP tag are visible; other categories are marked "coming soon" (see below) |
| Menus were only usable a few seconds per round, and a spin closed them | New SIT OUT button; a spin no longer closes a screen; a screen closes 1 s before the player is placed, with a "Round starting!" toast |
| Tapping a card right after REROLL could pick a different item | Card taps wait for the new cards |
| Toasts covered the spin cards and the BOUNTIES button | Toasts wait while the spin is up; the daily greeting is not shown to brand-new players |
| Card texts were cut off, 5 s to pick in the starter round | 9 s; three cards use the full row; long texts shrink (to 11 at the smallest) |
| Music toggle did nothing | Hidden until the game has music |
| Kill feed could overlap the item names; touched the timer | One line per entry, narrower; layout scale now allows for the Roblox top bar |
| Two scale objects on one spin card | One is reused |
| "Unclaimed rewards are gone" (false, and pressure wording) | "Unclaimed rewards are added for you when the season ends." |
| Ticket spin shown to restricted players and to players who cannot pay | Hidden for restricted players; buttons only show when affordable |
| OPEN 10 spent coins without asking | Asks first |
| Paid capsule button lost its amount | "10 for R$ n" |
| Odds explanation and long prize names could be cut | They shrink to fit |
| No first-run help | Three one-line hints in the first round |
| Round-end card vanished at once after the starter round | Shown at least 3 s; "Joining the round in progress!" toast |
| Chaos tag hidden behind the lobby buttons | Only shown in a round |
| Smallest text about 12 px on small phones | Scale never below 0.8 |
| "MOST GRIEFS" tab too wide; "Biggest Fail"; "SIGN UP" | "GRIEFS"; "Biggest Oops"; "PUT SIGN UP" / "TAKE SIGN DOWN" |
| Effects: per-frame work with reduced effects on, far coins spinning, pool running out | Wobble stops when reduced; coins beyond 120 studs are not updated; coin burst skipped when reduced; extra layers are thinned when the pool is over half used |

Decisions taken here (change if wanted):

- **Cosmetics**: only trails and the VIP tag are built. Other categories cannot be bought directly; random prizes of those kinds are still given and kept for later ("Wear it in a later update"). The capsule screen says so before opening.
- **SIT OUT** is a free toggle, not saved. Sitting out during an intermission drops that round's spin (no free reroll).
- **Long card texts shrink to 11** instead of being rewritten. Shorter "Beat it" lines (about 45 characters) for all 65 items would be the cleaner fix.

Left open:

| What | Why |
| --- | --- |
| Outline thickness may be doubled on large screens | Depends on how Roblox scales outlines; one flag in `Ui.luau` (`STROKE_FOLLOWS_UISCALE`), check once in Studio |
| One colour watcher per tile (about 1,300) | Works; replace by one message per batch if a phone struggles |
| Scrolling lists use CanvasGroups | May blur on weak phones; flag `CLIP_WITH_CANVASGROUP` in `MenuKit.luau` |
| Several attribute reads per frame in HUD and debuffs | Low cost; change if frame time is tight |
| All sound ids and all product and pass ids are 0 | The game is silent and nothing can be bought until they are filled |
| Chaos is no longer announced in the lobby | The tag only shows in the round; add a lobby line if wanted |

## Sound pass

- All sound ids stay 0: audio can only get an id when the owner uploads it. Nothing was downloaded, generated, uploaded or bought.
- One table at the top of `src/client/Sfx.luau` holds every id; a cue with several variations plays whichever of them have an id, so one upload per cue is enough to start.
- No existing cue was renamed or removed; `Sfx.play`, `Sfx.vary` and `Sfx.setEnabled` keep their old meaning. Both now take an optional fourth argument, a pitch multiplier.
- Four buses: UI 0.70, Game 1.00, Items 0.85, Music 0.40. The SOUND EFFECTS switch mutes the first three; MUSIC has its own switch.
- 12 voices at once (was 10), to match the budget in `EFFECTS_AND_SOUND.md`. Each cue also has its own limit.
- Priority 5 to 1: done to you and telegraphs, what you did, UI and stings, other players' hits, tiles. A full mix gives up its lowest, oldest voice.
- World sounds beyond 40 studs lose one priority step; beyond their far distance (tiles 80, items 120, telegraphs 140 to 160) they are not started.
- A repeat of the same cue within 0.03 s is dropped (0.04 s for tiles), so big tile breaks ripple instead of stacking.
- Each cue is one pre-mixed file. Only three tails are separate cues fired by their parent: `boom_tail` (140 ms after `warn_boom`), `trap_slide` (60 ms after `trap_snap`), and the existing `grief_voice` and `grief_tail`.
- No sub-bass layer anywhere: phone speakers drop it. The knock around 250 Hz carries big hits.
- Hit-stop ducking is done by the personal stings: `you_griefed`, `multi` and `you_fell` dip the Items and Music buses. Griefs between other players duck nothing.
- The spin slam dips Music to 25% and the Legendary and Mythic stingers dip it further and longer. UI taps duck nothing.
- Coins climb one semitone per coin within 1.5 s (up to 7), the spin wobble one semitone per shake, multi-griefs two semitones per step.
- Rarity tier on an item use is a sweetener on top (`Sfx.tier`, Epic and up), not separate files per item and rarity.
- `windup` is one 1.0 s riser; the caller should pass pitch `1 / delay` so it tops out on the landing. Not wired yet, so it is 0.2 s off on 0.8 s and 1.2 s items.
- Falling is a slide whistle and a puff. No scream, no thud, no sad trombone on a lost round.
- Garden and capsule sounds ride the UI bus because they are menu screens.
- Music is optional and has no cues wired; three loop slots exist (`music_lobby`, `music_round`, `music_goo`).
- Sounds are preloaded in the background, most important first, six at a time. With no ids it does nothing.
- 59 new cue names (104 new id slots, 239 in all) were added with id 0. Most are not called by any client script yet; the list is in `docs/SOUNDS.md`, part 5.
- The MUSIC setting is not passed to the sound module yet: `UiData.luau` needs `Sfx.applySettings(settings)` in place of its `Sfx.setEnabled` line.
- Candidate sounds come from 15 free keyless searches in SFXMint (CC0, AI-generated). They were picked from descriptions only and have not been listened to. Any that ship must be logged in `docs/SOUNDS.md` and disclosed as AI-generated where a store asks.
- Realistic slaps, bomb whistles and horror-tagged whooshes from the library were rejected by name as wrong for the tone.
- `docs/SOUNDS.md` is the sound record (source, licence, AI or not, asset id) in place of an `ASSETS.md` entry per file.

## Map pass
| Decision | Where |
| --- | --- |
| Arena 1 is built as "Snack Stack" without waiting for the owner's confirmation of the theme | `Config.Theme`, `ArenaTheme.luau` |
| Layer colours top to bottom: cream, mint, blueberry, strawberry (pale and cool, so warnings and goo stand out) | `Config.Theme.LayerColors` |
| Permanent tiles: dark chocolate, twice as thick, raised cream ring | `ArenaTheme.tile` |
| Coin tiles get a gold plate under the coin; it disappears with the coin | `ArenaTheme.coin` |
| The goo stays green ("lime jelly"), not cheese orange: orange clashes with the wobble warning and the Alert colour | `Config.Colors.Hazard` |
| The goo is a solid round block with a bright lip, no longer see-through | `ArenaTheme.goo` |
| A tile is one collidable disc plus two visual slabs (was three collidable slabs); collision is up to 0.6 studs short at the corners | `ArenaTheme.tile` |
| Round one-part tiles exist as a switch for weak phones, off by default | `Config.Theme.VisualSlabs` |
| Landmarks: pancake tower west, milk glass north, cheese wedge south, lobby board east; all 150 studs past the largest rim | `ArenaTheme.backdrop` |
| The backdrop is built once per server, not per round; starter arenas share the counter but get no landmarks of their own | `Lobby.world` |
| Lobby keeps its place and size; it is dressed in the UI palette (paper, ink, slime) with invisible 16-stud walls | `Lobby.luau` |
| Players spawn facing the arena; the gate text is "NEXT ROUND THIS WAY" | `Lobby.build` |
| Midday light, light haze, small colour grade; no bloom, sun rays or depth of field; no Sky object | `ArenaTheme.lighting` |
| The arena is still built in one frame at round start | `Arena.new` |

## UI polish pass (HUD and menus)
| Decision | Where |
| --- | --- |
| One UI scale from the notch-safe size (667 × 375 always fits; floor 0.85); HUD in the top-bar-safe area, spin and menus notch-safe and full height | `client/UiScreen.luau` |
| All colours, fonts, text sizes, outline weights and the DisplayOrder table live in one module | `client/UiTheme.luau` (`Ui.Theme`, `Ui.Layers`) |
| Prompts follow the last input used, never the screen size | `client/UiInput.luau` |
| The item and pickup buttons are placed from Roblox's real jump button (phone default until it exists); pickup slot grew from 56 to 60 px | `client/HudKit.luau`, `Hud.client.luau` |
| The chaos tag hides 8 s into a round; the winner banner is 248 wide and the kill feed 200 wide so they never overlap | `Hud.client.luau`, `Feed.client.luau` |
| Spin cards never shrink text: wider cards (200 px), the "how to beat it" line moved to a "?" detail sticker; one tap still picks | `client/SpinCards.luau`, `SpinScreen.client.luau` |
| Spin keys: 1 2 3 (4 = kept) pick, R rerolls; a gamepad starts on the middle card | `SpinScreen.client.luau` |
| Lobby: 8 buttons in a grid; BOUNTIES is labelled DAILY; the Slime (primary) button is the one with something ready, else ITEMS; SIT OUT moved to the bottom-centre as a quiet button | `Menu.client.luau` |
| Esc / B close the top pop-up first, then the screen; a gamepad lands on CANCEL in every confirm, never on BUY | `client/MenuConfirm.luau` |
| The menu panel scales down (to 0.7 at most) instead of leaving a small screen | `Menu.client.luau` |
| Text sizes reduced to six steps (14, 16, 18, 22, 28, 38); table cells may shrink to 12, not 11 | `UiTheme.luau`, `MenuKit.fit` |
| Files split for size: `UiScreen`, `UiToast`, `UiInput`, `UiTheme`, `HudKit`, `HudCore.client` (Knock / Settle / core-gui switches), `SpinCards`, `MenuConfirm` | `src/client` |
| Still open: at 568 × 320 a 48 px target is 41 real px and 14 px text is 12; fixing it needs a separate small-phone layout | `scratchpad/ui/audit.py` |

## Effects pass

- No Fx payload kind lacked a handler (`use`, `projectile`, `warn`, `trap`, `swap`, `coin`, `grief`). What was missing was per item kind: cone, global, buff, trap arming and roamers had no telegraph or landing of their own. They are now drawn on the client from the `use` event plus `ItemDefs`, so the remote contract is unchanged.
- Every item's effect is data: effect kind + rarity + one row in `FxStyle.ITEMS` (own colour, prop, verb) + the hints in `ItemDefs` (delay, radius, range, angle, pattern, debuff). An item without a row still gets its kind's default and one warning.
- Telegraphs are drawn with plain parts and are never thinned by quality, distance to the user or reduced effects. Decoration stops 30 parts before the pool cap so a telegraph always finds a part.
- A telegraph fills from the centre to the rim (a cylinder cannot be hollow without a mesh); the spec says edge to centre. The beat is the same: full means it lands.
- A `warn` without a delay used to "land" after 0.6 s. Now a breaker lands after the 0.25 s item break time and a blast lands at once.
- Line breakers are drawn as a strip over the exact tiles. The server's `warn` radius for a line is a circle up to 68 studs wide, which would have told players to run from safe tiles. The aim comes from the `use` event just before it.
- Ring breakers show a paper-coloured safe middle. Breaks through several layers show the outline on each lower layer.
- Cone and global items have no `warn` event, so the client telegraphs them: a fan on the floor, and for global items a countdown on the head and feet of everyone who will be hit.
- Telegraph ranges use the user's `GW_ItemLevel` when it is readable, so a levelled item is never drawn too small. A pickup used by a levelled player is then drawn slightly too large, which is the safe side.
- Debuff marks, ghost pushes, ghost tile shakes, life lost and respawn protection are read from replicated player attributes and the `ForceField`; the server sends nothing new. Bots have no attributes, so their debuff mark only pops at the hit.
- Tile drops use `Arena.ChildRemoved` and a pooled stand-in that falls and fades in 0.3 s, so a hole is never hidden longer than that. A stand-in is a round slab, not a hex, until the hex mesh exists.
- "Whose break is this tile" is answered on the client: landings register a zone for 1.2 s and tiles removed inside it wear that item's rarity colour.
- Long-lived zones (traps, roamers, the giant's aura) are flat, see-through discs with a dark rim, 0.1 studs thick, so feet and holes stay visible. Puddle items hide the server's ball and are the floor zone itself.
- Divine keeps its colour from `Config.RarityColors` (teal) for rings, emblem and telegraph. Black and gold is added on top as a dark heart, gold column, gold rays and dark shards. Open for the owner: if Divine should be black and gold everywhere, change `Config.RarityColors.Divine` and the UI follows.
- The rarity shape appears twice in an effect: exactly, as an ink-outlined sticker emblem (the UI's own shapes on a billboard), and roughly, as the debris part shape.
- Screen shake uses the spec's three sizes (0.05, 0.12, 0.25 studs). Only players involved or within 40 studs feel it; the strength falls with distance.
- At most one screen tint a second, 25% at most, 0.1 s; only Mythic and Divine landings and the camera-flash items use it.
- Quality has three steps: reduced (the setting), low (Roblox graphics level 1 to 3 or under 40 fps for 3 s) and normal.
- The win moment and multi-griefs are built as a vertical stack on the player (column, climbing rings, card above the head, confetti in one column) so a 9:16 crop keeps all of it.
- On a win every camera follows the winner for 2.9 s by switching the camera subject, then returns. Skipped with reduced effects and for the winner.
- The goo is drawn solid on the client with a bright top line and a dark band; the server part stays as it is.
- The client tilts and sinks breaking tiles locally (4 degrees, 0.2 studs) until the server removes them; with reduced effects it does not.
- Files: `Fx.client` (events), `FxStyle` (items), `FxWarn` (telegraphs, landings), `FxMarks` (emblems, marks, cards), `FxWorld` (pickups, traps, roamers), `FxArena` (tiles, goo), `FxPlayers` (debuffs, ghosts, respawn, win), `FxKit`, `FxBudget`, `FxScreen`. All under 450 lines.

## Integration pass

- Checked with a script, not by eye: 64 files, requires, cycles, module members, theme tokens, sound cue names, remotes, actions, attributes, workspace names, call arity (1,530 calls). Name-level mismatches found: 0. The four passes had kept to the contract file.
- The real mismatches were in meaning, six of them, all fixed: (1) the effects read the goo as a box, but the map builds an upright cylinder, so the goo top was wrong by hundreds of studs and the border pulsed all round; (2) effects assumed one arena, but starter rounds run beside the main round, so a finished starter arena switched off pickup and trap effects in the main one; (3) bot lookup used the first Arena folder only; (4) losers heard the win sound and the round-end sound together; (5) only the SOUND EFFECTS switch reached the sound module; (6) the opening animation ate up to 3 s of the pick time.
- No two scripts own the same thing: ScreenGui names, bound action names and camera properties are each written by one script. `Hud.client` and `HudCore.client` do not overlap.
- Goo effects now follow the arena the local player is standing over; other arenas' goo is still drawn, without border or sound.
- Sound: 99 of 103 cue families now have a call site (59 before). Menu action sounds are one table in `MenuKit.luau`, so a new action gets its sound by adding a row.
- `Feed.client` owns the round-end sounds; `FxPlayers` owns the win picture only.
- Countdown: a tick and a timer pop on 3, 2, 1; "go" and the round-start sound when play begins. Music slot follows state: lobby, round, goo rising.
- Spin opening: the wobble is longer for higher rarities (3 swings plus 2 per tier), speeds up, and the capsule climbs through the rarity colours up to the real result, never past it. Cards land 0.08 s apart (was 0.03).
- The pick timer starts when the cards have landed. The starter round's server deadline gets `Config.Spin.RevealGrace` (3 s) on top. Main rounds are unchanged (they resolve at intermission end).
- A rank-up or pass level-up now gives a toast and a sound (not on the first profile after joining).
- The close key shown for keyboards is Backspace: Roblox keeps Esc for its own menu.
- Left as is, for the owner: no MUSIC row in settings until music exists; UI ink / paper / slime next to the pastel arena; three texts for one fall (world card, feed line, moment); eight lobby buttons with nothing to play while waiting up to 15 s.
