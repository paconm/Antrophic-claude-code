# GRIEF WARS: UI style ("Sticker Bomb")

This is the direction being built. Two alternatives are shown next to it in the mockup page so the owner can still switch; switching means changing `src/client/Ui.luau` (colours, fonts, panel builder), not every screen.

## Theme
A kid's sticker collection slapped on a school desk: chunky stickers with thick outlines, slightly crooked, loud and cheerful. Never dark, never scary.

## Tones and accent
| Role | Hex | Use |
| --- | --- | --- |
| Ink | `#1B1B2F` | outlines, text on light, hard shadows |
| Paper | `#FFF8E7` | panel fill, text on dark |
| Desk | `#2B2D52` | screen dimmer behind menus (70% opacity) |
| Slime (accent) | `#7CE04A` | the one action on a screen, progress fill, "ready" |
| Alert | `#FF5A1F` | only for: you were hit, last life, timer ending |

Rarity colours come from `Config.RarityColors` and are never used for anything else. Each rarity always shows its shape from `Config.RarityShapes` next to the colour.

## Shapes
- Panels are stickers: paper fill, 4 px ink outline, a hard ink shadow offset 5 px down-right (no blur), corners cut at about 14 px (not round), tilted 1 to 3 degrees. Neighbouring panels tilt in opposite directions.
- Buttons are fat pills with the same outline and shadow; pressed = moves onto its shadow.
- No gradients, no glass, no default grey Roblox frames, no emoji as icons.

## Type
- Display: `Enum.Font.FredokaOne` (titles, numbers, buttons), ink or paper, with a 3 px ink stroke on anything over the game world.
- Body: `Enum.Font.GothamMedium`, never below 14 px on a phone.
- Hierarchy on every screen: one title, one quiet subtitle, then rows in aligned columns.

## Signature mark
A cracked hex tile: a hexagon with one corner broken off. It sits in the corner of every menu panel and is the shape of the item button.

## Motion
- Screens arrive with a pop: scale 0.8 to 1.05 to 1 in 0.25 s, rows staggered 0.03 s apart.
- Idle: the signature mark and the main button wobble a few degrees, slowly.
- With "reduced effects" on: no wobble, no shake, pops become quick fades.

## Phone layout rules (667 × 375 landscape is the test size)
- Keep clear: the bottom-left quarter (thumbstick), the jump button, the screen centre.
- HUD: lives and players left top-left; grief count next to them; round timer top-centre, small; kill feed top-right, 3 lines at most; item button (cracked hex, 88 px) up-left of the jump button with a radial cooldown; pickup slot (60 px) above jump.
- Every touch target is at least 48 px.

## Layout rules as built (UI polish pass)
All numbers are design pixels. Code: `src/client/UiTheme.luau` (tokens), `UiScreen.luau` (scale, insets), `UiInput.luau` (prompts). Audit script: `scratchpad/ui/audit.py` (rectangles at 667×375, 568×320, 1024×768, 1280×720).

**Scale and safe areas**
- One scale for every screen: `min(safeW / 667, safeH / 375)` of the notch-safe area, clamped 0.85 to 2.2 (1.6 without touch). On the test phone 1 design px = 1 real px.
- HUD, lobby buttons, feed, toasts, round-end card: `ScreenInsets = CoreUISafeInsets` (clear of the Roblox top bar and notches). Everything is anchored to its own corner or edge, so the shorter HUD area needs no fixed height.
- Spin and menu panel: `DeviceSafeInsets` (notch-safe, full height) with `ClipToDeviceSafeArea = false`, so the dimmer bleeds to the screen edges. Their content stays out of the top-left corner. Blind wall and flash use the same mode.
- Every ScreenGui: `ResetOnSpawn = false`, named `GW_*`.

**DisplayOrder (`Ui.Layers`, the only place)**

