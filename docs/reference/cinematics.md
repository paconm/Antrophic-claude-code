# Cinematic, camera and title-card notes

## Clip 4: character reveal (effect only, 16 s)

Dark navy hall, mirror-like water floor, a figure whose skin glows pale gold, flame for hair.

| Time | Shot | Notes |
| --- | --- | --- |
| 0.0 to 2.3 | **Feet walking away**, camera at ankle height | Legs glow gold and overexpose slightly. Small flames lick up from each footstep on the water. Thin dark rings orbit the ankles. Background is soft, blurred shafts of light. |
| 2.5 to 4.3 | Slow tilt up and pull back | A chain with ring links swings beside the figure. A grey cloak with fine line embroidery appears. |
| 4.5 to 7.3 | **Wide reveal** | The small figure faces a colossal reclining figure draped in sheer ribbons of cloth with fine contour-line patterns, flame hair, one glowing arm hanging down. Bright white rim along the horizon. Held nearly 3 s. |
| 7.5 to 10.3 | **Extreme close-up**, slow upward drift | High dark collar made of slabs, chains, then amber eyes with detailed irises. Flame hair flickers at the frame edges. |
| 10.5 to 13.0 | Face, then a hand reaches toward the lens | The hand glows gold with visible inner lines, like light through skin. It covers the face. Embers drift. |
| 13.25 | **Hard cut on the hand gesture** | Background is now a wall of fire. Arm sweeps outward. |
| 13.5 to 16.0 | Pull back to a wide shot | Figure small on the water, fire wall behind fills two thirds of the frame, concentric glowing ripples spread from the feet. Fire reflects in the water. |

How it works:
- **Start small, withhold the face.** Feet, then back, then scale, then eyes. The face arrives at
  second 8 of 16.
- **Scale contrast.** A tiny figure in front of a giant one in a single held wide shot.
- **Two-colour palette.** Cold navy for everything, warm gold for the subject and fire only.
- **Glowing skin**: emissive material with a subsurface look and a thin flame outline, pushed above
  bloom threshold so the edges soften.
- **Reflective floor** doubles every light source and makes fire feel twice as large.
- **Shallow depth of field** in close-ups, deep focus in wides.
- **The hand toward camera is the trigger**: the gesture hides the cut and the world changes behind it.
- The grade is slightly lifted and soft, with a gentle vignette.

## Clip 6: purple ultimate with title card (effect only, 16 s)

| Time | Shot | Notes |
| --- | --- | --- |
| 0.0 to 0.4 | **White frame**, then a black hooded silhouette on white | Starts on a flash. Letterbox bars already on. |
| 0.6 | Cut to black background | Hooded figure in purple and violet, cel-shaded, centred low in frame. |
| 0.8 to 3.4 | **Streak rain builds** | Thin blue-violet vertical lines fall, few at first, then dozens. Mixed widths, slight slant, the near ones thick and bright. Figure raises a sword straight up at 2.0. |
| 3.6 to 4.6 | **Punch-in** to chest and hood | Rain stops. Still. |
| 4.8 to 5.2 | **Second punch-in** to the eyes | Red eyes glow under the hood. Two jump cuts, no camera move. |
| 5.4 | Cut to pure black, sword held up, tiny | Total quiet for 3 frames. |
| 5.6 to 7.6 | **Slash storm** | White-cored magenta crescents and petals fly in from every edge, more each frame, until the background itself is saturated purple. Big sweeping arcs cross the whole frame. |
| 7.8 | Everything off, black | Sword tip still glowing white. |
| 8.0 to 9.4 | **Title card** | One word in widely spaced thin white serif capitals above the figure. The raised sword overlaps the middle letter. Faint purple line of light on the floor. Held 1.4 s. |
| 9.4 to 9.6 | Sword swings down, title fades | A purple crescent follows the blade. |
| 9.8 to 10.2 | **Inverted flash**: white screen, black silhouette, then pure white for 3 frames | |
| 10.4 to 12.8 | **Energy pillar**, wide shot | Fades in from grey. Magenta column with vertical streaks and white-hot base, spiral ribbons winding up it, two or three expanding ground rings, low purple fog rolling outward, dark rubble silhouettes in the fog, faint city skyline behind. |
| 13.0 | White flash | |
| 13.2 to 14.8 | **Aftermath close-up** | Figure fills the frame, arms out. Background washed violet-white with thin hexagonal line patterns and falling white petals. Pink rubble blocks on the ground. Slow push-in. |
| 15.0 to 15.6 | Fade to white | Returns to the game view with HUD. |

