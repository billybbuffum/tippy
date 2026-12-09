# Spec 14: Smoke tests in the app

**Goal:** someone with Tippy on their phone, a friend helping test it, can watch the UI smoke tests without a
GitHub account: every pull request's latest run, its feature demos playing, and what failed and why. Asked for on
9 December 2026 ("so my buddy can see the smoke tests"), inside the app rather than on a web page.

**Depends on:** the UI smoke workflow (`ui-smoke.yml`) and its pr-media branch.

## Published reports (CI)

- Each smoke run on a pull request writes `pr-<n>/report.json` beside its GIFs (`scripts/ui-smoke-report.py`): the
  pull request's number, title, state and head commit, when the run finished, its workflow run, and every
  scenario with its status, seconds, seed, whether it's a feature demo, its GIF (when one exists) and its failure.
- After every change to the branch, `scripts/ui-smoke-index.py` rebuilds `index.json`: one row per pull request,
  newest first.
- **When a pull request closes** (`ui-smoke-cleanup.yml`), its report stays, marked merged or closed, with only its
  feature demos' GIFs; the other GIFs go. The 20 most recently closed are kept; older ones are removed. A
  directory from before reports existed is removed whole, as before.
- The branch is still one commit, rewritten each time.

## Rules (`Modules/TippySmokeReports`)

A context of its own: none of her data, no dependency on any other context.

- **Format 1** (`SmokeReportCodec`): JSON with ISO 8601 instants. A newer format is refused ("update the app"),
  never half-read; anything that isn't a report is `unreadable`. Paths: `index.json`, `pr-<n>/report.json`, and a
  clip only as a plain file name beside its report (`clipPath(for:)`), never a path.
- **Never a false green:** an unknown status reads as failed; an unknown state as open; a run is green only when
  something ran and everything passed (`isGreen`).
- **A run** (`SmokeRun`) shows its feature demos first (`demos`), then the whole suite, what didn't pass on top
  (`suite`).
- **The index** (`SmokeIndex`) has one row per pull request, the latest run, newest first, then by number.

## The app

- **Port** `SmokeReportSource` (`data(at:)`, a path on the branch). **Adapter** `GitHubSmokeReportSource` reads
  `https://raw.githubusercontent.com/billybbuffum/tippy/pr-media/<path>`: a plain GET, no cookies, nothing of hers
  sent. **Demo** `CannedSmokeReportSource`: two sample runs (#31 merged and green, #32 open with a failure) and a
  tiny clip, so smoke tests never touch the network.
- **Model** `SmokeReportsModel`: the index and runs as last loaded, with a message when loading fails (offline,
  a newer format, unreadable). Nothing is saved.
- **Settings → About → Smoke tests** (`smoke-tests-button`) opens the screen (`smoke-tests-screen`), which loads
  the index each time it opens and on pull to refresh: each pull request's number, state, title, "42 of 43 passed,
  1 failed" and when (`smoke-run-<n>-row`, value `green` or `failing`).
- **A run** (`smoke-run-screen`): its title, state, commit and summary (`smoke-run-summary-label`); "Feature demo"
  with each demo's recording playing (`smoke-clip-<scenario>`); "Every scenario", failures first with why
  (`smoke-scenario-<scenario>-failure`); tapping a scenario with a recording shows it
  (`smoke-scenario-<scenario>-row`); "Logs on GitHub".
- **Recordings** are GIFs, played in a loop with their own timing, decoded a frame at a time (ImageIO); the first
  frame only under Reduce Motion and in demo mode.
- **Privacy:** the one screen that goes online, only when she opens it, only to read public files.

## Acceptance

- `SmokeReportTests`: decoding a run, demos first and failures first, clip paths never leave the report's folder,
  unknown values never pass, a newer format and garbage refused, the index newest first once per pull request, an
  empty index, and a round trip.
- Scripts tried on sample data: a report from `results.json`, the index, archiving a merged pull request to its demo
  GIFs, removing an old directory without a report.
- Scenario `smoke-tests` (seed `default`, canned reports): the list, the failing run with why and its recording,
  the green run with its demo, back and done.
