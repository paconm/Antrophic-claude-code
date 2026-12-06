# Reference library: VFX, cinematics, SFX, UI

Notes taken from reference videos the owner sends. Read these before building or changing any
combat effect, cinematic, sound or HUD element.

| File | What it covers |
| --- | --- |
| `vfx.md` | How each observed effect is built, layer by layer, with timings |
| `cinematics.md` | Camera, staging, colour, title cards, screen flashes |
| `sfx.md` | Sound design workflow, layer recipes, measured hit timings |
| `ui.md` | Menus, map overlay, game-over screen, button behaviour, viewer chrome |
| `design.md` | Boss and character concept sheets, palettes, AI model-generation workflow and prompts |

## Rules for using this library

- These are technique notes. Never copy a character, logo, name, title word, sound file or UI art
  from a reference. Several clips show other people's characters and one quotes a known anime line;
  only the method carries over.
- Every reference clip was studied as still frames (2 to 8 per second) plus audio measurements.
  Fast details between frames and the actual sound of the audio are not captured. Entries marked
  *(inferred)* are my reading of how it was made, not something the video states.
- UI references so far cover a travel map, a game-over screen and viewer chrome. No clip yet shows
  an in-combat HUD (health, skills, cooldowns).

## Batch 1 (2026-12-06), six clips

| # | Length | Content | Type |
| --- | --- | --- | --- |
| 1 | 13 s | Red katana combo on a training dummy, played twice | Effect only |
| 2 | 24 s | Sword draw cinematic, grey scene with one blue accent, played three times | Effect only |
| 3 | 33 s | Fire angel boss ultimate, plus a 4-step sound design workflow | Tutorial (on-screen text) |
| 4 | 19 s | Character reveal cinematic: glowing figure, water floor, wall of fire | Effect only |
| 5 | 18 s | Dual-blade combat animation set on a blank mannequin | Effect only |
| 6 | 21 s | Purple ultimate cinematic: rain of streaks, title card, energy pillar | Effect only |

Speech-to-text could not run for batch 1 (the model download was blocked at the time), so spoken
narration in those six clips is not captured. Clip 3 teaches through on-screen text, which is
captured in full. Transcription works from batch 2 on.

## Batch 2 (2026-12-06), eleven clips and five concept sheets

| # | Length | Content | Type | Notes in |
| --- | --- | --- | --- | --- |
| 7 | 19 s | Effect sampler: cel flame, chain bind, crystals, comet, shields | Effect only | `vfx.md` |
| 8 | 16 s | Fast-travel map overlay and teleport effect | UI and effect | `ui.md`, `vfx.md` |
| 9 | 14 s | Anime-style fire ultimate with smear and impact frames | Effect only | `vfx.md` |
| 10 | 13 s | Three element orbs: fire, lightning, ice | Effect only | `vfx.md` |
| 11 | 16 s | Sword skill with camera cut and spiral slash ring | Effect only | `vfx.md` |
| 12 | 24 s | Game-over screen where objects are the buttons | UI | `ui.md` |
| 13 | 18 s | Game intro: an eye made of code text that blinks open onto the game | Cinematic | `cinematics.md` |
| 14 | 7 s | Fire katana: flame dome, slash ring, burning blade | Effect only | `vfx.md` |
| 15 | 13 s | Generated low-poly rune creatures in a viewer | Models | `design.md` |
| 16 | 22 s | Winged relic showcase with an "Awaken" sequence | Effect, models, UI | `vfx.md`, `design.md` |
| 17 | 3.5 min | Narrated tutorial: generating weapons and enemies with an AI design tool | Tutorial (speech) | `design.md` |
| Images | 5 | Voxel-style boss concept sheets: knight, dragon, lich, tortoise, hydra | Concept art | `design.md` |

Clip 17's narration is transcribed in full and summarised. The other ten clips have music or no
speech. Many of these clips are built for another game platform; only the methods carry over.

## The ten principles these clips share

1. **Desaturate the world, saturate the effect.** Clips 1 and 2 are fully grey with a single accent
   hue (red, blue). Clip 6 uses black plus one purple. The effect reads instantly at phone size.
2. **One hue per ability, white-hot core.** Every glow goes hue at the edge to near-white in the
   centre. This is what makes bloom look like energy and not like paint.
3. **Anticipation, hit, settle.** A quiet wind-up (0.3 to 1.0 s), a 1 to 3 frame peak, then a long
   decay (0.5 to 1.5 s) of smoke, sparks and embers.
4. **Layer five to eight simple things.** Arc mesh, flash star, sparks, smoke, ground ring, ground
   scar, debris, light. None is complex alone.
5. **The peak frame fills the screen.** At the biggest hit the flash covers 40 to 100 % of the frame
   for one or two frames.
6. **Leave something behind.** Scars, cracked ground, lingering smoke and embers outlast the hit.
7. **The camera is part of the effect.** Push-ins, whip pans, Dutch tilts and cuts land on the hit.
8. **Full-screen flash as a cut.** White frame out, new shot in. Hides the transition and adds impact.
9. **Sound hits land on the same frame as the visual peak**, with a sub-bass thump under the big ones.
10. **Hold the pose.** After a big move the character freezes for 0.5 to 1.0 s so the player can read it.

## Six more principles from batch 2

11. **Stylised means stepped.** Cel effects use 2 or 3 flat tones with hard edges and a dark outline
    colour; realistic ones use soft gradients. Pick one per game mode and stay with it.
12. **Switch hue at the impact.** Cold wind-up, warm hit (or hue to white-hot) marks the moment.
13. **Effects must light the world.** A ground tint or point light under an effect anchors it.
14. **Buttons are objects with three states**: idle motion, hover or press, confirm. The best
    transition out of a screen is made from the button itself.
15. **One glow colour per creature, coming from inside it.** Dull body, bright seams.
16. **Brief in layers and let the tool ask questions.** List animations and states by name and
    count; build model, rig, animation and effects as separate steps.
