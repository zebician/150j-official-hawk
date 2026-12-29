# 150J Official Hawk — shared asset library

> Public mirror snapshot from `zebician/BrainHawk` branch `feature/sort150` (library source commit `260b22380545397da8823eaf3d6052f0708dc4e8`). Local paths were removed. The repository README is the handoff guide.

Location in the repository: `assets/hawk/`. Code: `scripts/hawk/`.
Build tools: `tools/hawk/`.
Desktop delivery copy: `150J Official Hawk/`.

The library is shared by every 150Jayhawkers Studios product. Sort150 already
uses it (menu, loading, tutorial, achievements, level complete); the HawkDoku
demo in `hawkdoku/` is built on it.

## Public GitHub mirror (handoff)

The library is published for DeepAI and the 150J Development Coordinator at
**https://github.com/zebician/150j-official-hawk** (public repository), branch
`main`, commit **`54f175861bf3432f16bb69471c46e8b9b0c2fed8`**. It is a
library-only snapshot of `zebician/BrainHawk` branch `feature/sort150`
(library source commit `260b22380545397da8823eaf3d6052f0708dc4e8`); it contains
no application source and no HawkDoku source files were modified.

Mirror paths (relative to the repository root): `assets/hawk/game/`,
`assets/hawk/hd/`, `assets/hawk/hi/`, `assets/hawk/frames/`,
`assets/hawk/animations/`, `assets/hawk/sheets/`, `assets/hawk/logo/`,
`assets/hawk/reference/`, `assets/hawk/palette.json`,
`scripts/hawk/`, `tools/hawk/`, `docs/`, `README.md`, `verify_library.py`,
`MANIFEST.sha256`, `.gitattributes`. Local machine paths and personal names
were removed from the mirror's docs and build tools. Raw file URL pattern:
`https://raw.githubusercontent.com/zebician/150j-official-hawk/54f175861bf3432f16bb69471c46e8b9b0c2fed8/<path>`.

## Folder map

| Path | Contents |
| --- | --- |
| `reference/` | Approved character sheet (`hawkdoku_approved_reference.png`, `.webp`). Source of truth. |
| `game/` | 48 transparent PNG sprites, 256×256, palette PNG (256 colours), about 20 KB each. Plus `blink_half.png`, `blink_closed.png`. In-game use. |
| `hd/` | The same 48 sprites + 2 blink overlays at 512×512. Use for large hawks (over ~120 logical px) and tablets. |
| `hi/` | The same 48 sprites + 2 blink overlays at 1024×1024. Source art for stores, print, video. |
| `frames/` | Animation frames for the 7 animations (44 PNGs, 512 px): `idle_breathing` (6), `blink` (5), `selection` (5), `correct_placement` (6), `angry_reaction` (6), `mistake_correction` (8), `victory_celebration` (8). |
| `animations/` | Preview GIFs for the 7 animations and `150j_hawk_animations.mp4` (all clips). |
| `sheets/` | `character_reference_sheet.png`, `all_12_variations.png`, `all_48_expressions.png`, `expression_comparison_sheet.png`, `color_comparison_sheet.png`, `white_vs_silver_comparison.png`, `colorblind_marks_sheet.png`, `color_palette_reference.png`, `reference_vs_artwork_comparison.png`, `animations_contact_sheet.png`; `character_reference/` holds per-hawk 1024 px reference cards. |
| `logo/` | `150j_hawk_logo.png` (mascot + wordmark), `150j_hawk_emblem.png` (shield emblem), `150j_hawk_logo_lockup.png`, `official_hawk_full_{neutral,happy,angry,celebrating}.png` (full-body 1024 px), `150j_hawk_logo_lockup_preview.jpg`. |
| `palette.json` | Machine-readable palette: order, names, marks, hex values, fixed brand colours. |
| Desktop `07_HawkDoku_Gameplay/` | HawkDoku gameplay screenshots (16 PNG) and `HawkDoku_Gameplay_720x1280.mp4` (22.5 s, 720×1280, with sound). Not in the repository: kept in the Desktop delivery folder `150J Official Hawk/`. |

Total about 31 MB in the repository. The Android export excludes `hi/`,
`sheets/`, `frames/`, `reference/`, `animations/` and `logo/`; only
`game/` and `hd/` (about 4.5 MB) ship in the APK.

## Naming

`<color_id>_<expression>.png`, for example `royal_blue_neutral.png`,
`silver_angry.png`. `color_id` is one of the 12 ids in the order listed in
`docs/HAWK_CHARACTER.md`; `expression` is `neutral`, `happy`, `angry` or
`celebrating`. Blink overlays are `blink_half.png` and `blink_closed.png`.

## Animations

All in-game animation is transform-only (squash, hop, shake, tilt, blink
overlay) driven by `HawkActor`. No per-frame textures are needed on device.

