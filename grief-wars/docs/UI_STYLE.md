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
- Keep clear: the bottom-left quarter (thumbstick), the bottom-right corner 110 × 110 px (jump), the screen centre.
- HUD: lives and players left top-left; grief count next to them; round timer top-centre, small; kill feed top-right, 3 lines at most; item button (cracked hex, 84 px) bottom-right above and left of the jump button with a radial cooldown; pickup slot (56 px) beside it.
- Every touch target is at least 48 px.
