# Phase 0: foundation

## Goal
The whole game exists on paper before anything is built: the brief, one file per phase, and the core numbers.

## Important limit
This build session runs in the cloud and has no Roblox Studio. I can write and review all Luau code and design files here, but every play test, phone-emulator check, frame-rate check and screenshot in the later phases needs a computer with Roblox Studio connected to the session. Until that exists, no phase after this one can pass its done-check.

## In scope
- `docs/SPEC.md`, `docs/CORE_NUMBERS.md`, these eleven phase files, `docs/NOTES.md`.
- Movement numbers fixed first; tile and arena sizes worked out from them.
- A proposal for file sync (below). Nothing is installed.

## Out of scope
- Any game code, any Studio work, any art, any UI.

## File sync proposal (not installed)
Code is kept as Luau files in this folder and synced into Roblox Studio with **Rojo**, so every change can be read, compared and rolled back. Proposed layout:

```
grief-wars/
  default.project.json     Rojo project file
  src/server/              ServerScriptService: round loop, tiles, credit, items, data
  src/shared/              ReplicatedStorage: Config (mirror of CORE_NUMBERS), item definitions, types
  src/client/              StarterPlayerScripts: input, camera, HUD, effects
  docs/
```

What it needs from the owner: Rojo and its Studio plugin installed on the computer that runs Studio. Studio itself is still used for play tests, screenshots, assets and animations.

## Done-check
- [ ] Every phase in the brief's build order has a file with goal, in scope, out of scope, done-check and open questions.
- [ ] Every number in the brief appears in `CORE_NUMBERS.md` marked "spec" with the same value.
- [ ] Nothing the brief leaves open has been decided silently: it is marked "proposed" or listed as a question.
- [ ] A separate reviewer has checked all files against `SPEC.md`.
- [ ] The owner has answered questions 1 to 6 in `CORE_NUMBERS.md`.

## Open questions
- The ten questions at the bottom of `CORE_NUMBERS.md`.
- May I set up Rojo as proposed? And how will Studio be reached for play tests (see "Important limit" above)?