| Animation | Length | Use |
| --- | --- | --- |
| `idle_breathing` | 2.6 s loop | Gentle breathing and occasional blink (menus, guides). |
| `blink` | 0.18 s | Eye blink overlay during idle. |
| `selection` | 0.24 s | Pop when a hawk is picked. |
| `correct_placement` | 0.55 s (plus optional hold) | Happy hop after a correct move. |
| `angry_reaction` | 0.55 s | Puff, tremble and forward tilt; the angry face stays afterwards. |
| `mistake_correction` | 0.85 s | Two happy hops, then neutral. |
| `victory_celebration` | 0.8 s per bounce, loop | Raised-wing bounce for completion. `phase` offsets the bounce for a wave across the board. |

Reduced motion (`reduced_motion = true`) turns all motion off: expressions swap
instantly, the celebrating face still appears, idle breathing and blinking stop.

## Using the hawk in Godot

```gdscript
const HawkActor := preload("res://scripts/hawk/hawk_actor.gd")

var hawk := HawkActor.new()          # or UIKit.hawk_actor(color_idx, size, expr, hd, idle)
hawk.color_idx = 0                   # 0..11 in palette order
hawk.use_hd = true                   # 512 px textures instead of 256 px
hawk.auto_idle = true                # breathing + blinking
hawk.reduced_motion = bool(BH.setting("reduce_motion"))
add_child(hawk)
hawk.react_wrong()                   # angry at once, stays angry
hawk.correct_mistake()               # happy hop, then neutral
hawk.react_correct()                 # happy pop, then neutral
hawk.celebrate(true, phase_seconds)  # celebrating loop; celebrate(false) stops
hawk.set_expression_instant("neutral")
```

`UIKit.hawk_actor(color_idx, size, expression, use_hd, auto_idle)` in
`scripts/ui/ui_kit.gd` builds an actor that already follows the reduced-motion
setting. If a texture is missing the actor falls back to the vector renderer
`scripts/hawk/hawk_art.gd`, so the library works before the assets are built.

## Rebuilding

Rendering needs a display (windowed Godot, not `--headless`).

```bash
GODOT="godot"
# 1. Masters (2048 px) into <temp>/hawk_master, full-body hawks, blink overlays, animation frames
"$GODOT" --path . res://tools/hawk/render_hawks.tscn
"$GODOT" --path . res://tools/hawk/render_animations.tscn
# 2. Optimise, build sheets, logos, GIF/MP4 previews, palette.json, Desktop folder
python tools/hawk/build_hawk_library.py
# 3. Refresh the Godot import cache
"$GODOT" --headless --path . --import
```

`tools/hawk/build_hawk_library.py` takes parts: `textures logos sheets anim
palette desktop`. The Desktop folder is written to
`<local path>`.

## Desktop delivery folder

| Folder | Contents |
| --- | --- |
| `01_Approved_Reference` | Approved sheet, PNG and WebP. |
| `02_Official_Hawk` | Official Royal Blue hawks: 4 expressions (1024 px), 4 full-body poses, all 12 variations (1024 px), logo, emblem, lockup. |
| `03_All_48_Expressions_512` | All 12 colours × 4 expressions at 512 px, numbered `01_`..`12_`. |
| `04_Animation_Previews` | 7 GIFs, the combined MP4, contact sheet and all 44 animation frames. |
| `05_Game_Ready_Assets` | `game_256/`, `hd_512/`, `hi_1024/`, `blink/`, `logo/`. |
| `06_Comparison_Sheets` | Character reference sheet and all comparison sheets. |
| `07_HawkDoku_Gameplay` | 16 gameplay screenshots and the 22.5 s gameplay video. |
| `08_Documentation` | This guide, the character guide, the HawkDoku integration guide, `palette.json`, the README. |

## Verification

- `tests/run_tests.gd` (`test_hawk_library`) checks all 48 sprites in all three
  resolutions, blink overlays, palette order, unique marks, white/silver
  contrast, transparent background, logo/sheet files, the actor state machine
  and reduced motion.
- `hawkdoku/demo_capture.gd` drives the demo with real pointer events and checks
  41 behaviour points; it writes the gameplay screenshots and frames for the
  gameplay video.
- Final Sort150 build v1.0.4: the automated suite passed (484 checks, 0 failed;
  `docs/qa/tests_v104.log`) and the phone and tablet emulator runs show the
  approved hawk in the tutorial, on the menu and on the result card
  (`Sort150 Preview/Phase3_v1.0.4/`). The library was not changed after v1.0.3;
  `hawkdoku/` and its `demo_capture` were not run or modified.
- Public GitHub mirror: a fresh clone of branch `main` at commit
  `54f175861bf3432f16bb69471c46e8b9b0c2fed8` passes `python verify_library.py`
  (48 sprites in `game/`, `hd/` and `hi/`, 44 animation frames, 458 files
  match `MANIFEST.sha256`, 0 failed); raw URLs return HTTP 200 anonymously.
- Delivery status for DeepAI: `docs/HAWKDOKU_INTEGRATION.md` (Delivery status),
  the public repository above, and `150J Official Hawk/DELIVERY_STATUS.txt` on
  the shared delivery folder.
