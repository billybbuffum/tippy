# Spec 12: Coins for noticing, never for drinking less

**Goal:** coins pay for honest logging and for mindful moments, never for how much or how little she drank. Asked
for on 2 December 2026, after the research report on moderation and non-judgmental approaches. Arbor also asked for
extra coins for longer answers.

## Why

The drink-free bonus (+3) and the weekly goal bonus (+15) paid for her self-reported drinking. That clashes with
spec 11 ("never shame drinking; reward noticing"):
- one extra drink could cost the week's 15 coins, an all-or-nothing loss tied to logging;
- paying for lower numbers rewards logging fewer drinks than she had, not drinking fewer;
- research on rewards finds paying for abstinence works only when abstinence is verified, which an app can't do.

The report: `reports/Mindful alcohol moderation research.md`, outside the repo.

## The rules (`EarningRules`, `AwardPolicy`)

| Award | Coins | When |
|---|---|---|
| `checkIn:<day>` | 5 | Each logged day, drinks or drink-free (unchanged) |
| `mindful:<day>` | 3 | A day she took a mindful moment: the day's reflection, or saying what she enjoyed about a drink |
| `mindfulLonger:<day>` | +2 | That day's longest answer is 40 characters or more (a sentence) |
| `mindfulLongest:<day>` | +3 | ...120 characters or more (a few sentences) |

- **Mindful moments pay once a day.** They pay once per day at the length of the day's longest answer, however many
  drinks she wrote about, so more drinks never mean more coins. A longer answer later the same day tops up the
  tiers it reaches.
- **The back-fill window is 7 days, as before.** A morning answer counts on the morning she gives it.
- **A drink day and a drink-free day earn the same.** `drinkFree:` and `weekGoal:` are no longer earned, but awards
  already in her ledger stay: coins are never taken back.
- **Drink-free days and weeks within the goal are still shown, warmly and neutrally.** The week meter and the
  recap's days still show them; they just don't pay.

## The app

- The weekly recap replaces "+15 for staying within your goal" with "N of them for your mindful moments"
  (`recap-mindful-coins-label`, from `RewardsLedger.mindfulCoins(in:)`).

## Tests

- `AwardPolicyTests`:
  - the amounts;
  - drinks never change the coins;
  - the back-fill window edges;
  - awards are never revoked (an old drink-free bonus included);
  - longer answers earn more (39 / 40 / 120 characters);
  - drink notes count once a day;
  - a longer answer later tops up;
  - changing the week start shows no recap twice.
- Scenarios:
  - `earn-coins`: a drink-free check-in is 5 coins;
  - `backfill-earns`: back-filling a day is 5 coins;
  - `mindful-coins` (new): log a drink and write a sentence about it, giving 10 coins;
  - `weekly-recap`: 33 coins, 3 of them for her mindful moments.
