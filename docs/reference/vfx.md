# VFX technique notes

Times are seconds from the start of the clip. "Frame" means 1/30 s.

## Building blocks

These parts recur in every clip. Build each once as a reusable emitter or mesh, then combine.

| Block | Looks like | How to build it |
| --- | --- | --- |
| **Slash arc** | Crescent that sweeps 120 to 200 degrees | Curved strip mesh (quarter torus or lathe section). Scroll a streaky noise texture along U. Alpha erodes from tail to tip over 0.15 to 0.3 s. Additive blend, hue at the edge, white at the leading edge. |
| **Blade trail** | Ribbon following the weapon | Store the last 8 to 12 blade base and tip positions, build a strip between them. Fade alpha along its length. |
| **Impact star** | Spiky 6 to 12 point burst | 2 or 3 crossed quads with a stretched-spike texture, random rotation, scale 0 to full in 1 frame then shrink over 3 to 5 frames. White to yellow to orange. |
| **Spark streaks** | Short bright lines flying outward | Velocity-stretched particles (length follows speed), 15 to 40 per hit, gravity, 0.3 to 0.6 s life, orange-white. |
| **Smoke puffs** | Soft grey billows on the ground | 6 to 12 soft sprites, expand 2 to 3 times, fade over 0.8 to 1.5 s, slight upward drift. Alpha blend, not additive. |
| **Shock ring** | Thin ring expanding on the ground | Flat ring mesh or quad with ring texture, scale 0.5 to 4 m in 0.25 s, fade as it grows. |
| **Wind dome** | Faint white streaks curving around the hit | Half-sphere mesh with scrolling streak texture, 0.2 s, low alpha. |
| **Ground scar** | Glowing line or crack left on the floor | Decal quad, bright core, fades over 1 to 2 s. |
| **Dark droplets** | Small dark specks flung upward | 20 to 40 tiny dark-red particles, strong upward burst, gravity, 0.5 to 0.8 s. See content note below. |
| **Debris shards** | Angular chunks of floor | 10 to 30 low-poly wedges, thrown outward, tumble, settle and stay for seconds. |
| **Embers** | Slow glowing dots rising | 30 to 100 tiny additive points, upward drift with noise, 1 to 3 s life. |
| **Energy pillar** | Vertical beam | Cylinder with vertically scrolling streak texture, plus a spiral ribbon wrapped around it, plus a bright base disc. |
| **Rune circle** | Glowing sigil on the ground | Flat quad with a concentric ring and glyph texture, rotating slowly, drawn in from centre outward. |
| **Light streak rain** | Thin vertical lines falling | Long thin additive quads, mixed widths, slight slant, parallax by depth. |

Content note: the dark droplets in clip 1 read as blood. For The Seven Crowns use element-coloured
motes (embers, water beads, void flecks) to keep the age rating low, and never on child characters.

## Clip 1: red katana combo (effect only)

Grey test arena, dark attacker, white dummy. Sequence runs 0 to 4.5 s and repeats at 5 s.

| Time | What happens | Layers on screen |
| --- | --- | --- |
| 0.00 | Idle. Thin red line on the floor marks the blade direction. | Ground line decal |
| 0.33 | Dash start. White wind crescents wrap the attacker for 2 frames. | Wind dome |
| 0.5 to 0.8 | Travel. Nothing but a faint red blade line. Quiet beat. | Blade trail |
| 1.00 | **First hit.** Large red crescent, about three character heights, with a darker inner band. White core at the target. Orange dashes fly outward. Black and red scar streak on the floor. | Slash arc, impact star, spark streaks, ground scar |
| 1.17 | Arc is gone. Grey smoke fills its place, four-point white sparkles twinkle. | Smoke puffs, sparkle sprites |
| 1.50 | Second slash: pale pink-white fan of thin streaks, like feathers. Red glow blobs off to the side. | Streak fan (many thin arcs), glow sprites |
| 1.67 | Smaller dark-red arc ring with a yellow impact star. | Slash arc, impact star |
| 1.8 to 3.0 | Rapid punches: an orange-white impact star every 5 frames or so, each with a few sparks and dark specks. | Impact star, sparks, droplets |
| 3.33 | **Finisher.** Soft red sphere glow on the target, a white ground ring expands, small white flash on the attacker. | Glow sphere, shock ring, flash |
| 3.50 | Red arcs criss-cross, then fade. | Slash arcs |
| 3.67 on | A thin white vertical arc rises like a fountain and lingers. Target lies down. Smoke hugs the floor for 1.5 s. | Vertical trail, smoke |

