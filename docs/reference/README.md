# Reference library: VFX, cinematics, SFX, UI

Notes taken from reference videos the owner sends. Read these before building or changing any
combat effect, cinematic, sound or HUD element.

| File | What it covers |
| --- | --- |
| `vfx.md` | How each observed effect is built, layer by layer, with timings |
| `cinematics.md` | Camera, staging, colour, title cards, screen flashes |
| `sfx.md` | Sound design workflow, layer recipes, measured hit timings |

## Rules for using this library

- These are technique notes. Never copy a character, logo, name, title word, sound file or UI art
  from a reference. Several clips show other people's characters and one quotes a known anime line;
  only the method carries over.
- Every reference clip was studied as still frames (2 to 8 per second) plus audio measurements.
  Fast details between frames and the actual sound of the audio are not captured. Entries marked
  *(inferred)* are my reading of how it was made, not something the video states.
- No HUD or menu UI appeared in batch 1. `ui` notes will be added when a clip shows one.

## Batch 1 (2026-12-06), six clips

| # | Length | Content | Type |
| --- | --- | --- | --- |
| 1 | 13 s | Red katana combo on a training dummy, played twice | Effect only |
| 2 | 24 s | Sword draw cinematic, grey scene with one blue accent, played three times | Effect only |
| 3 | 33 s | Fire angel boss ultimate, plus a 4-step sound design workflow | Tutorial (on-screen text) |
| 4 | 19 s | Character reveal cinematic: glowing figure, water floor, wall of fire | Effect only |
| 5 | 18 s | Dual-blade combat animation set on a blank mannequin | Effect only |
| 6 | 21 s | Purple ultimate cinematic: rain of streaks, title card, energy pillar | Effect only |

Speech-to-text could not run (the model download host is blocked in this environment), so any
spoken narration is not captured. Clip 3 teaches through on-screen text, which is captured in full.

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