How it works:
- **Rhythm is loud, quiet, loud.** Rain, stillness, storm, black, title, flash, pillar. Each quiet
  beat is 0.2 to 1.4 s of almost nothing.
- **Jump-cut punch-ins** on a still subject build tension without any animation.
- **Title card design**: a single word, thin serif, letter spacing about one letter wide, white on
  black, centred, in the top third. The character overlaps it so text and world feel like one image.
- **Silhouette inversion** (black figure on white) for 2 to 4 frames marks the moment of release.
- **The background becomes the effect colour** at the peak instead of adding more particles.
- **Letterbox bars** throughout mark it as a cinematic and hide the HUD.
- Cel-shaded character with hard two-tone shading stays readable against busy effects.

## Camera moves seen across clips 2, 4 and 6

| Move | Use it for |
| --- | --- |
| Low angle from behind the weapon | The draw or wind-up |
| Fast orbit with a Dutch tilt | A flurry of hits |
| Cuts every 3 to 6 frames | Speed, without animating faster |
| World dims, camera holds | The peak frame |
| Pull far back and hold | The ending, showing scale and calm |
| Ankle-height tracking shot | Introducing a character |
| Jump-cut punch-in, twice | Tension before a release |
| Cut to the sky and back | Resetting before a finale |

## Applying this to The Seven Crowns

- Transcendence sequences (`g_game.js`) should follow the clip 6 rhythm: build, silence, storm,
  title, flash, pillar, aftermath.
- Title cards for skills and Transcendence: element name or skill name in a thin serif with wide
  letter spacing, drawn in the DOM overlay above the canvas, character overlapping.
  Use our own skill names from `docs/LORE.md`.
- Letterbox bars: two DOM divs animated in over 0.2 s, HUD hidden while they are in.
- White flash and silhouette inversion: a post-process uniform, capped at 3 frames. Offer a
  "reduce flashes" accessibility option that swaps flashes for a quick fade.
- Reflective water floor for Arcanum and the Lake of Seven: planar reflection in Cinematic mode,
  a cheap mirrored-sky approximation in Balanced and Performance.
- Depth of field belongs to cinematics only, as already planned in the target architecture.

---

# Batch 2 additions

## Clip 13: game intro built from code text (18 s)

| Time | Beat |
| --- | --- |
| 0.0 | Dark blue screen, one thin curved line of tiny text. |
| 1.0 | Rows of scrolling code text fill the screen; the curve thickens. |
| 2.0 | The curve **opens into an eye**. Everything is made of text: the white of the eye is rows of text converging at both corners, the iris is concentric rings of cyan text, the pupil is empty black. |
| 3.0 to 5.0 | The eye **looks left, right, centre**. Only the iris and pupil move. |
| 6.0 to 8.0 | **Zoom in** until the iris fills the frame and the pupil is a large black disc. |
| 9.0 | The lid **closes** to a curved band. |
| 10.0 to 11.0 | The band reopens and the **game scene is behind it**. The lid is the wipe. |
| 12.0 on | Game with its editor UI (a grid of effect thumbnails). |

How it works:
- **One material for everything.** Text glyphs are the only primitive, so the image feels designed.
- **Give the logo a living gesture**: the look-around takes 2 s and makes people keep watching.
- **The blink is the transition.** Closing hides the cut, opening reveals the game.
- Two hues only: dark blue and cyan-white.
- Whole intro is about 11 s. Short enough not to need a skip button, but offer one anyway.

For The Seven Crowns: an intro where the seven element sigils or lore script lines form a crown or
an eye, look once, and open onto the title screen in `i_main.js`. Draw it with instanced glyph
quads; the same blink wipe can open Transcendence scenes.

## Clip 16: showcase staging

A single object centred over an altar, slow automatic orbit until the viewer touches it, title in
the top left ("rarity" in small spaced capitals, name in large serif small caps), hint line at the
bottom ("Drag to orbit, scroll to zoom, right-drag to pan"). Use this layout for the locker, orb
inspection and gear previews.

## More camera notes

| Move | Use it for | Seen in |
| --- | --- | --- |
| Cut close on the input, darken the world | Making a normal skill feel like a finisher | Clip 11 |
| Zoom into an object until it fills the screen, cut | Scene change without a fade | Clips 12 and 13 |
| Auto-orbit until touched | Item and character showcases | Clip 16 |
