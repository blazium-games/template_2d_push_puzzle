# Push Puzzle

![Push Puzzle](https://raw.githubusercontent.com/blazium-games/template_2d_push_puzzle/master/docs/media/header.png)

![Push Puzzle screenshot](https://raw.githubusercontent.com/blazium-games/template_2d_push_puzzle/master/docs/media/screenshot.png)

[Watch the preview (MP4)](https://github.com/blazium-games/template_2d_push_puzzle/blob/master/docs/media/preview.mp4)

Slide one crate onto one plate. A push into a wall or a blocker is rejected.

Follow-on scene: `scenes/board_two.tscn`.

## What you get

- A 4x4 dungeon board with one crate, one pressure plate (blue), and two wall blocks, in CC0 pixel art.
- A knight that follows the crate. It only decorates: the crate moves on WASD, and the knight steps into the cell the crate just left.
- Feedback for every rule: a slide with dust on a shove, a bump, red flash, and shake on a reject, a purple rewind with afterimages on undo, and confetti, coins, and a banner on a solve. The side panel names each outcome.
- Quiet sound effects for shove, reject, undo, solve, and pause, and a soft music loop. A pause veil on Escape. A "Made with Blazium" line.
- Shove rules in one small script that runs without a window, with Autowork tests.
- An undo for the last shove, and a follow-on board that loads once the crate sits on the plate.
- A pause on Escape, an input map check, and a crash reporter sidecar, already wired.

## How to play

- W, A, S, D shove the crate one cell north, west, south, or east.
- A shove off the board or into a blocker is rejected and the crate stays put.
- Space undoes the last shove. On board two, Space tries a pull, which is rejected, so it undoes the last shove instead.
- Put the crate on the plate. The board holds for a moment, then board two loads.
- Board two uses the same plate and blockers with a new crate start. Solving it shows a "Board clear" banner. There is no board three yet.
- Escape pauses and resumes.
- F and left click are mapped as the primary action, but this starter does not use them yet.

## Where to start editing

- `scripts/rules.gd`: the board size, crate, plate, blockers, and every reject. Start here.
- `scripts/presenter.gd`: reads input on the opener board and hands each rule result to the Art node.
- `scripts/follow.gd`: the same for board two.
- `scripts/board_art.gd`: draws the floor, brick ring, blockers, and plate from `rules.gd`, so the picture always matches the rules, and plays every reaction. Cells are 48 px with a 52 px step; tiles are 16 px art at scale 3.
- `scripts/hud.gd`: side panels, notice line, shove tally, solve banner, pause veil, and the music loop.
- `scenes/opener.tscn` and `scenes/board_two.tscn`: the camera, the Art node with the crate and knight, and the Hud.
- `assets/`: the CC0 art, sounds, and font in use. See [Credits](#credits).
- `tests/gdscript/test_loop.gd`: add a test for each new rule or reject.
- `tools/capture/capture.tscn` with `tools/capture/demo_driver.gd`: the scripted run used for the preview. It prints a `DEMO ok` or `DEMO FAIL` line for each step, so it doubles as a quick play check: `blazium --path . res://tools/capture/capture.tscn`. Set `DEMO_NO_CAPTIONS=1` to hide its captions.

## Open

Download the editor from [blazium.app/download](https://blazium.app/download), or install it with:

```text
blazium-cli install latest-release
```

Open this folder and press Play. The main scene is `scenes/opener.tscn`.

## Controls

WASD or the left stick moves. Space or the south gamepad button leaps. Escape or Start pauses. F, left click, or the west gamepad button is the primary action.

## Tests

From this folder, with `blazium` on your PATH:

```text
blazium --headless --path . -s res://run_tests.gd
python tools/check_names.py
```

Exit code 0 on both is the pass. Crash reporting is in [docs/crash-reporting.md](docs/crash-reporting.md). How to extend this starter is in [docs/engineer.md](docs/engineer.md).

Game MCP tools: `read_push, reset_push, set_halt, exercise_push`. `exercise_*` calls one public rule method. Pass `action` and an `args` array. It is not eval. Headless Autowork does not start MCP unless you also pass `--enable-mcp`.

## Blazium Engine

[Blazium Engine](https://blazium.app) is the free MIT game engine. The editor belongs to it. `blazium-cli` installs editors, manages projects, remote-controls a running editor, and deploys to Steam and itch.io. Two lines ship: `blazium-dev` is the Godot 4.3+ line, and `blazium_4.8` is the Godot 4.8+ line. Hub, the crash reporter, skills, and subagents track `blazium_4.8`.

## Publish on Blazium Games

Games made from this starter can be published on [Blazium Games](https://blazium.games). Docs are at [docs.blazium.games](https://docs.blazium.games). Upload builds with `chauffeur`, from the `@blazium-games/cli` package.

[Blazium Games](https://blazium.games) is a separate store, operated by Divine Games, Inc. It is the platform for playing and publishing games, applications, mods, and assets. The Blazium engine and the Blazium Games store are independent: a game on that store does not have to be made with the Blazium engine, and the engine does not require that store.

## Community

- Official website: [https://blazium.app/](https://blazium.app/)
- IndieDB blog: [https://www.indiedb.com/engines/blazium-engine](https://www.indiedb.com/engines/blazium-engine)
- Official community: [Discord](https://blazium.app/chat)
- Docs: [docs.blazium.app](https://docs.blazium.app)

## Platform

- Docs: [docs.blazium.app](https://docs.blazium.app) and [docs.blazium.games](https://docs.blazium.games)
- Skills: `npm install @blazium-engine/skills`
- Editor MCP: http://127.0.0.1:6506/mcp for scenes, scripts, and Autowork tools
- Game MCP: http://127.0.0.1:6507/mcp for this starter only
- CLI: [blazium-cli](https://github.com/blazium-games/blazium-cli) installs the editor. It is not the Games uploader.
- Hub: [BlaziumHub](https://github.com/blazium-games/blazium-hub) opens projects in the editor
- Launcher: [BlaziumLauncher](https://github.com/blazium-games/games_launcher) plays store games. It does not open this starter.
- Support: [blazium-games/support](https://github.com/blazium-games/support/issues). Status: [status.blazium.games](https://status.blazium.games)

Run one starter at a time. Every starter uses ports 6506 and 6507.

## Support

- Bugs in this starter: open an issue on this repository.
- Engine bugs: [blazium-games/blazium](https://github.com/blazium-games/blazium/issues).
- Store, account, or payment issues: [blazium-games/support](https://github.com/blazium-games/support/issues) or [blazium.games/support](https://blazium.games/support). Email [support@blazium.games](mailto:support@blazium.games) for account and payment problems. Do not post passwords, login codes, API keys, or payment details.
- Security reports: use the private advisory on [blazium-games/support](https://github.com/blazium-games/support/security/advisories/new). Do not open a public issue.
- Status: [status.blazium.games](https://status.blazium.games).

## Credits

Art, sounds, music, and the font are CC0 packs from itch.io: 0x72 DungeonTileset II, Ninja Adventure by pixel-boy, Interface SFX Pack 1 by obsydianx, and m5x7 by managore. The full list of files is in [assets/CREDITS.md](assets/CREDITS.md).

## License

Licensed under the MIT License. See [LICENSE](LICENSE). The files under `assets/` are CC0; see [assets/CREDITS.md](assets/CREDITS.md).
