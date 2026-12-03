# Spec 10: A willow that grows

**Goal:** a willow is bought as a seed and grows into a full willow tree as she waters it, once a day, over about two
weeks. Two grown willows planted close side by side **arch together**, which she discovers: they lean towards
each other when they're big enough, and nothing tells her. Asked for on 2 December 2026, with these
choices: she taps to water, once a day; about two weeks to full grown; up to three willows, 150 coins each (the
single "willow arch" sprite looked odd, so a willow is now one tree and the arch is something two of them grow).

## Rules (`Modules/TippyRewards`, `Growth.swift`)

- **Willows:** three catalog items named "Willow" (`willow-arch`, kept from the old arch so earlier purchases stay
  valid, then `willow-2`, `willow-3`), 150 coins each, sold as one shop card (`CampCatalog.groups`, `shopCards`)
  whose button buys the next one ("Buy another", "You have 1 of 3", "All 3 owned"). All three grow
  (`CampCatalog.growing`).
- **Stages** (`GrowthStage`), by waterings: seed (0), sprout (2), sapling (5), young willow (8), willow (12).
- **Arches** (`RewardsLedger.willowArches`): two fully grown willows whose points are 40 to 64 art pixels apart side
  to side (a gap between their crowns for the arch to rise over) and at most 12 up and down arch together. Each willow is in at most one arch, closest pairs first. Moving
  one away parts them; nothing is stored.
- **Reaching** (`RewardsLedger.willowLeans`, 3 December 2026): the arch is **discovered, never told**. Willows big
  enough to reach (young or grown) that stand side by side within reach of another (40 to 100 art pixels apart side
  to side, at most 24 up and down) and aren't arched yet lean towards the nearest such willow (`WillowLean`). A
  young pair close enough leans in and arches once both are grown; a grown pair a little too far apart leans in
  until she moves them closer. Arched willows stand straight.
- **Watering** (`RewardsLedger.water(_:on:)`): only a growing item she owns that's out in the camp, at most once a day,
  and not once it's full grown (`doesNotGrow`, `notOwned`, `notPlaced`, `alreadyWatered`, `fullyGrown`). Missed days
  only pause it: it never wilts or goes back a stage.
- **Kept with the camp** (`growth`, item → `PlantGrowth`: waterings and the last day watered), in backups too.
  Putting it away keeps its growth.
- **Already bought:** a file from before growing (no `growth` key) marks any willow she owned as full grown, so
  nobody's arch turns back into a seed.

## The camp

- Each stage is drawn smaller than the full tree (40 %, 50 %, 66 %, 84 %, then full size), from its own art when
  spec 05 delivers it (`Camp/willow-seed.png`, `-sprout`, `-sapling`, `-young`, `-full`), else a pixel plant drawn
  in code, up to a single willow with a wide crown and long hanging strands.
- **An arch** (`camp-arch-<left>-<right>`) is a bridge of leaves grown from the top of one crown to the other, rising
  over the gap, thick where it leaves the crowns, with strands hanging from it (`WillowArchCanopy`), drawn at the nearer tree's depth.
- **Thirsty:** while it wants water today, a watering can floats beside it (`water-<item>-button`). Tapping it waters
  it, and a note says how it's coming along ("Watered! 2 more days of water until it grows", "The willow grew into
  a sapling!", "The willow is fully grown!", or "…fully grown, and it's arched with the willow beside it!" when an
  arch has just formed) (`care-note`, also announced to VoiceOver). Nothing says an arch could form.
- **Leaning:** a reaching willow is drawn leaning from the foot of its trunk towards the other (every row above
  the soil shifted sideways, up to 2 of its 32 cells at the crown), reaching a cell further and back every 0.9 s
  when motion is allowed. Stage art from spec 05 doesn't lean yet.
- VoiceOver reads the willow's stage and how close the next one is ("Sapling, 3 waterings to the next stage"), and
  what a sighted player sees when it leans ("Willow, leaning towards the willow on the left").
- The shop card says only "Grows from a seed with daily water." What two grown willows do is hers to find.

## Acceptance

- `GrowthTests`: thresholds, once a day, pausing, full grown stops, only placed and owned, growth kept when put away
  and saved, and an earlier willow already full grown.
- `GrowthTests` also: up to three willows at 150 each; two grown willows side by side arch; none when too far, too
  close, not side by side, or not both grown; three in a row make one arch, closest first; grown willows too far
  to arch lean together; young ones close enough lean in, then arch and stand straight; no lean when small, far or
  not side by side.
- Seed `growing-willow` and scenario `water-willow`: water the thirsty sprout, it becomes a sapling, and the can goes
  until tomorrow.
- Seed `willow-pair` and scenario `willow-arch`: two grown willows arch; dragging one away parts them.
- Seed `willows-apart` and scenario `willows-reach`: two grown willows too far apart lean together; dragged closer,
  they arch.
