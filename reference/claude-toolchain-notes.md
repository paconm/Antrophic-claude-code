# Claude toolchain notes

Working notes on the external tools used for this project. Read before using
Blender, ForgeGUI, Claude Design or the Roblox Studio animation tools, and add
to it whenever something new is learned. Record only what was actually
observed, with the date.

## Roblox Studio animation tools
- 2026-12-06: A Claude cloud session has no connection to Roblox Studio. It
  cannot read or edit a place (`ServerStorage`, `Workspace`), so animation
  retiming and rig review must run in a session on the PC where Studio is
  open, with Studio's MCP server enabled.
- 2026-12-06: The skill `seven-crowns-combat-animation` is not in this repo
  and was not visible to a cloud session. It has to be installed where the
  session runs, or committed here (for example under `.claude/skills/`).
- 2026-12-06: The Remote Control folder "Seven Crowns" on the PC "Paco" was
  listed but not offered to cloud sessions (cause not confirmed). Even when a
  folder attaches, that gives file and command access only, not Studio access.

## ForgeGUI
- 2026-12-06: ForgeGUI generates, prepares and publishes assets (GUI images,
  3D models, rigs, animations, audio). It does not insert anything into a
  Studio place and cannot read a place's contents.
- 2026-12-06: Its generated animations target the provider rig, not a Roblox
  character rig; an R15 version needs a separate prepare step.
- 2026-12-06: An `insufficient_credits` refusal means the account balance ran
  out. Stop paid calls; after topping up, request again with a new request id.

## Blender
- No notes yet. Not used so far; not installed in the cloud container as far
  as has been checked.

## Claude Design
- 2026-12-06: Standalone Claude Design (claude.ai/design) closes by
  2026-12-14; it now lives inside Claude. Not used for this project yet.
