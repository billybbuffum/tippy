#!/usr/bin/env python3
"""Writes the report the app's Smoke tests screen reads (spec 14), from one
UI smoke run: pr-<n>/report.json on the pr-media branch, beside the GIFs.
The format is TippySmokeReports' (SmokeReportCodec, format 1); keep the two
in step. scripts/ui-smoke-publish.sh lists every report in index.json.

  ui-smoke-report.py --results results.json --demos demos.json --pr 31 \\
      --title "..." --sha <sha> --run-url <url> --out gifs/report.json

The title comes in through an argument, never through the shell, so any
text in it is just text. Clips are named only when the GIF exists.
"""
import argparse
import datetime
import json
import os
import re
import sys

FORMAT = 1
SAFE_NAME = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,199}$")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--results", required=True)
    p.add_argument("--demos", required=True)
    p.add_argument("--pr", type=int, required=True)
    p.add_argument("--title", default="")
    p.add_argument("--state", default="open", choices=["open", "merged", "closed"])
    p.add_argument("--sha", default="")
    p.add_argument("--run-url", default="")
    p.add_argument("--clips", help="directory holding <scenario>.gif; defaults to the results file's clips/")
    p.add_argument("--finished-at", help="ISO 8601; defaults to now")
    p.add_argument("--out", required=True)
    args = p.parse_args()

    with open(args.results, encoding="utf-8") as f:
        results = json.load(f)
    try:
        with open(args.demos, encoding="utf-8") as f:
            demos = set(json.load(f).get("demos", []))
    except (OSError, ValueError):
        demos = set()
    clips = args.clips or os.path.join(os.path.dirname(os.path.abspath(args.results)), "clips")

    scenarios = []
    for entry in results.get("scenarios", []):
        name = entry.get("scenario", "")
        if not SAFE_NAME.match(name):
            continue
        duration = entry.get("duration")
        clip = f"{name}.gif"
        failure = entry.get("failure")
        scenarios.append({
            "name": name,
            "status": entry.get("status", "failed"),
            "seconds": round(duration) if isinstance(duration, (int, float)) and duration > 0 else None,
            "seed": entry.get("seed"),
            "demo": name in demos,
            "clip": clip if os.path.isfile(os.path.join(clips, clip)) else None,
            "failure": " ".join(failure.split())[:600] if failure else None,
        })
    scenarios.sort(key=lambda s: s["name"])

    finished = args.finished_at or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    report = {
        "format": FORMAT,
        "pr": args.pr,
        "title": args.title.strip() or f"Pull request {args.pr}",
        "state": args.state,
        "sha": args.sha,
        "finishedAt": finished,
        "runURL": args.run_url or None,
        "passed": sum(1 for s in scenarios if s["status"] == "passed"),
        "total": len(scenarios),
        "scenarios": [{k: v for k, v in s.items() if v is not None} for s in scenarios],
    }
    if report["runURL"] is None:
        del report["runURL"]
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2, sort_keys=True)
    print(f"report: #{args.pr}, {report['passed']} of {report['total']} passed, "
          f"{sum(1 for s in scenarios if s['demo'])} demos")
    return 0


if __name__ == "__main__":
    sys.exit(main())
