#!/usr/bin/env python3
"""Keeps the pr-media branch's index of smoke runs (spec 14), run by
scripts/ui-smoke-publish.sh inside a checkout of the branch after each
change:

  ui-smoke-index.py <branch dir> [--archive pr-<n> --state merged|closed] [--keep-closed 20]

--archive marks a closed pull request's report merged or closed and drops
every GIF but its feature demos', so what it was about stays watchable from
the app. A directory from before reports existed is removed whole, as
before. Closed pull requests past the newest --keep-closed are removed.
Then index.json lists every report: one row per pull request, newest first
(TippySmokeReports' SmokeIndex, format 1).
"""
import argparse
import datetime
import json
import os
import re
import shutil
import sys

FORMAT = 1
PR_DIR = re.compile(r"^pr-(\d+)$")


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            report = json.load(f)
        return report if isinstance(report, dict) and isinstance(report.get("pr"), int) else None
    except (OSError, ValueError):
        return None


def save(path, value):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(value, f, indent=2, sort_keys=True)


def archive(root, name, state):
    directory = os.path.join(root, name)
    if not os.path.isdir(directory):
        return
    report_path = os.path.join(directory, "report.json")
    report = load(report_path)
    if report is None:
        shutil.rmtree(directory)
        print(f"removed {name} (no report)")
        return
    kept = set()
    for scenario in report.get("scenarios", []):
        if scenario.get("demo") and scenario.get("clip"):
            kept.add(scenario["clip"])
        else:
            scenario.pop("clip", None)
    for file in os.listdir(directory):
        if file != "report.json" and file not in kept:
            os.remove(os.path.join(directory, file))
    report["state"] = state
    save(report_path, report)
    print(f"archived {name} as {state}, keeping {len(kept)} demo clip(s)")


def reports(root):
    found = []
    for name in os.listdir(root):
        match = PR_DIR.match(name)
        if match and os.path.isdir(os.path.join(root, name)):
            report = load(os.path.join(root, name, "report.json"))
            if report is not None and report["pr"] == int(match.group(1)):
                found.append((name, report))
    return found


def prune(root, keep):
    closed = sorted(
        ((name, report) for name, report in reports(root) if report.get("state") in ("merged", "closed")),
        key=lambda item: item[1]["pr"],
        reverse=True,
    )
    for name, _ in closed[keep:]:
        shutil.rmtree(os.path.join(root, name))
        print(f"pruned {name}")


def write_index(root):
    runs = []
    for _, report in reports(root):
        runs.append({
            "pr": report["pr"],
            "title": report.get("title", ""),
            "state": report.get("state", "open"),
            "sha": report.get("sha", ""),
            "finishedAt": report.get("finishedAt"),
            "passed": report.get("passed", 0),
            "total": report.get("total", 0),
            "demos": [s["name"] for s in report.get("scenarios", []) if s.get("demo")],
        })
    runs = [run for run in runs if run["finishedAt"]]
    runs.sort(key=lambda run: (run["finishedAt"], run["pr"]), reverse=True)
    save(os.path.join(root, "index.json"), {
        "format": FORMAT,
        "updatedAt": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "runs": runs,
    })
    print(f"index.json: {len(runs)} run(s)")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("root")
    p.add_argument("--archive")
    p.add_argument("--state", choices=["merged", "closed"], default="closed")
    p.add_argument("--keep-closed", type=int, default=20)
    args = p.parse_args()
    if args.archive:
        if not PR_DIR.match(args.archive):
            print(f"error: bad name {args.archive}", file=sys.stderr)
            return 1
        archive(args.root, args.archive, args.state)
    prune(args.root, args.keep_closed)
    write_index(args.root)
    return 0


if __name__ == "__main__":
    sys.exit(main())
