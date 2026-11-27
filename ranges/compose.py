#!/usr/bin/env python3
"""Compile restricted OCI/AWS exercise recipes into local team plans."""

import argparse
from decimal import Decimal, InvalidOperation
import json
from pathlib import Path
import re
import shutil
import sys
import tempfile

from ranges.run import ROOT, RangeError, catalog, digest, read_json, variant, write_json


FIELDS = {
    "schema_version", "title", "scenario_ids", "teams", "seed", "assistance",
    "planning_budget_usd", "ttl_hours", "mutation_scope",
}


def validate_recipe(recipe, entries=None):
    if not isinstance(recipe, dict) or set(recipe) != FIELDS:
        raise RangeError("Recipe fields must match ranges/recipe.schema.json; code and policy overrides are not accepted")
    if type(recipe["schema_version"]) is not int or recipe["schema_version"] != 1:
        raise RangeError("Unsupported recipe schema")
    title = recipe["title"]
    if not isinstance(title, str) or not 1 <= len(title.strip()) <= 120 or any(ord(c) < 32 for c in title):
        raise RangeError("Title must be 1–120 printable characters")
    if type(recipe["teams"]) is not int or not 1 <= recipe["teams"] <= 8:
        raise RangeError("Team count must be 1–8")
    if type(recipe["seed"]) is not int or not 0 <= recipe["seed"] <= 2**32 - 1:
        raise RangeError("Seed must be an unsigned 32-bit integer")
    if recipe["assistance"] not in ("guided", "minimal", "none"):
        raise RangeError("Assistance must be guided, minimal, or none")
    if recipe["mutation_scope"] != "catalog-and-briefing":
        raise RangeError("Only catalog selection and briefing variation are currently supported")
    ids = recipe["scenario_ids"]
    if (not isinstance(ids, list) or not 1 <= len(ids) <= 4
            or not all(isinstance(x, str) for x in ids) or len(set(ids)) != len(ids)):
        raise RangeError("Select 1–4 distinct scenario IDs")
    entries = catalog() if entries is None else entries
    by_id = {entry["id"]: entry for entry in entries}
    for scenario_id in ids:
        if scenario_id not in by_id:
            raise RangeError(f"Unknown scenario: {scenario_id}")
        if by_id[scenario_id]["cloud"] not in ("oci", "aws"):
            raise RangeError("This release supports OCI/AWS recipes; Azure is on hold and GCP is deferred")
    if isinstance(recipe["planning_budget_usd"], bool) or not isinstance(recipe["planning_budget_usd"], (int, float)):
        raise RangeError("Planning budget must be numeric")
    try:
        cents = Decimal(str(recipe["planning_budget_usd"])) * 100
        if (not cents.is_finite() or cents != cents.to_integral_value()
                or not recipe["teams"] * len(ids) <= cents <= 10000):
            raise RangeError("Budget must allocate at least one cent per planned run, with at most $100 total")
    except InvalidOperation as error:
        raise RangeError("Invalid budget") from error
    ttl = recipe["ttl_hours"]
    if type(ttl) is not int or not 1 <= ttl <= 24:
        raise RangeError("TTL must be an integer from 1 to 24 hours")
    return [by_id[scenario_id] for scenario_id in ids]