The repeat at 5.67 and 6.17 shows the peak frames more clearly: the impact star reaches corner to
corner of the frame for one frame, with a red-black crescent behind it.

Lessons:
- Arc size is exaggerated: three times the character, not sword length.
- Each arc has three bands: dark outer edge, saturated middle, white inner edge.
- The first hit is the biggest by far. Follow-ups are small and fast. The finisher is medium but
  uses a new shape (sphere and ring), so it still reads as the end.
- Smoke is the glue. It appears one frame after every arc and hides the arc's disappearance.

## Clip 2: sword draw (effect only)

Blocky grey mannequin, black katana, fully grey world, cinematic camera. One 6 s move.

| Time | What happens |
| --- | --- |
| 0.0 to 0.4 | Back view, hand on sheath. Still. |
| 0.5 | Crouch and turn. Black blade enters the frame. |
| 0.63 | **Draw.** Camera is right behind the blade. A grey spiral shock ring (concentric circles with radial ticks) blooms at the hand. |
| 0.75 to 1.1 | Fast orbit. Ring fades to faint circles. The blade edge picks up a thin cyan highlight, the first colour in the clip. |
| 1.1 to 3.6 | Flurry. Camera cuts every 3 to 6 frames between low angles and close-ups. The air fills with two kinds of flying bits: **white lens-shaped glints** and **black lens-shaped shards**, all streaking sideways. |
| 3.75 to 4.0 | Jump, sword raised. A giant grey symbol stands in the background like a monument. |
| 4.13 | **Peak.** The world goes nearly black, floor grid turns dark. White horizontal light band at the horizon. Bright cyan-white glow at the sword tip with a long thin line. |
| 4.25 | Huge cyan crescent crosses the frame. Twenty or so soft blue bokeh dots scatter. A wide white ribbon swirls with it. |
| 4.38 to 4.6 | World returns to grey. Blade keeps a cyan glow. Bokeh dots drift and fade. |
| 4.6 to 5.1 | Crouched landing pose held. Blade glow fades cyan to white to off. |
| 5.25 on | Camera pulls far back. Character tiny in a wide grey space. Hold 1.3 s. |

Lessons:
- **Colour is rationed.** 4 seconds of pure grey, then cyan only at the payoff. The payoff feels
  twice as strong.
- **World dimming at the peak.** Scene exposure drops to about 15 % for 3 or 4 frames while the
  effect stays at full brightness.
- **Black shards and white glints together** give contrast against a mid-grey background. Use both.
- Lens-shaped particles (pointed at both ends), stretched along their motion, look like speed.
- The background monument symbol gives scale and a sense of place for free.

## Clip 3: fire angel ultimate (the visual side)

A 9 s boss ultimate in a high-end engine. Dark blue-grey checker arena, so orange dominates.

