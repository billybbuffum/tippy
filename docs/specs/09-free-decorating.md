# Spec 09: Free decorating

**Goal:** she arranges the camp however she likes, instead of choosing among eleven fixed spots, without it ever
hiding the pet or getting cluttered. Asked for on 1 December 2026.

## Rules (`Modules/TippyRewards`, `CampGeometry`)

- **Positions:** a placement is now item → `CampSpot`: a point on the camp's art-pixel grid (`CampPoint`, 0–128 each
  way) or, for string lights, a strand route (`.route("strand-pond" | "strand-back")`, spec 02 addendum).
- **Judged by what's drawn (`Footprint`, 3 December 2026):** a point is the middle of the decoration's drawn square
  (40 art pixels, a willow 48), and the art stands on a line below it (13 pixels down; a willow's mound 18). The
  rules check that, not just the middle: before, a plant whose middle was on the grass just above the pond stood
  with its feet in the water, and one near the bottom was cut off at the camp's edge or hidden under the signpost.
- **Where each kind may go:**
  - ground and light decorations stand on dry ground: the line they stand on is clear of the pond across their feet
    (10 pixels either side), just past the water's edge;
  - water decorations float in the pond, away from its edge;
  - strands hang on a route only.
- **Keep-clear zones:** no decoration's centre may be over the pets (the lead at its spot, or stepped left with a
  companion in front, spec 08), the nest, or the pet's speech bubble.
- **On screen:** everything drawn stays within the world's sides (the camp plus the 2 pixels either side), stands
  above the bottom 8 pixels (the signpost covers them on the smallest phones), and rises at most 4 pixels over the
  top edge, onto the treeline and clear of the HUD. The full-screen camp isn't clipped to its square, so a willow
  on the far bank shows its whole crown, and the arch between two has room to rise above it.
- **Old camps are fixed when they load:** the ledger repairs placements as it loads, so a decoration saved in the
  water or off the edge steps to the nearest place it may stand.
- **Nudging:** a point that breaks a rule moves to the nearest one that doesn't (searched ring by ring, so it's
  deterministic). Placing never fails just because she dropped something in the wrong place.
- **At most 12 out at once** (`CampGeometry.maxOut`): placing a 13th is refused (`campFull`); moving one that's out is
  always fine.
- **"Place it now"** puts a new decoration at the first free familiar spot for its kind (where the old fixed spots
  were), so it appears straight away for her to drag. String lights still wait for her to pick a route.
- **Saved format version 2.** A version 1 file's fixed spots become the same points (light-1 → (18, 23) and so on),
  nudged only if a spot now falls in a keep-clear zone. String lights saved in a light spot go back to storage.
  Backups decode through the same codec.

## Decorate mode

- Every decoration shows a dashed ring. **Drag it** anywhere; it lifts slightly while dragged and lands where it's
  dropped, nudged if needed. **Tap it** for Move it (then tap where) or Put away.
- **Tap bare ground** (`camp-ground`) for what from storage could go there (what fits within a short nudge of the
  tap), or the shop when nothing does.
- String lights' routes show as dashed lines with a button each (`camp-slot-strand-*`) once she owns them.
- **Depth:** lower in the camp is nearer, so it's drawn in front. The pond strand hangs in front of the water and
  behind the pet.
- **VoiceOver:** each decoration has Move up, down, left and right actions (6 art pixels) and its options on
  activate; the ground is a button for placing.
- Dock hints: "Drag the paper lantern wherever you like" after Place it now, "Tap where the sprout should go" while
  moving, "Drag things to move them, or tap the ground to add one" otherwise.

## Acceptance

- `CampTests`: placing, moving and storing; nudging out of the pond, the pets' zone and the edges; feet on the bank,
  not in the water (a decoration and a willow); nothing drawn past the edges; deterministic nudges; suggested spots;
  the limit of 12; refusals; the version 1 conversion; string lights.
- Scenarios: `buy-and-place` (placed for her, then Done), `decorate-move-store` (drag the sprout, put the seashell
  away, tap the ground to place the mushroom), `decorations-stay-out-of-the-pond` (the sprout dropped in the pond
  lands on the bank; the seashell dragged to the bottom stays above the signpost), `string-lights`.