| Layer | Order | ScreenGui |
| --- | --- | --- |
| FxFlash | 4 | `GW_FxFlash` |
| Blind | 5 | `GW_Blind` |
| Hud | 10 | `GW_Hud` |
| Feed | 11 | `GW_Feed` |
| DebuffTags | 12 | `GW_DebuffTags` |
| Lobby | 20 | `GW_Menu` |
| Moments | 30 | `GW_Moments` |
| RoundEnd | 35 | `GW_RoundEnd` |
| Spin | 40 | `GW_Spin` |
| MenuScreen | 45 | `GW_MenuScreen` |
| Toasts | 80 | `GW_Toasts` |

**Zones**

| Zone | In a round | In the lobby |
| --- | --- | --- |
| Top-left (8, 8) | lives, LEFT, GRIEFS (36 high); team tag one row lower; chaos tag only in the countdown and the first 8 s | 8 menu buttons, grid 4 × 2, 86 × 48, y 44 to 144 |
| Top-centre | timer 160 × 32; row 2 (y 48): debuff tags or winner banner (248 wide); row 3 (y 84): toasts and grief moments | timer (says SITTING OUT when sitting out) |
| Top-right | kill feed, 200 wide, 3 lines | kill feed |
| Bottom-right | item button 88 (pip ring = sweep, number counts down) up-left of the real jump button; pickup slot 60 above jump; item name over the button. Ghost: same two buttons are PUSH and SHAKE. No touch: cluster sits in the corner | empty |
| Bottom-centre | empty | SIT OUT / JOIN NEXT ROUND (quiet, 176 × 48) |
| Bottom-left, centre | always empty | always empty |

The cluster is placed from the real jump button (`HudKit.jumpBox` reads Roblox's `TouchGui`), so it is right on phones and tablets; a phone default is used until that gui exists.

**Sizes (`Ui.Theme`)**
- Text: Small 14 (floor, body and labels), Button 16, Head 18, Title 22, Hero 28, Shout 38. Nothing shrinks below 14 except one-line table cells (`Kit.fit`, floor 12).
- Tap 48 (60 for the round pickup slot). Gap 8, half gap 4, edge 8. Outline 2 / 3 / 4, hard shadow 3 / 4 / 5, corner 4, pill for buttons.
- Buttons: primary (Slime, one per screen), secondary (Paper), quiet (Paper, thin outline, no shadow). Disabled: faded face and text, no shadow, deny sound. Close X: always the panel's top-right, 48 × 48.
- Spin cards: 200 × 176 (148 wide when the kept item makes four). A card shows name, rarity, type, level and the description at 14; the "?" corner opens the detail sticker with the full "how to beat it" text at 16.
- Menu panel: at most 584 × 352, centred, scaled down (never below 0.7) on a smaller safe area.

**Input prompts** (from the last input used, `UserInputService.LastInputTypeChanged`; never from screen size)

| Action | Touch | Keyboard | Gamepad |
| --- | --- | --- | --- |
| Use item / ghost push | item button | Q (aims at the mouse) | X |
| Use pickup / ghost shake | pickup slot | E | Y |
| Reach lobby buttons | tap | M, then arrows + Enter | D-pad up, then A |
| Close screen or pop-up | X | Esc or Backspace | B (pop-up first, then the screen) |
| Pick a spin card | tap the card | 1 2 3 (4 = kept), R = new cards | middle card selected, A |
| Card details | "?" on the card | click "?" | select "?", A; B goes back |
| Confirm / cancel | buttons | click, or Esc = cancel | lands on the safe button (CANCEL); B = cancel |
| Round-end card | OK | Enter | A or B |

Key hints (Q, E, X, Y, the card numbers, BKSP / B on the close button) only show for the input in use.

**Motion**: screens pop in (0.25 s) and shrink out (0.15 s); buttons drop onto their shadow in the press frame; numbers count (0.4 s); cooldown = pip sweep + number. With reduced effects: no wobble, no shake, pops are quick settles, closes and counts are instant.
