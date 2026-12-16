# Phase 7: UI mockups, then the final UI

## Goal
Replace every grey stand-in screen with one chosen, non-generic design that works on a phone.

## In scope
- **First:** three mockup directions for the HUD and the spin screen, each with its own theme, tones, accent, shape language and signature mark. The owner picks one. Nothing is built before that.
- HUD: lives, grief count, item button with cooldown bottom-right, pickup slot, players left. Thumbstick area and screen centre stay clear.
- Screens: spin and pick 1 of 3, collection, shop, capsules with odds, battle pass, rank, garden, bounties.
- Rarity colours and shapes from `CORE_NUMBERS.md`, identical on every screen, never colour alone.
- Motion: screens arrive with a burst or a stagger; the spin follows the opening sequence beats.
- Kill feed and round-end screen.
- A settings screen with the reduced-effects switch (the switch is wired to a simple on/off now; Phase 10 decides what each effect does when it is on).

## Out of scope
- Final effect and sound polish (Phase 10). Robux purchase flows (Phase 8; the screens leave room for them).

## Done-check
- [ ] The owner chose one of three mockup directions before any build.
- [ ] No rounded-rectangle-and-default-font look: every screen has a theme, a shape language and a signature mark.
- [ ] Every button is at least 44 points on the phone emulator, and nothing sits under the thumbstick, the jump button or the screen centre.
- [ ] Rarity is readable in greyscale (shapes work without colour).
- [ ] Checked on the 667 × 375 phone screen, a tablet and desktop.
- [ ] Reviewer pass, then the roast test (picky artist, bug tester, animator, bored ten-year-old).
- [ ] Stopped here and shown to the owner as a playtest. The next phase does not start before the owner says so.

## Open questions
- The choice between the three directions.
- Language: English only at launch, or more?
