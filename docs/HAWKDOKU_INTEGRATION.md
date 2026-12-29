# HawkDoku integration — the 150J Official Hawk in play

> Public mirror snapshot from `zebician/BrainHawk` branch `feature/sort150` (library source commit `260b22380545397da8823eaf3d6052f0708dc4e8`). Local paths were removed. The repository README is the handoff guide.

This document describes how the approved hawk is wired into HawkDoku gameplay,
what was verified, and what still needs the HawkDoku owners.

## Coordination status (important)

The assignment requires coordination with DeepAI and the 150J Development
Coordinator before shared BrainHawk or HawkDoku files are changed.

- This workspace has no BrainHawk app source and no HawkDoku game source. The
  only game repository here is Sort150 (GitHub `zebician/BrainHawk`, PR #1).
- DeepAI and the 150J Development Coordinator cannot be reached from this
  environment (no contact channel, no shared checkout).
- Therefore **no shared BrainHawk or HawkDoku file was modified**. The hawk is
  delivered as a standalone library (`scripts/hawk/`, `assets/hawk/`) that the
  HawkDoku team can drop in, plus a self-contained, playable HawkDoku prototype
  in `hawkdoku/` that proves the gameplay rules below.
- The prototype is a review build. It is excluded from the Sort150 APK and must
  not be presented as the shipped HawkDoku game.

## Delivery status (v1.0.4, 2026-12-29)

- **Asset library: complete.** 12 colours × 4 expressions = **48 sprites** at 1024, 512 and 256 px
  (`assets/hawk/{hi,hd,game}/`), 2 blink overlays per size, 44 animation frames, 7 GIFs, one preview MP4,
  comparison sheets, logos and `palette.json`. `tests/run_tests.gd` (`test_hawk_library`) checks all 48 sprites in
  all three sizes, transparency, white/silver contrast, the actor state machine and reduced motion.
- **Approved design.** The art follows the approved HawkDoku character sheet
  (`assets/hawk/reference/hawkdoku_approved_reference.png`); `assets/hawk/sheets/reference_vs_artwork_comparison.png`
  puts the sheet next to the production sprites. The older hawk artwork is replaced.
- **Handoff package ready.** `<local path>` holds folders 01-08, `README.txt`
  and `DELIVERY_STATUS.txt`. Folder `03_All_48_Expressions_512` has 48 files; `05_Game_Ready_Assets` has
  `game_256` (50 = 48 + 2 blink), `hd_512` (50), `hi_1024` (48), `blink` (6) and `logo` (7).
- **Sort150 use.** The final v1.0.4 build shows the approved hawk on the menu, the loading screen, the three-step
  tutorial, the achievements panel and the level-complete card. The APK ships `assets/hawk/game/` and
  `assets/hawk/hd/` only.
- **Public GitHub handoff.** The library is published at **https://github.com/zebician/150j-official-hawk**
  (branch `main`, commit `54f175861bf3432f16bb69471c46e8b9b0c2fed8`). Paths: `assets/hawk/game/` (48 sprites + 2 blink),
  `assets/hawk/hd/` (48 + 2 blink), `assets/hawk/hi/` (48 + 2 blink), `assets/hawk/frames/` (44 frames),
  `assets/hawk/animations/`, `assets/hawk/sheets/`, `assets/hawk/logo/`, `assets/hawk/reference/`,
  `assets/hawk/palette.json`, `scripts/hawk/`, `tools/hawk/`, `docs/`, `README.md`, `verify_library.py`, `MANIFEST.sha256`.
  A fresh clone passes `verify_library.py` (48 sprites in all three sizes, 44 frames, 458 manifest hashes, 0 failed).
- **DeepAI coordination is still open.** No contact channel for DeepAI or the 150J Development Coordinator is known,
  so no direct message was sent; the public repository above and the shared delivery folder (`150J Official Hawk/`)
  are the handoff points. `hawkdoku/` was not modified (it is frozen per the studio owner). The owners should copy `scripts/hawk/`
  and the hawk sprites into HawkDoku and review the behaviour contract.

## What the prototype contains

| File | Role |
| --- | --- |
| `hawkdoku/hawkdoku_logic.gd` | Sudoku-family puzzle model for 4×4 (2×2 boxes), 6×6 (2×3 boxes), 9×9 (3×3 boxes), 12×12 (3×4 boxes). One hawk colour per row, column and box. Generator, backtracking solver, placement rules, check-all, hint. |
| `hawkdoku/hawkdoku_board.gd` | Board of `HawkActor`s. Given hawks, placed hawks, angry ring, cursor, keyboard arrows/Enter. |
| `hawkdoku/hawkdoku_demo.gd` + `.tscn` | Complete playable demo: size tabs, New puzzle, Check, Instant check ON/OFF, Reduce motion ON/OFF, palette of 12 hawks, hint, status, result card with the celebrating hawk. |
| `hawkdoku/demo_capture.gd` + `.tscn` | Automated gameplay driver: real pointer events, 40 checks, 16 screenshots, Movie Maker recording for the gameplay video. |
| Desktop `150J Official Hawk/07_HawkDoku_Gameplay/` | The captured screenshots and gameplay video (Desktop delivery folder; not in the repository or the public mirror). |

Run it:

```bash
GODOT="godot"
"$GODOT" --path . res://hawkdoku/hawkdoku_demo.tscn                      # play it
"$GODOT" --path . res://hawkdoku/demo_capture.tscn -- --out=<temp>/hawkdoku_shots   # checks + screenshots
```

## Gameplay rules as implemented

| Situation | Hawk reaction | Extra feedback |
| --- | --- | --- |
| Hawk placed correctly | `happy`, short pop (`correct_placement`), then `neutral` | Gold ring; status "Correct placement!" |
| Hawk placed wrongly, instant check ON | `angry` at once, `angry_reaction` (0.55 s), then stays angry until corrected or removed | Orange-red ring around the cell, "Wrong hawk!" status, Mistakes counter. The hawk keeps its colour. |
| Wrong hawk corrected | `happy`, `mistake_correction` (0.85 s), then `neutral` | Ring removed; status "Mistake corrected!" |
| Angry hawk removed (tap the same hawk again) | Removed; cell empty | Mistakes counter is not a penalty |
| Instant check OFF | Wrong hawk waits as `neutral` with no ring | "Check" turns every wrong hawk `angry` and reports the count |
| Puzzle complete | Every hawk turns `celebrating` and bounces in a wave; the result card shows the celebrating hero hawk | Optional victory sound (`win.wav`), time and mistake summary |

Colour is never the only signal: an angry hawk has a different face, a shake
animation, a ring on the board and the status line. There are no lives, no
penalties, no forced removals and no purchases. The hint keeps working.

## Dialogue between logic and actor

`HawkdokuLogic.place()` returns one of `"locked" | "same" | "correct" |
"wrong" | "unchecked"`; `HawkdokuBoard` maps a cell result to the actor call:

| Result | Actor call |
| --- | --- |
| `correct` | `react_correct()` → happy → neutral |
| `wrong` | `react_wrong()` → angry at once, shake, stays angry |
| `unchecked` | `set_expression_instant("neutral")` |
| previous cell was `angry`, now `correct` | `correct_mistake()` → happy → neutral |
| solved | `celebrate(true, phase)` for every hawk |

When the chosen hawk replaces a hawk of another colour, the cell simply shows
the new hawk; when the same hawk is tapped on its own cell, it is removed
(`clear_cell`).

`HawkdokuLogic` API: `new_puzzle(size, seed, blank_ratio)`, `place(i, color)`,
`clear_cell(i)`, `check_all()`, `wrong_count()`, `remaining()`, `hint_cell()`,
`is_solved()`.

## Reduced motion

The demo toggle and the shared `reduce_motion` setting do the same thing: the
hawk gets `reduced_motion = true`. A wrong hawk turns angry instantly with **no**
shake, a correction swaps straight back to neutral, and completion shows the
celebrating face without the bounce. The checks assert zero offset/scale on the
actor in that mode.

## BrainHawk advertising policy

Unchanged: **10 levels. One ad. 30 seconds max.** No ads, ad SDKs, lives or
energy systems are added by the hawk work. The HawkDoku demo runs no ads and
says so on its result card.

## Where Sort150 uses the hawk (BrainHawk integration)

Sort150 keeps its truck gameplay and artwork; the hawk is the studio mascot:

| Place | File | Use |
| --- | --- | --- |
| Main menu | `scripts/ui/menu_screen.gd` | Official hawk beside the SORT150 title, "150Jayhawkers Studios • BrainHawk", "Starring the 150J Official Hawk". |
| Loading | `scripts/ui/game_screen.gd` | Hawk on the "Loading puzzle…" / "Building a new … puzzle" screen. |
| Tutorial | `scripts/ui/tutorial_overlay.gd` | Three-step How to Play guide guided by the hawk (neutral → happy → celebrating). |
| Achievements | `scripts/ui/stats_screen.gd` | Hawk header on the achievements panel (neutral / happy / celebrating by progress). |
| Level complete | `scripts/ui/game_screen.gd` | Celebrating hawk on the result card. |
| Studio branding | menu, tutorial, result card | 150Jayhawkers Studios / BrainHawk lines. |

All Sort150 uses go through `UIKit.hawk_actor()`, which applies the
`reduce_motion` setting. The hawk assets used by Sort150 ship in the APK
(`assets/hawk/game/` and `assets/hawk/hd/`).

## Verified

`demo_capture.gd` run on the demo (41 checks, 0 failures):

- 9×9 start board, 12×12, 6×6 and 4×4 boards load and accept placements.
- Correct placement shows happy, returns to neutral, keeps colour.
- Wrong placement turns angry at once, keeps colour, flags the cell, plays
  `angry_reaction`, stays angry after the animation.
- Correction shows happy, clears the flag, returns to neutral, keeps the new
  colour.
- Tapping an angry hawk removes it.
- Completion turns all 81 hawks celebrating, shows the result card and keeps
  the celebration behind it.
- Reduced motion: instant angry, no animation, no offset/scale; correction goes
  straight to neutral.
- Instant check OFF keeps a wrong hawk neutral until Check turns it angry.
- 4×4 completion works.

Screenshots and video: Desktop `150J Official Hawk/07_HawkDoku_Gameplay/`
(not in the repository or the public mirror). The 22.5 s video shows a correct placement, a wrong
placement with the angry reaction, the angry hawk staying angry, the correction,
puzzle completion with the celebrating hawks, the 12×12 / 6×6 / 4×4 boards,
reduced motion and the Check mode.

## Not verified here

- The demo was run on the desktop build (720×1280 window), not on an Android
  device.
- No audio listening test; the video's audio track was checked for signal only.
- The real HawkDoku app, shared BrainHawk code, and any coordination with DeepAI
  or the 150J Development Coordinator are still open. The owners should review
  this contract before merging the library into those projects.