def compile_recipe(recipe, event_id, entries=None):
    if not re.fullmatch(r"[a-z][a-z0-9-]{2,23}", event_id):
        raise RangeError("Event ID must be 3–24 lowercase letters, digits, or hyphens")
    selected = validate_recipe(recipe, entries)
    # Canonical order preserves OCI-first presentation regardless of AI proposal order.
    selected = sorted(selected, key=lambda entry: (entry["cloud"] != "oci", entry["id"]))
    recipe_hash = digest(json.dumps(recipe, sort_keys=True).encode())
    allocations = recipe["teams"] * len(selected)
    base_cents, remainder = divmod(int(Decimal(str(recipe["planning_budget_usd"])) * 100), allocations)
    runs = []
    for team in range(1, recipe["teams"] + 1):
        for scenario in selected:
            index = len(runs)
            identity = f"{event_id}:{team}:{scenario['id']}:{recipe['seed']}"
            suffix = digest(identity.encode())
            run_id = f"{event_id}-t{team:02d}-{suffix[:8]}"
            seed = int(suffix[:8], 16)
            budget = (base_cents + (index < remainder)) / 100
            command = ["python3", "-m", "ranges.run", "prepare", scenario["id"],
                       "--run-id", run_id, "--seed", str(seed),
                       "--ttl-hours", str(recipe["ttl_hours"]), "--budget-usd", f"{budget:.2f}"]
            runs.append({"team": f"team-{team:02d}", "run_id": run_id,
                         "scenario_id": scenario["id"], "cloud": scenario["cloud"],
                         "briefing_variant": variant(seed), "assistance": recipe["assistance"],
                         "planning_budget_usd": budget, "prepare_argv": command})
    return {
        "schema_version": 1, "event_id": event_id, "recipe": recipe,
        "recipe_sha256": recipe_hash, "scenarios": selected, "runs": runs,
        "ready_for_live_ctf": False, "changes_infrastructure": False,
        "budget_enforced": False, "ttl_enforced": False,
        "flags_seeded": False, "ai_provider_connected": False,
        "blockers": [
            "Selected baselines require live scenario verification.",
            "Per-team cloud identity/access boundaries and flag seeding are not implemented by this compiler.",
            "Trusted grading, remediation, legitimate-use checks, and independent cleanup require rehearsal.",
        ],
    }


def save_plan(plan, root=ROOT):
    events = root / ".ranges/events"
    events.mkdir(parents=True, exist_ok=True)
    target = events / plan["event_id"]
    if target.exists():
        raise RangeError("Event already exists; use a new ID to preserve the original plan")
    staging = Path(tempfile.mkdtemp(prefix=".compose-", dir=events))
    staging.chmod(0o700)
    try:
        write_json(staging / "plan.json", plan)
        write_json(staging / "recipe.json", plan["recipe"])
        for run in plan["runs"]:
            team = staging / "briefings" / run["team"]
            team.mkdir(parents=True, exist_ok=True)
            entry = next(x for x in plan["scenarios"] if x["id"] == run["scenario_id"])
            text = (
                f"# {entry['title']}\n\n"
                f"Team: {run['team']} · run: {run['run_id']}\n\n"
                "**Planning preview — not a deployed or scored challenge.**\n\n"
                f"Organization: {run['briefing_variant']['organization']}\n\n"
                f"Outcome: {entry['outcome']}\n\n"
            )
            if run["assistance"] != "none":
                text += f"Objective: {entry['victory_condition']}\n\n"
            if run["assistance"] == "guided":
                text += f"Verification exercise: {entry['remediation_condition']}\n\n"
            text += "The facilitator must provide verified entry points and rules before play.\n"
            (team / (run["scenario_id"] + ".md")).write_text(text)
        staging.rename(target)
        return target
    except BaseException:
        shutil.rmtree(staging)
        raise


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["validate", "compile"])
    parser.add_argument("recipe", type=Path)
    parser.add_argument("--event-id", help="Required for compile; preserves the existing event if reused")
    args = parser.parse_args(argv)
    try:
        recipe = read_json(args.recipe)
        validate_recipe(recipe)
        if args.command == "validate":
            print(json.dumps({"valid": True, "ready_for_live_ctf": False}))
        else:
            if not args.event_id:
                raise RangeError("compile requires --event-id")
            plan = compile_recipe(recipe, args.event_id)
            target = save_plan(plan)
            print(json.dumps({"prepared": str(target), "planned_runs": len(plan["runs"]),
                              "deployed": False, "ready_for_live_ctf": False}, indent=2))
        return 0
    except (RangeError, OSError, ValueError, TypeError, KeyError) as error:
        print(f"recipe: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
