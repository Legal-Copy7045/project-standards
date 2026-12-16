#!/usr/bin/env python3
"""Checks the Dependabot auto-merge trust conditions (Aikido "Dependabot confusion" finding).

Both the reusable workflow and the template caller must require ALL of these, joined only with `&&`:
  actor == dependabot[bot], event == pull_request, head repository == this repository, head branch dependabot/...
The conditions are also evaluated against a genuine Dependabot run and against spoofed runs, each of which must be
refused. The reusable step must confirm the PR's author through the API before merging.
"""
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
REQUIRED = [
    "github.event.workflow_run.actor.login == 'dependabot[bot]'",
    "github.event.workflow_run.event == 'pull_request'",
    "github.event.workflow_run.head_repository.full_name == github.repository",
    "startsWith(github.event.workflow_run.head_branch, 'dependabot/')",
]
REPO = "Legal-Copy7045/example"
GENUINE = {"event_name": "workflow_run", "repository": REPO, "event": {"workflow_run": {
    "actor": {"login": "dependabot[bot]"}, "event": "pull_request", "conclusion": "success",
    "head_repository": {"full_name": REPO}, "head_branch": "dependabot/pip/requests-2.32.4"}}}


def get(ctx: dict, dotted: str):
    cur = ctx
    for part in dotted.split("."):
        cur = cur.get(part) if isinstance(cur, dict) else None
    return cur


def value(ctx: dict, expr: str):
    expr = expr.strip()
    m = re.fullmatch(r"'([^']*)'", expr)
    if m:
        return m.group(1)
    assert expr.startswith("github."), f"unexpected operand {expr!r}"
    return get(ctx, expr[len("github."):])


def evaluate(cond: str, ctx: dict) -> bool:
    """A conjunction of `a == b` and `startsWith(a, b)` clauses (all the workflows may use)."""
    if "||" in cond or " or " in cond.lower() or "!" in cond.replace("!=", ""):
        return False  # only plain conjunctions are allowed (reported separately)
    ok = True
    for clause in (c.strip() for c in cond.split("&&")):
        m = re.fullmatch(r"startsWith\((.+),\s*(.+)\)", clause)
        if m:
            ok &= str(value(ctx, m.group(1)) or "").startswith(value(ctx, m.group(2)))
            continue
        left, op, right = re.fullmatch(r"(.+?)\s*(==|!=)\s*(.+)", clause).groups()
        same = value(ctx, left) == value(ctx, right)
        ok &= same if op == "==" else not same
    return ok


def spoof(path: str, new) -> dict:
    import copy
    ctx = copy.deepcopy(GENUINE)
    keys = path.split(".")
    cur = ctx
    for k in keys[:-1]:
        cur = cur[k]
    cur[keys[-1]] = new
    return ctx


def job_if(path: Path) -> str:
    wf = yaml.safe_load(path.read_text())
    (job,) = wf["jobs"].values()
    return " ".join(str(job["if"]).split())


failures = []
for path in (ROOT / ".github/workflows/dependabot-automerge.yml",
             ROOT / "templates/.github/workflows/dependabot-automerge.yml"):
    cond = job_if(path)
    name = path.relative_to(ROOT)
    for req in REQUIRED:
        if req not in cond:
            failures.append(f"{name}: missing condition {req}")
    if "||" in cond:
        failures.append(f"{name}: the condition must not contain ||")
    if not evaluate(cond, GENUINE):
        failures.append(f"{name}: a genuine Dependabot run is refused")
    attacks = {
        "a fork's run (head repository differs)": spoof("event.workflow_run.head_repository.full_name", "attacker/example"),
        "a push run": spoof("event.workflow_run.event", "push"),
        "a workflow_dispatch run": spoof("event.workflow_run.event", "workflow_dispatch"),
        "a branch outside dependabot/": spoof("event.workflow_run.head_branch", "feature/dependabot-lookalike"),
        "another actor": spoof("event.workflow_run.actor.login", "someone"),
        "an actor that only looks like Dependabot": spoof("event.workflow_run.actor.login", "dependabot"),
        "no head repository": spoof("event.workflow_run.head_repository", None),
    }
    for what, ctx in attacks.items():
        if evaluate(cond, ctx):
            failures.append(f"{name}: {what} is accepted")
    # Each required condition on its own must matter: drop it and a matching spoof gets through.
    for req, ctx in zip(REQUIRED, [attacks["another actor"], attacks["a push run"],
                                   attacks["a fork's run (head repository differs)"],
                                   attacks["a branch outside dependabot/"]]):
        weakened = " && ".join(c for c in (x.strip() for x in cond.split("&&")) if c != req)
        if not evaluate(weakened, ctx):
            failures.append(f"{name}: the test can't show that '{req}' is needed")

step = (ROOT / ".github/workflows/dependabot-automerge.yml").read_text()
for needle, why in [
    ('select(.user.login == \\"dependabot[bot]\\")', "the PR list must keep only PRs authored by dependabot[bot]"),
    ('select(.head.repo.full_name == \\"$REPO\\")', "the PR must come from this repository"),
    ('select(.head.sha == \\"$SHA\\")', "the PR must be at the commit CI tested"),
    ('--jq .user.login)"', "the PR's author must be looked up through the API before merging"),
    ('[ "$author" = "dependabot[bot]" ]', "the merge must stop unless the author is dependabot[bot]"),
    ('-f sha="$SHA"', "the merge must be bound to the tested commit"),
]:
    if needle not in step:
        failures.append(f"reusable step: {why}")
if re.search(r"\bgh pr\b", step):
    failures.append("reusable step: use gh api (REST), not gh pr")

for f in failures:
    print("FAIL", f)
print("automerge conditions ok" if not failures else f"{len(failures)} failure(s)")
sys.exit(1 if failures else 0)
