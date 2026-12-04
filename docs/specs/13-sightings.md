# Spec 13: Sightings and the field journal

**Goal:** the quiet stretches of the Wander get something to do. Small creatures hide in the grass beside a few
of the steps between landmarks, and once the pet has walked past one it peeks out, waiting for her to spot it.
Tapping it adds it to her **field journal**. It's about noticing, like the rest of the app's rewards, and it's
discovered, never told: nothing explains the rustling grass.

**Asked for** on 4 December 2026: "on the non-scenic sections of the Wander it would be fun to do some kind of
activity". The field journal was the pick: calm, quick, a collection to fill, and cheap in art. Gathering things
to make camp decorations from may come later.

**Depends on:** `main` (specs 03, 06, 07). **Art:** drawn in code for now (`SightingArt`); spec 05 can replace it.

## Rules (`Modules/TippyWander`, `Sightings.swift`)

- **Sightings** (`Trail.sightings`): twelve, two in each area, each on a quiet main-trail step: no landmark there,
  and not on a fork or the steps either side of one. Stable IDs (`spot-<area>-<creature>`), never a landmark's.

  | Step | ID | Name |
  |---|---|---|
  | 3 | `spot-shore-frog` | A frog in the shallows |
  | 5 | `spot-shore-snail` | A snail on a wet stone |
  | 7 | `spot-reeds-duckling` | A duckling in the reeds |
  | 9 | `spot-reeds-wren` | A wren on a reed stem |
  | 15 | `spot-willow-ladybird` | A ladybird on a willow leaf |
  | 23 | `spot-willow-squirrel` | A squirrel with an acorn |
  | 27 | `spot-woods-beetle` | A beetle on the bark |
  | 37 | `spot-woods-mouse` | A wood mouse under a fern |
  | 43 | `spot-glade-rabbit` | A rabbit in the clover |
  | 47 | `spot-glade-butterfly` | A butterfly on a toadstool |
  | 55 | `spot-meadow-bee` | A bee in the clover |
  | 58 | `spot-meadow-lark` | A lark in the long grass |

  Each has a one-line note about the creature and its place, never about drinking. A step before an area's first
  landmark belongs to that area.
- **Hidden** (`hiddenSightings`): a sighting waits once the pet has reached its step on the main trail
  (`walk.mainStep`), and stays until she spots it, however long ago that was. Side-path steps don't move the main
  trail on, so they reveal none.
- **Spotting** (`spot(_:today:)`): only a sighting the pet has passed (`sightingNotReached`, `unknownSighting`).
  It records the day (`spotted`), once; spotting it again changes nothing. It never touches the walk, finds, eggs
  or coins: the field journal is its own reward.
- **Field journal** (`fieldJournal`): what she has spotted, in trail order.
- **Saved** with the Wander (`spotted`: sighting ID → day), in backups too. A file without it has an empty
  journal; an unknown ID is dropped on load.

## The map

- Beside each passed sighting's step, on the side away from the area's side path, the creature's top peeks out of
  a tuft of grass (`sighting-<id>`, value `hidden`), which shivers every few seconds when motion is allowed. During
  the replay it appears once the pet reaches its step.
- Tapping it spots it: the grass parts, the creature stays out in the open (value `spotted`) and a card says what
  it was (`sighting-card`: "Spotted!", its name, its note, "Added to your field journal"). Tapping a spotted one
  shows its card again. A tap during the replay only skips the replay.
- Once she has spotted something, a "Field journal · n" button (`field-journal-button`) opens the journal.

## The field journal

A pixel screen (`field-journal-screen`): "n things spotted along the Wander", then each area with something
spotted, each entry with its creature, name, note and the day she spotted it (`field-journal-entry-<id>`). Only
what she has found is listed, so what's still out there stays hers to discover.

## Acceptance

- `SightingTests`: twelve on quiet steps, two to an area, clear of forks; none mention drinks; hidden once passed;
  spotting once, in trail order; not before the pet passes; side paths reveal none; spotting changes nothing else;
  saved, unknown IDs dropped, and an older file has an empty journal.
- Seed `wander-mid` and scenario `spot-a-sighting`: the wren peeks out at step 9, nothing ahead does; tapping it
  shows its card; the field journal lists it.
