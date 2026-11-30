# Spec 08: A companion pet in the camp

**Goal:** both of her pets can be out in the camp at once, without crowding it. One leads (named on Home, in the
reflection, on the Wander); a second can come along as its **companion**, standing beside it.

**Asked for** on 30 November 2026. **Depends on:** `main` (specs 03, 06).

## Rules (`Modules/TippyWander`)

- `WanderState.companionPetID`: nil, or a pet other than `activePetID`. Repaired on load (an unknown pet or the lead
  itself becomes nil). Saved as an optional field, so earlier files load with no companion and need no new version.
- `setCompanion(petID:)` brings a pet along (replacing any other companion), or with nil sends it home. The lead
  can't be its own companion (`Problem.alreadyLead`).
- `setActive(petID:)` with the companion swaps the two, so both stay out.
- Hatching, the Wander and the nest are unchanged. The companion doesn't walk the Wander; the lead does.

## The camp

The pair has to read as two friends together, not two sprites competing for the middle:
- **The lead** steps a little left, from the pet spot (0.50, 0.70) to (0.44, 0.68), at its usual size (64 of the
  pond's 128 art pixels).
- **The companion** stands in front of it to the right, at (0.70, 0.76), smaller (48 art pixels), so it reads as
  nearer and secondary. It shows the same mood as the lead.
- The speech bubble moves with the lead. Decorations and their spots don't move.

Identifiers: `companion-view` on Home, labelled "Dot, out with Sprout".

## Pets screen

Each pet that isn't leading has **Choose** (make it the lead) and either **Bring along**
(`bring-pet-<id>-button`) or, for the companion, **Send home** (`send-home-pet-<id>-button`), with an "OUT TOO"
tag (`companion-pet-label`).

## Acceptance

- `CompanionTests` pass: bring along, send home, the lead can't be its own companion, choosing the companion swaps
  them, a bad companion is dropped on load, and it round-trips through the codec.
- The `bring-along` scenario shows Home with one pet, then both, then one again.
