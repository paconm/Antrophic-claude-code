# UI, HUD and menu notes

First UI references arrived in batch 2. Techniques only: never copy the art, wording or layout
one to one.

## Clip 8: fast-travel map overlay

Layout, top to bottom:
- **Header band**: title in widely spaced serif capitals, gold. Under it a thin gold rule with a
  small diamond in the middle, then a one-line flavour subtitle in muted green
  ("Choose where space will fold" in the reference; write our own).
- **Map panel**: dark green field with a fine grid in lighter green, faint large rune circles
  behind the grid as a watermark, thin gold border with small arrow ornaments at the corners.
- **Compass**: a single "N" at the top centre. Nothing else.
- **Player marker**: gold four-point star inside two thin rings with tick marks, soft glow.
- **Target marker**: follows the pointer. Smaller white-green star in a double ring.
- **Link line**: a thin line from player to target.
- **Readout under the target**: "X 8   Z 746  ·  653 studs". Coordinates plus distance, updating live.
- **Footer band**: instructions in the same serif, "Click a place on the map to travel there  ·
  M to close".

Behaviour:
- Hover moves the target marker and updates the readout.
- Click: the target flares white-green, the map closes, the teleport effect plays (see `vfx.md`).
- Soft green motes drift across the panel so it never looks static.

Why it works:
- **Two colours with fixed jobs**: gold means "you" and frame, green means world and target.
- **Diegetic wording.** The subtitle speaks in the world's voice; the footer speaks plainly.
- **The control hints are always visible**, in one line, at the bottom.
- **Live numbers** (distance) make the choice feel concrete.

## Clip 12: game-over screen with objects as buttons

Sequence: the character is launched (ring shockwave), falls, a dark translucent square covers the
view, the body breaks apart, white flash, then the screen.

The screen:
- Flat cream background. No panel, no text heading.
- A **top-down scatter of sticker-style objects**: thick dark outlines, flat colours, purple drop
  shadows offset down-right. Skull, bones, ribcage, backpack: the remains of the character.
- **The retry button is an object in the scene**: a delivery box with "RETRY" hand-lettered on the
  lid. It belongs to the game's theme.
- Everything wobbles gently on idle.
- **Hover or press**: the lid flips open and shows what is inside. It closes when the pointer leaves.
- **Confirm**: the content zooms toward the camera until it fills the screen, then cuts to the
  respawned character in the world.

Why it works:
- The screen tells what happened (you fell apart) without a single line of text.
- One obvious action. The only word on screen is the action.
- The button reacts in three stages: idle wobble, hover open, confirm zoom.
- The transition out is made from the button itself.

## Clip 17: state test viewer (developer UI)

A row of pill buttons with thin magenta outlines on black; the active one is filled magenta. One
button per state: Taunt, Dash, Block, Dodge, Stagger, Stun, Knock-up, Caught in ult, Death, plus an
export button. Pressing one plays that animation and effect on the character above.

## Clip 16: showcase viewer chrome

Rarity line in small spaced monospace capitals, name in large serif small caps, both top left;
controls hint bottom left; one action button ("Awaken") that also maps to Space.

## Applying this to The Seven Crowns

- **Travel map of Aethra**: same structure (header, map, footer hints), our own palette per nation
  and the seven nations plus Arcanum as fixed markers. Show distance or travel cost live. On phones
  the target follows the finger and a "Travel" button confirms, since there is no hover.
- **Defeat screen**: build it from the hero's own gear in `shared/gear.js` (weapon, cloak, orb)
  lying where they fell, with the retry action as one of those objects. No gore, and never for
  Mira or Nico.
- **Every button gets three states**: idle motion, hover or touch-down, confirm animation.
- **Minimum touch target 44 px**, tested at 390 px wide.
- **HUD and menus are DOM over the canvas** (as in `i_main.js` today); keep that in the three.js version.
- **Debug viewer** with one button per character state (idle, dash, block, dodge, stagger, stun,
  knock-up, caught in ultimate, death, spawn) for every hero and enemy.
- No reference so far shows an in-combat HUD (health, skills, cooldowns). That part is still open.
