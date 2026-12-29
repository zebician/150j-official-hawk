# 150J Official Hawk — shared asset library

Official mascot asset library of **150Jayhawkers Studios (150J)** for BrainHawk
products. This public repository is the GitHub handoff point for **DeepAI** and
the **150J Development Coordinator**; it contains no application source code.

## Snapshot

- Source repository: `zebician/BrainHawk` (private), branch `feature/sort150`,
  library source commit `260b22380545397da8823eaf3d6052f0708dc4e8` (Sort150 v1.0.4; the library was not
  changed after v1.0.3).
- This mirror: branch `main` of `zebician/150j-official-hawk`.
- Approved design: `assets/hawk/reference/hawkdoku_approved_reference.png`
  (the approved HawkDoku character sheet). The older hawk art is replaced.

## What is here (48 approved sprites)

12 colours x 4 expressions = **48 sprites** in three sizes:

| Path | Contents |
| --- | --- |
| `assets/hawk/game/` | 48 sprites, 256x256 transparent palette PNG + `blink_half.png`, `blink_closed.png` |
| `assets/hawk/hd/` | The same 48 sprites, 512x512 + 2 blink overlays |
| `assets/hawk/hi/` | The same 48 sprites, 1024x1024 + 2 blink overlays |
| `assets/hawk/sheets/` | Comparison and reference sheets (all 12 variations, all 48 expressions, colourblind marks, palette, reference vs artwork) |
| `assets/hawk/frames/` | 44 animation frames (512 px) for the 7 animations |
| `assets/hawk/animations/` | 7 preview GIFs and `150j_hawk_animations.mp4` |
| `assets/hawk/logo/` | Logo, emblem, lockup, full-body neutral/happy/angry/celebrating |
| `assets/hawk/reference/` | Approved character sheet (PNG + WebP) |
| `assets/hawk/palette.json` | Machine-readable colour order, names, badge marks, hex values, brand colours |
| `scripts/hawk/` | `hawk_palette.gd`, `hawk_art.gd`, `hawk_actor.gd` (Godot 4.7) |
| `tools/hawk/` | `render_hawks.gd/.tscn`, `render_animations.gd/.tscn`, `build_hawk_library.py` |
| `docs/` | `HAWK_CHARACTER.md`, `HAWK_ASSET_LIBRARY.md`, `HAWKDOKU_INTEGRATION.md` (local paths scrubbed) |
| `verify_library.py` | Standalone verifier: sprite counts, sizes, naming, SHA-256 manifest |
| `MANIFEST.sha256` | SHA-256 of every file in this repository |

Colours (in palette order): royal_blue, crimson_red, black, white, silver,
orange, green, yellow, purple, brown, teal, pink.
Expressions: `neutral`, `happy`, `angry`, `celebrating`.
File naming: `<color_id>_<expression>.png` (for example `royal_blue_neutral.png`).

## Exact paths for HawkDoku and other BrainHawk apps

Copy into the Godot project (keep the folder names):

```text
scripts/hawk/hawk_palette.gd   -> res://scripts/hawk/hawk_palette.gd
scripts/hawk/hawk_art.gd       -> res://scripts/hawk/hawk_art.gd
scripts/hawk/hawk_actor.gd     -> res://scripts/hawk/hawk_actor.gd
assets/hawk/game/             -> res://assets/hawk/game/   (256 px, in-game)
assets/hawk/hd/               -> res://assets/hawk/hd/     (512 px, tablets / large hawks)
assets/hawk/palette.json      -> res://assets/hawk/palette.json
```

Use `assets/hawk/hi/` only for stores, print and video (do not ship it in an APK
or AAB). Minimal use:

```gdscript
const HawkActor := preload("res://scripts/hawk/hawk_actor.gd")
var hawk := HawkActor.new()
hawk.color_idx = 0          # 0..11 palette order
hawk.use_hd = true          # 512 px textures
hawk.auto_idle = true       # breathing + blinking
add_child(hawk)
hawk.react_wrong()          # angry at once, stays angry
hawk.correct_mistake()      # happy hop, then neutral
hawk.react_correct()        # happy pop, then neutral
hawk.celebrate(true, 0.0)   # celebrating loop
```

The behaviour contract (correct / wrong / correction / celebration / reduced
motion) is in `docs/HAWKDOKU_INTEGRATION.md`. Recommended in-game use:
`assets/hawk/game/` for sprites up to about 120 logical px, `assets/hawk/hd/`
above that. The actor falls back to the vector renderer `hawk_art.gd` if a
texture is missing.

## Verification

Run from the repository root:

```bash
python verify_library.py
```

It checks:

- all 12 colours x 4 expressions exist in `game/`, `hd/` and `hi/` (48 each),
- PNG dimensions are 256, 512 and 1024 px and the images are transparent
  palette PNGs (colour type 3, tRNS chunk present),
- `blink_half.png` and `blink_closed.png` exist in all three sizes,
- every file matches `MANIFEST.sha256`,
- `palette.json` lists the 12 colours in the documented order.

The same sprite set is covered by Sort150's automated suite
(`test_hawk_library`, 484 checks passed in v1.0.4; the log is kept in the
private source repository) and was reviewed in the final v1.0.4 phone and tablet
emulator QA screenshots.

## Notes for DeepAI and the 150J Development Coordinator

- **Use it:** copy `scripts/hawk/` and the sprite folders above into HawkDoku,
  or open a pull request against the shared BrainHawk repository. Review the
  behaviour contract in `docs/HAWKDOKU_INTEGRATION.md` first.
- **HawkDoku source is not in this repository.** HawkDoku game source belongs
  to its developer and was not modified by the Sort150 work. Only the shared
  hawk library and its documentation are published here.
- **Ads:** BrainHawk promise is **"10 levels. One ad. 30 seconds max."** The hawk
  library adds no ads, payment code, tracking or network code. The separate
  HawkDoku prototype (not part of this repository) runs no ads.
- **Reduced motion:** set `hawk.reduced_motion = true` to turn off idle
  breathing, blinking, shakes and bounces (expressions still change).
- **Ownership:** (c) 150Jayhawkers Studios. The approved character sheet is the
  design source of truth. Shared for use in BrainHawk / 150J products. Do not
  change the approved sprites without the studio owner's approval, and do not
  redistribute outside 150J / BrainHawk projects without permission.
- **Questions or sign-off:** contact the 150Jayhawkers Studios owner through the BrainHawk
  project channels.
