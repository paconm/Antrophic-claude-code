# Project notes

Three lines per task: what went wrong, what worked, the rule for next time.

## Phase 0: design files and core numbers
- Went wrong: the build session has no Roblox Studio, so movement numbers are calculated, not measured.
- Worked: fixing speed and jump first made tile size and arena size fall out of simple arithmetic.
- Rule: any number marked "calculated" in CORE_NUMBERS.md must be measured with a test rig in Studio before a layout depends on it.

## Phase 0: review round
- Went wrong: I treated a single missing hex tile as an 8-stud gap; a hole can be walked around, and only whole-row trenches block a player. Several of my own design choices were also written as facts.
- Worked: a separate reviewer reading the brief line by line found the missing requirements (joining mid-round, shards, coin spins, bots using items).
- Rule: check geometry claims by walking the shape, not by one measurement; and mark every choice the brief does not make as "proposed" or as a question.

## Phase 1: first code and review
- Went wrong: the first draft trusted server-side reads of things a phone controls (falling position right after a teleport, floor state), which would have cost two lives per fall; bots jumped from the tile centre into the hole.
- Worked: compile-checking every file with the Luau command-line tool, a small test for the hex maths, and a bug tester who had to name a concrete failure for each finding.
- Rule: after the server moves a player's character, ignore that character's position for a second; and never call a phase "done" from code review alone when it has not run in Studio.

## Phases 2 to 6: items, spin, progression, modes
- Went wrong: modules written in parallel disagreed in small ways (tile breakers gained nothing from levels, prizes that were in no catalogue, a round score and a rank score sent as one number).
- Worked: one contract file (ARCHITECTURE.md) that every module was written against, and small check scripts for odds and item counts that run without Studio.
- Rule: every number or name that two modules share lives in one shared file; a prize may only be handed out if the catalogue knows it.

## Phase 7: UI, HUD, menus
- Went wrong: the layout was calculated from positions in code and never seen; the first version cut off card texts, covered the spin with toasts and made the menus reachable for only a few seconds per round.
- Worked: one UI kit that every screen must use, so a fix (scale, text fitting, toasts) lands everywhere at once.
- Rule: a screen is not done until it has been seen on a phone-size screen; until then say "written, not seen".

## Phases 8 to 10: garden, store, launch documents
- Went wrong: cosmetics were sold and given as prizes before anything showed them on a character; a pass text threatened lost rewards although the server keeps them.
- Worked: one action table per system in the docs, and Robux flows that only exist behind our own confirm step and a server-side intent.
- Rule: nothing goes on sale before its effect is visible in the game; any text near a price is checked against what the server really does.

## The two review rounds (server, then client)
- Went wrong: about 50 server findings and about 30 client findings, among them a way to get free currency, a double life loss and progress lost on a failed save. None of it has run in Roblox Studio, so more will show up in the first real run.
- Worked: reviewers who did not write the code, had to give file, line and a concrete failure, and had to mark "unsure" where Roblox behaviour could not be confirmed.
- Rule: review finds contract and logic mistakes, not feel or layout; the first Studio run is a test phase of its own, not a formality.

## Integration pass (UI, effects, sound, map built in parallel)
- Went wrong: names matched everywhere, shapes did not: the effects expected a box-shaped goo and one arena, the map built a cylinder and several arenas; and 44 sound cues had a slot but no caller.
- Worked: a script that checks every shared name across all files (kept green at 0 mismatches), then reading each "who builds it / who reads it" pair by hand for shape and count.
- Rule: a contract line for a workspace object states its shape, its parent and how many can exist, not only its name; a new cue is not done until something calls it.
