# pr-media

Media the UI smoke workflow (`.github/workflows/ui-smoke.yml`) attaches to
pull request comments: one directory per pull request (`pr-<n>/`, one GIF
per scenario and `report.json`), replaced on every run. When a pull request
closes, only its report and feature-demo GIFs stay, for the 20 most recently
closed. `index.json` lists every report; the app's Smoke tests screen reads
it (spec 14). This branch is rewritten as a single commit each time, so it
holds no history. Do not base work on it.
