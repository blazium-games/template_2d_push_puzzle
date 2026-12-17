# Push Puzzle review (phase 2: art, sound, flair)

## What was missing or weak

- Art: every cell, the crate, the plate, and the blockers were flat ColorRects. Blockers and the board edge looked the same as empty floor apart from colour, and the plate disappeared under the crate.
- Readability: no on-screen title, goal, or controls. A rejected shove did nothing visible, so it looked like dropped input. Undo snapped the crate back with no sign that it was an undo.
- Layout duplication: the blockers and plate were placed by hand in each .tscn and again in rules.gd, so the two could drift. Board two had no plate drawn at all, although the rules still had one.
- Feedback: no sound, no music, no tweens, no solve moment (the board just changed after 0.6 s), and Escape paused with no visible veil.
- Docs: README images used relative paths (broken in the release zip, which leaves out docs/media), no credits, no "Publish on Blazium Games" section.

## What changed

- `scripts/board_art.gd` (new) draws the floor, a brick ring, the blockers, and the plate from `rules.gd`, so the picture always matches the rules. It uses 0x72 DungeonTileset II sprites (16 px, scale 3, nearest filtering) and plays every reaction:
  - shove: crate slide with a squash, dust puff, a knight that runs into the cell the crate left, a thud;
  - reject: crate bump, red flash on the blocking cell or edge, small screen shake, error tone, and a notice that says whether a wall block or the edge stopped it;
  - undo: purple rewind tint, afterimages, back-eased slide for crate and knight, whoosh;
  - solve: pressed plate, crate pop, confetti, coins, a banner, and a jingle.
- `scripts/hud.gd` (new): m5x7 font, Hub colours (#231C37 panels with an #AD41DE accent bar), title, board name, goal, controls, a shove tally, a "last move" notice line, the solve banner, a "Paused / Esc to resume" veil with a tone, a fade between boards, a quiet music loop that carries across both boards, and a "Made with Blazium" line.
- `presenter.gd` and `follow.gd` hand each rule result to the Art node. The opener holds 1.25 s on a solve (was 0.6 s) so the celebration is seen. Board two now shows its plate and a "Board clear" banner when solved. Rules, controls, and tests are unchanged.
- Capture driver: new beat that solves board two, a pause veil that is held for a second on camera, captions in the HUD font inside the left panel, `DEMO_NO_CAPTIONS=1` for a clean run, and real mouse input dropped during recording.
- README: absolute media URLs, header image, feature list and file map updated, Publish on Blazium Games, Credits. `docs/engineer.md` file list updated. `assets/CREDITS.md` added. `docs/.gdignore` added.
- Project: nearest texture filter by default, dark clear colour.

## Still left

- The knight is decoration only. A real push puzzle would move the player and shove the crate from behind; that needs a player cell in `rules.gd` and new tests.
- The game MCP `reset_push` resets the rules but the board does not redraw until the next input (this was already true before; the Art node has no hook for outside rule changes yet).
- Only one undo level, and board two has no exit or board three (both by design of the starter; documented in the README).
- The tests runner prints `ERROR: No current camera...` from BootGuard because a script main loop has no scene; it does not fail the run (documented in docs/engineer.md).
