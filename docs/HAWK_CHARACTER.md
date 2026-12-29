# 150J Official Hawk — character guide

> Public mirror snapshot from `zebician/BrainHawk` branch `feature/sort150` (library source commit `260b22380545397da8823eaf3d6052f0708dc4e8`). Local paths were removed. The repository README is the handoff guide.

The studio approved the new HawkDoku character sheet. That sheet is the authoritative
visual reference and replaces all older hawk artwork.

- Reference copy: `assets/hawk/reference/hawkdoku_approved_reference.png` (and `.webp`), 1536×1024, "HawkDoku Character Set".
- Desktop copy: `150J Official Hawk/01_Approved_Reference/`.
- The artwork in this repository is original. It is not traced from, and does not
  copy, the University of Kansas Jayhawk, historical Jayhawk artwork (1941 or any
  other era), KU logos, or Meowdoku assets. Commercial trademark clearance is
  still pending and is an owner task.

## Approved traits (kept in every sprite)

| Trait | How it is kept |
| --- | --- |
| Crimson feather crest | Swept-back multi-feather crest with dark roots and a royal blue accent streak. |
| Royal blue wings | Layered blue wing (dark, base, light feathers); the Royal Blue colourway keeps crimson crest and tail with royal blue wings, exactly like the sheet. |
| White chest and cheek feathers | White face mask and chest ruff with cool grey shading in every colourway. |
| Short hooked golden beak, dark grey tip | Gold upper beak, hooked dark grey tip, dark mouth line. |
| Expressive golden eyes | Gold iris, dark pupil, white catch light. |
| Golden talons | Three-toed gold feet with dark claws on the full-body art. |
| Crimson tail feathers | Swept crimson tail with blue tips. |
| Royal blue and gold 150J chest shield | Blue shield, gold trim, cream "150J" lettering. The shield also carries the colour's colourblind feather mark. |
| Bold, polished cartoon style | Bold dark outline, cel shading, consistent proportions and expression poses. |

All 48 sprites (12 colours × 4 expressions) come from one vector drawing routine,
`scripts/hawk/hawk_art.gd`, so proportions, line weight and personality stay
identical across every colour and expression.

## Colours (fixed order)

Order used everywhere (Board, palette, sheets, file numbering):

| # | id | Name | Mark (colourblind badge) | Main hex |
| --- | --- | --- | --- | --- |
| 1 | `royal_blue` | Royal Blue (official colourway) | circle | `#C8202F` crest / `#2A5FD6` wings |
| 2 | `crimson_red` | Crimson Red | triangle | `#C8202F` |
| 3 | `black` | Black | diamond | `#23262B` |
| 4 | `white` | White | square | `#F2F4F7` |
| 5 | `silver` | Silver | ring | `#A9B2BD` |
| 6 | `orange` | Orange | chevron | `#F07818` |
| 7 | `green` | Green | cross | `#2E9E4F` |
| 8 | `yellow` | Yellow | star | `#F5C518` |
| 9 | `purple` | Purple | crescent | `#7A3FD1` |
| 10 | `brown` | Brown | bars1 | `#8A5A2B` |
| 11 | `teal` | Teal | bars2 | `#149E9E` |
| 12 | `pink` | Pink | dots | `#F062A8` |

The palette is defined once in `scripts/hawk/hawk_palette.gd` and exported to
`assets/hawk/palette.json`. The 12 feather marks are the same 12 marks used on
the Sort150 trucks (`scripts/ui/truck_art.gd`), so colour-blind players learn one
symbol set for both games. A mistake never shows by colour alone: the wrong hawk
also changes to the angry face, shakes, and sits on an orange-red ring in the
board.

**White vs Silver.** White is bright (`#F2F4F7`, luminance 0.90), silver is a
mid steel grey (`#A9B2BD`, luminance 0.44), a contrast ratio of about 1.9:1 in
lightness alone. White also carries the square mark, silver the ring mark, and
their wing shading differs. See `assets/hawk/sheets/white_vs_silver_comparison.png`.

## Expressions (4 per colour = 48 sprites)

| Expression | Look | When it is used |
| --- | --- | --- |
| `neutral` | Relaxed face, open confident eyes, closed calm beak. | Default board state and every idle hawk. |
| `happy` | Smiling open beak, bright eyes with raised brows, small sparkle. | After a correct placement, and after a mistake is corrected (then returns to neutral). |
| `angry` | Strongly lowered V brows, narrowed eyes, puffed crest, open angry beak with visible tongue, frustrated forward-leaning pose (full body). | Immediately when a wrong hawk is placed. Stays until the hawk is corrected or removed. |
| `celebrating` | Excited eyes, wide open smiling beak, raised wings, bouncing body (full body pose). | When the puzzle is complete: all hawks celebrate together. |

The angry face is a classic "grumpy mascot" attitude with its own look: V-shaped
brow ridge, puffed crest, open scolding beak. It is not a copy of any historical
mascot.

## Behaviour contract (HawkDoku and any future puzzle game)

1. Wrong placement → the hawk changes to `angry` at once, plays one short
   frustration animation (`angry_reaction`, 0.55 s), then keeps the angry face
   until it is corrected or removed.
2. The hawk keeps its colour while angry.
3. No lives, no penalties, no forced removal.
4. If optional instant mistake detection is off, a placed hawk waits for the
   Check action before it turns angry.
5. Corrected mistake → `happy` with a short positive hop (`mistake_correction`,
   0.85 s) → back to `neutral`.
6. Correct placement → `happy` with a short pop (`correct_placement`, 0.55 s) →
   `neutral`.
7. Puzzle complete → `celebrating` loop for every hawk, optional victory sound.
8. Reduced motion: instant expression swaps, no shake, hop, bounce or idle
   breathing. The celebrating face is still shown.
9. BrainHawk ad policy is unchanged: **10 levels. One ad. 30 seconds max.** The
   hawk never triggers ads, lives or purchases.

## Rules for using the hawk

- Do not crop, mirror, recolour or redraw the hawk. Use the sprites as they are.
- Do not place the hawk on a clashing background; the white chest needs the dark
  outline to stay readable.
- Keep the shield visible: the "150J" and the feather mark are part of the brand.
- Keep at least 12 px clear space around the artwork.
- Use `assets/hawk/game/` (256 px) for in-game sprites and `assets/hawk/hd/`
  (512 px) when the hawk is drawn larger than about 120 logical px, or on
  tablets.
- Commercial trademark clearance is pending. Treat the hawk as a 150Jayhawkers
  Studios asset; do not sublicense it.
