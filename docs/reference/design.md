# Character, boss and asset design notes

Sources: five boss concept sheets (images) and clips 15 and 17 of batch 2.

## The boss concept sheet format

All five sheets follow one layout. Use it for every boss and hero before modelling.

| Part | Purpose |
| --- | --- |
| Large 3/4 view | The hero image; shows silhouette and attitude |
| Front, side, back views | What a modeller needs |
| Head or helmet close-up | The most looked-at part |
| Palette strip, 6 or 7 swatches, each labelled with its job | "primary", "plates", "highlight", "wings", "glow", "core" |
| Detail callouts | Scale or armour pattern, wing membrane, tail tip, weapon head |
| Trait checklist | 4 to 6 short lines of what defines the creature |
| Size silhouette next to a human | Scale at a glance |
| Build-style close-up | How surfaces are made (here: stud and brick detail) |

## What the five designs have in common

| Sheet | Body colours | One glow accent | Signature shapes |
| --- | --- | --- | --- |
| Dark knight | Grey stone armour, gold trim | Purple flame at the joints, purple crack in the sword | Horned helm, tattered cape, jagged greatsword |
| Ember dragon | Charcoal, dark grey plates, stone-grey highlights, deep red wings | Ember orange cracks, molten yellow belly | Swept horns, arrow tail, wing spikes |
| Spectral lich | Navy robe in three tones, silver trim, bone, iron | Cyan soul light: eyes, gem, staff, hem | Spiked crown, skull staff, robe dissolving into flame |
| Volcano tortoise | Olive body, dark shell plates | Lava seams, smoking crater | Crater shell, beak, spiked tail |
| Bone hydra | Bone white, grey, beige, dark purple hide | Toxic green ribcage core and cracks | Three skull heads, spine ridge |

Rules to take from them:
1. **Three or four dull body colours and exactly one glowing colour.** The glow marks the element
   and usually the weak point.
2. **The glow comes from inside**: cracks, seams, joints, eyes, core. It is never painted on top.
3. **One signature silhouette feature** readable as a black shape: horns, crater, three heads, crown.
4. **Part of the body dissolves into the element** (cape to flame, robe hem to soul fire).
5. **The weapon repeats the body's accent** (sword crack, staff gem).
6. **Blocky or voxel style hides low polygon counts** and runs well on phones.

## Clip 15: generated low-poly creatures (13 s)

Rune-covered creatures in a web viewer: a tree guardian, a bear on a stone base, a blocky golem
with arrow runes, an armoured guardian with a stump prop, a voxel bear with gold runes, and a night
forest scene with light shafts, voxel trees and grass. The caption says the AI "isn't good at
making 3D models", meant ironically.

Takeaways:
- Simple box and wedge shapes plus **emissive rune lines** read as a finished fantasy creature.
- A **small stone base** under a model makes it look like a collectible and helps judge scale.
- A side panel with sliders (settings) next to the model speeds up iteration.
- Light shafts and a dark background sell a low-poly scene.

## Clip 17: narrated tutorial on generating game models with an AI design tool (3.5 min)

Full narration was transcribed. Summary of what the creator says:

- They prefer generating models directly in an AI design tool over driving Blender through an AI,
  because the workflow is simpler and, by their own test, uses fewer tokens, with little visible
  difference in the result.
- **Their starting prompt**, shown on screen and read aloud: "generate me a roblox ready sword with
  vfx, 4 attack animations, 1 basic slash, 2 advanced attacks, 1 super (ultimate move) attack, use
  heavy vfx, very flashy, vibrant and animated movements. make player animations fluid and agile,
  quick with the same color lightning movement as the weapon. Make the weapon insanely cool, a
  blade with animation people have not seen before, ensure all VFX settings are good to go through
  roblox, I want this to import 1:1. Go! 10000x cooler!"
- They later told it to **remove the attack animations and do those separately**: weapon first,
  animations as their own step.
- **Enemies**: ask for a game-ready enemy and describe the game, the setting, the map and the
  enemy's theme. Ask for a full animation set: attacks, block, dodge from any side, hits from
  different angles, stagger, stun, knock-up, death, spawn.
- **Tell the AI to ask you as many questions as it can** (about ten) before it generates.
- Ten enemies cost them about 30 % of their usage allowance.
- **Getting it into the engine**: ask for an installer script; paste it into the engine's command
  bar; it rigs the model and imports the animations. Then have an AI wire it into the game.

Structure of that prompt, reusable for our own briefs:
1. Target platform and "ready to import" requirement.
2. The object.
3. An explicit list of animations with counts (1 basic, 2 advanced, 1 ultimate).
4. Style words for effects (heavy, flashy, vibrant).
5. Style words for motion (fluid, agile, quick).
6. A link between character and weapon (same colour, same energy type).
7. A novelty demand ("not seen before").
8. A technical constraint (must import one to one).

## Clip 16: "make it much cooler" iteration

The clip shows a relic after the creator asked for it to be made far more impressive. The result
description shows what "cooler" turned into: more layers (wings, halo, altar, rings), glow on
everything, three kinds of ambient particles, an interaction (Awaken), and export buttons.
"Cooler" in practice means **more layers, more idle motion, one interaction**.

## Applying this to The Seven Crowns

- Write a **concept sheet for each nation's boss** in the format above before any modelling.
  Take the element and body colours from `docs/LORE.md`; one glow colour per boss, matching its element.
- Enemy state list to implement and test: spawn, idle, attack set, block, dodge, hit reactions by
  direction, stagger, stun, knock-up, caught in ultimate, death.
- **Order of work per asset**: model, then rig, then animations, then effects, then wiring.
- Generated or bought models must come with a licence that allows commercial game use, and each
  goes into `ASSETS.md`. The procedural SDF characters in `f_body.js` stay as the fallback.
- Export target is **GLB** (glTF binary) for three.js; effects are rebuilt in-engine, as in clip 16.
- Our platform differs from the references: they target another engine's importer and scripting
  language. Only the workflow carries over; the installer-script step becomes a glTF loader plus a
  JSON animation and effect manifest.
