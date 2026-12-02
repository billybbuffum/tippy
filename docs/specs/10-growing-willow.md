# Spec 10: A willow that grows

**Goal:** the willow is bought as a seed and grows into the willow arch as she waters it, once a day, over about two
weeks. Asked for on 2 December 2026, with these choices: she taps to water, once a day; about two weeks to full
grown; the price stays 150 coins.

## Rules (`Modules/TippyRewards`, `Growth.swift`)

- **Growing items:** `CampCatalog.growing` (today just `willow-arch`, now named "Willow").
- **Stages** (`GrowthStage`), by waterings: seed (0), sprout (2), sapling (5), young willow (8), willow arch (12).
- **Watering** (`RewardsLedger.water(_:on:)`): only a growing item she owns that's out in the camp, at most once a day,
  and not once it's full grown (`doesNotGrow`, `notOwned`, `notPlaced`, `alreadyWatered`, `fullyGrown`). Missed days
  only pause it: it never wilts or goes back a stage.
- **Kept with the camp** (`growth`, item → `PlantGrowth`: waterings and the last day watered), in backups too.
  Putting it away keeps its growth.
- **Already bought:** a file from before growing (no `growth` key) marks any willow she owned as full grown, so
  nobody's arch turns back into a seed.

## The camp

- Each stage is drawn smaller than the arch (40 %, 50 %, 66 %, 84 %, then full size), from its own art when spec 05
  delivers it (`Camp/willow-seed.png`, `-sprout`, `-sapling`, `-young`), else a little pixel plant drawn in code. The
  full willow is the existing `Camp/willow-arch` sprite.
- **Thirsty:** while it wants water today, a watering can floats beside it (`water-<item>-button`). Tapping it waters
  it, and a note says how it's coming along ("Watered! 2 more days of water until it grows", "The willow grew into
  a sapling!", "The willow is fully grown: a willow arch!") (`care-note`, also announced to VoiceOver).
- VoiceOver reads the willow's stage and how close the next one is ("Sapling, 3 waterings to the next stage").
- The shop card says "Grows from a seed with daily water".

## Acceptance

- `GrowthTests`: thresholds, once a day, pausing, full grown stops, only placed and owned, growth kept when put away
  and saved, and an earlier willow already full grown.
- Seed `growing-willow` and scenario `water-willow`: water the thirsty sprout, it becomes a sapling, and the can goes
  until tomorrow.
