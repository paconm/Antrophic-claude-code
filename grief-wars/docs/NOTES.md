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
