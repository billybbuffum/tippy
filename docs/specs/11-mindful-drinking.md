# Spec 11: Mindful drinking, never shame

**Goal:** logging a drink is met warmly, and the app encourages noticing rather than cutting. Asked for on 2 December
2026, after Arbor logged a second drink one evening and the pet went to bed and its status turned "concerned". That
was shaming, the opposite of what Tippy is for. There's nothing wrong with two drinks in a night.

This is now a repo rule (CLAUDE.md): **never shame drinking; only encourage mindful drinking.**

## The rule, in practice

- Logging a drink, or how much she drinks, never makes the pet sad, sleepy, worried or less happy, never lowers a
  status, and never draws judging copy ("too many", "could have skipped", "a drink-free day would help").
- What the app rewards is noticing: pausing to reflect, or saying what she enjoyed about a drink.
- The weekly numbers stay neutral (the meter turns gold past the goal, never red), separate from the pet.

## What changed

### The pet's mood (`TippyModeration`)

- `PetMood` is now `thriving`, `happy`, `waiting`. `okay` and `concerned` are gone, and with them the sleepy pose
  after drinks.
- `MoodPolicy.mood(checkedInToday:mindfulToday:reminderTimePassed:)` never looks at drinks:
  - **thriving** once she's taken a mindful moment today (`Journal.tookMindfulMoment(on:)`: the day's reflection,
    or saying what she enjoyed about a drink);
  - **waiting** when today isn't logged after her reminder time (curious, never sad);
  - otherwise **happy** to see her.
- The pace calculation is gone: nothing used it but the old mood.
- Captions: "Sprout is glowing. Thanks for taking a moment." / "Sprout is happy to see you." /
  "Sprout is wondering how today went."
- The weekly recap's pet is always thriving, whatever the week's total.

### A mindful moment with each drink

- After she logs a drink, the sheet turns into the moment (`DrinkMomentView`, `drink-moment-sheet`). The pet says
  "Enjoy your wine! What are you enjoying about it?" (for an earlier day: "Tuesday: what did you enjoy about that
  wine?").
- She can tap ideas, which add to her answer and come out again on a second tap (`drink-moment-idea-<n>`: The
  taste, The company, Winding down, Celebrating, The moment), or write her own words
  (`drink-moment-answer-field`). Then:
  - **Save** (`drink-moment-save-button`), the big button under her answer:
    `Journal.noteEnjoyment(of:answer:at:today:)`;
  - **Ask later** (`drink-moment-later-button`, top right, only for a drink logged today):
    `askInTheMorning(about:today:)`. It sits up there, away from Save, so a thumb that has just picked an idea
    doesn't put the question off by mistake;
  - **Not now** (`drink-moment-skip-button`, top left): nothing is kept, and nothing is asked again.
- "No right or wrong answers, just noticing. It stays on this phone."
- This replaces the day's reflection after logging a drink. Drink-free days still get the day's reflection.
- A `DrinkNote` (per drink, in `Journal.drinkNotes`, saved under `drinkNotes`) holds either her answer (with the
  day she gave it) or the day she asked to wait. It goes with its drink when the drink is deleted or the day
  cleared.

### The morning after

- `Journal.morningQuestions(today:hour:)` lists the drinks she saved a question about. A question is due from 5 am
  the day after (`morningHour`), and for three days (`morningQuestionDays`). After that it lapses quietly: no
  backlog, no nagging.
- On Home, a card (`morning-question-card`) says "You saved a little question for this morning." with:
  - **Answer** (`morning-question-answer-button`): opens the moment, asking "Morning! What did you enjoy about your
    wine last night?", with **Let it go** (`drink-moment-let-go-button`) in place of "Ask later";
  - **Let it go** (`morning-question-let-go-button`).
- An answer given in the morning counts as that morning's mindful moment.

### Elsewhere

- History shows "Enjoyed: the company" under a drink she said something about (`history-enjoyed-label`).
- The Wander: a mindful moment earns the day's reflection step, as a reflection does, so drink days keep the step
  they used to get from the reflection after logging (`StepPolicy`).
- Reflection prompts: "Was there a drink you could have skipped?" is retired (old answers still show), replaced by
  "What did you savour most today?".
- Onboarding: "keep you company while you drink mindfully", and "weekly goal" rather than "weekly limit".

## Tests

- `MoodPolicyTests`: happy to see her, thriving after a mindful moment, waiting only after the reminder without a
  check-in, and no mood below happy.
- `DrinkNoteTests`: noting is a mindful moment; empty answers and unknown drinks are refused; morning questions are
  due from 5 am the day after and lapse after three days; answering in the morning counts that morning; letting go;
  notes go with their drink and are saved; the retired prompt still reads.
- `WanderStateTests.testNotingADrinkAddsTheReflectionStep`.
- Seeds: `evening-drink` (a full week and one beer tonight, past the pace that once sent the pet to bed) and
  `morning-question` (a wine last night, saved for the morning).
- Scenarios:
  - `second-drink`: the pet stays happy, asks, and glows after "The company";
  - `morning-question`: answered in the morning;
  - `log-drink` now saves its moment for the morning.

## Coins

Spec 12 follows this one: coins pay for logging and mindful moments (more for longer answers), with no drink-free or
goal bonus.

## Art

The `concerned` and `okay` poses (spec 05) are no longer used. Don't draw new ones. If a sleepy pose is ever wanted,
it's for bedtime, never for drinks.