| Time in clip | Phase | What is on screen |
| --- | --- | --- |
| 20.4 | Idle | Winged armoured figure, sun-disc halo behind the head. |
| 20.6 | **Wings ignite** | Wings swap to a glowing orange material for 3 frames. |
| 20.8 to 21.6 | **Flaming sword drawn** | Sword streaks orange with a curved flame trail and a thin circular ribbon around the body. |
| 22.0 | **Sigil slam** | Flat disc of fire spreads on the ground, about 6 m wide. Small flame sprites sit at its rim. |
| 22.2 to 23.2 | Sigil grows | Disc becomes a rune circle 20 m wide: several concentric rings, small circles with glyphs inside, bright white-yellow rim that flickers like fire. The whole floor inside tints pink-red. |
| 23.4 | **Ring of swords rises** | 40 or so thin vertical flame blades pop up along the rim. Each has a small star flare at its base. |
| 23.8 to 24.2 | Swords launch | Blades stretch into long orange lines and shoot skyward, fanned outward. |
| 24.6 to 24.8 | **Fire pillar** | Figure wrapped in flame. A wide soft orange column fills the centre of the frame. |
| 25.0 | **Cut to sky** | Black sky. Radial orange burst at the top of frame. A thin trail of embers hangs below. |
| 25.2 to 25.4 | Star | Small sun with a four-point white lens cross. |
| 25.6 | Sky ignites | A band of fire and cloud sweeps across the upper frame. |
| 25.8 to 26.0 | Winged silhouette | Tiny figure with fire wings high up. Dark storm clouds roll below, lit orange from underneath. |
| 26.2 to 26.6 | **Sword rain** | Camera looks up from the ground. Fire-rimmed portal overhead. Long orange lances fall. Where they land: sparks, dirt and stuck blades. |
| 26.8 to 27.0 | Portal | Swirling fire ring with a white rune ring inside, figure at the centre. |
| 27.2 | **Flash** | Full-screen white-orange burst with horizontal streak and radial rays. |
| 27.4 | Sun collapses | Small fireball with long downward streaks, like a waterfall of light. |
| 27.6 | **Giant sword lands** | S-curved fire trail from the sky, screen-wide explosion at the ground. |
| 27.8 to 28.4 | Aftermath | Giant glowing sword stuck in the floor, spiky crown of light at its guard. Floor shattered into slabs with lava-orange cracks between. Hundreds of sparks. A vertical orange light seam runs along the floor toward camera. |
| 28.6 on | Settle | Sword fades to a dark silhouette, then gone. Figure stands among the slabs. Embers drift. |

Lessons:
- **A long ultimate is a chain of 5 to 7 beats**, each one a different shape: disc, ring, vertical
  lines, column, sky, rain, single giant object. No shape repeats.
- **Scale escalates**: body, 6 m, 20 m, sky, whole screen.
- **Cut away from the character** to the sky and back. The cut resets the eye before the finale.
- The rune circle is the anchor. It stays through four beats and tells the player the danger area.
- Aftermath lasts as long as the final hit: broken floor, glowing cracks, embers.

## Clip 5: dual-blade animation set (effect only)

White mannequin, two curved blades, blue-grey checker floor. No particles at all. The only effect
is a dark **smear trail** behind each blade.

- Each attack is 0.4 to 0.6 s: 2 to 3 frames of wind-up, 2 to 3 frames of swing, then a held pose.
- Smear trails are dark blue-black, semi-transparent, and last 3 to 4 frames. On a spin (7.6 s) they
  turn purple and form a full ring around the body.
- Attack variety seen: forward lunge, cross slash, reverse-grip stab, spin, leap with both blades
  overhead (2.8 and 8.4 s), low sweep, back-flip.
- At 2.4 and 8.0 s a faint dark **after-image** of the body trails behind a dash.
- The last 2 s switch to a side camera at character height under a clear blue sky, showing the same
  moves in profile. Poses are wide and low: knees bent, feet far apart.

Lessons:
- Good combat reads from **silhouette and pose** before any particle is added.
- Smear trails on a neutral scene should be **dark**, not bright.
- After-images sell a dash cheaply: draw the character once more, one or two poses behind, at 30 % alpha.
- Show an animation set from two cameras: above-behind for gameplay feel, side-on for pose quality.

## Building these in The Seven Crowns

Current build (`games/awakening`, WebGL2): use the existing sprite and beam shaders in
`c_shaders.js` and the per-frame effect drawing in `h_ui.js`. Bloom and HDR already exist in
`e_render.js`, so any colour above 1.0 will glow.

- Slash arc: new strip mesh generator in `b_mesh.js`, drawn with the beam shader plus a UV scroll
  and an erosion threshold uniform.
- Impact star, sparks, embers, smoke: instanced quads through the existing 24-float instance format.
- World dimming: one `uExposureMul` uniform on the scene pass, not applied to the effect pass.
- Colour rationing: a `uSaturation` uniform in the post chain, driven per ability.

Target build (three.js): instanced meshes for particles, `MeshBasicMaterial` with additive blending
or a small custom shader for erosion, bloom through the post-processing chain.

Budget for phones (Balanced mode): at most 300 live particles and 6 additive full-screen-size layers
per ability, and skip debris shards and bokeh dots in Performance mode.
