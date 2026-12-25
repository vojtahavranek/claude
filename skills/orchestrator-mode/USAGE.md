# Orchestrator Mode — Usage

```
"orchestrator mode"                    # the session becomes the orchestrator
"deliver feature: <what you want>"     # the same, starting with this feature
"autonomous orchestrator mode"         # every run of the session autonomous (below)
"deliver feature autonomously: <what>" # this one run autonomous
"exit orchestrator mode"               # back to a normal session
```

Start it in the project's folder or name the project; otherwise it asks which one first.

The mode lasts for the session. Once, at the start, the orchestrator reads the project,
collects its checks, the runtime versions it supports and the rules of your machine, and
runs the full suite on the default branch as a baseline. Then, for every feature you
bring:

1. **Brief** — a subagent reads the code and sends back a one-page summary; then the
   orchestrator asks you everything in one round (behaviour, edge cases, out of scope,
   acceptance criteria).
2. **Gate 1** — you approve the run sheet: the brief, the risk tier, the shape of the
   run, the model and effort of each agent, an estimate with the cheaper option, branch, checks,
   delivery. This is the only approval; in an autonomous full run it comes after the
   reviewed plan.
3. **The run**, in one of two shapes:
   - **lean** (two agents) — a developer builds from the brief, tests first; a reviewer
     checks the brief and the code together and proves its findings by running them;
     the orchestrator rules on the findings.
   - **full** (six agents), for risky changes and important features — a plan wave (planner, plan reviewer, a judge of the
     review), then an implementation wave (developer, code reviewer, a judge of the
     review).

   Either way the run's file is `<project>/.claude/task/<name>.md`: the run sheet, the
   brief, the orchestrator's rulings, and the steps (the plan, in a full run). Reviews,
   verdicts and lists to fix are files in the run's scratch folder, passed between
   agents by path.
4. **Deliver** — the full suite on the final commit on every supported runtime version,
   push, PR, CI, a summary. In a supervised run you merge, unless the run sheet gives the
   merge to the orchestrator; an autonomous run the orchestrator merges.

**Two autonomies**, named on every run sheet; change it for one run at Gate 1:

| | supervised (the default) | autonomous |
|---|---|---|
| Ends at | an open PR; you merge | a merged PR |
| Gate 1 of a full run | after the brief | after the reviewed plan, with every decision the plan left open |
| A decision that is yours, mid-run | it stops and asks | it takes its recommendation and lists it under "Decided for you", with how to undo it |
| A real blocker | it stops and asks | it parks that run (a draft PR when the checks are green, never a merge), tells you, and goes on with the others |

Before a project's first autonomous run it asks you two things, once: whether it may
merge when a merge deploys (every run, every run except `risky` ones, or none), and
whether it may bypass a required review on its own PRs where your account can. After a
merge that deploys it verifies the deploy; a failed one stops all further merges in that
project and comes to you.

**Tiers** set the default shape and guide the level of each agent. A level is a kind of
work; `~/.claude/models.md` says which model and effort it means today, and why. When new
models come out, that file is the only one to edit. The usual levels:

| Tier | Shape | Planner | Developer | Reviewers | Judge |
|------|-------|------|------|------|------|
| `light` (docs, copy, isolated UI) | lean | `standard` | `small` | `small` | none |
| `normal` (a feature with logic) | lean; full when important | `deep` | `standard` | `standard` | `standard` |
| `risky` (data, auth, money, install, deploy) | full | `deep` | `standard` to `deep` | `deep` | `deep` |

The orchestrator goes lower for mechanical work and a settled design, and higher for an
open design or tangled code, and the run sheet shows the model and effort it picked. The
`second opinion` level, a different model, is used for the last fix round before a run
parks and, when you agree to it, as an extra reviewer of a decision that is hard to
reverse. A reviewer is always a fresh agent on a level no lower than its author's.

A lean run has a developer and a reviewer, and no judge. A `normal` feature runs full when
it is important: you call it important, its design is still open after the brief, other
work will build on it, or it is likely to need more than about 8 steps. Overrule the tier,
the shape or any single model or effort at Gate 1.

A supervised run only stops mid-run for real blockers: a decision that is yours and the
brief left open, a Critical finding or red checks that survive the fix rounds, an action
the permission system refused, or anything destructive beyond opening the PR. An
autonomous run decides the first and parks on the rest.

**While a run is in flight** you can already agree the next feature's brief; features in
flight together each get their own worktree, and two that touch the same files land one
after the other. Ask for "status" to see the ledger of runs.

**What you get at the end**: the PR, what you will see in the product, how each
acceptance criterion was verified, the decisions the orchestrator took for you along
the way, and what no test could prove.

**Small asks**: questions the orchestrator answers itself; a change with no judgement in
it (a typo, a dictated rename) gets one developer agent and no waves.

**Resume**: start the mode again. Each run's brief, run sheet and rulings are saved at
the head of its plan file, and a run marked `[~]` in TASKS.md is picked up where it
stopped. A parked run is marked `[-]`: the orchestrator shows you its open point and
resumes on your answer.

**A red baseline**: you choose between fixing it first and working on top of it; on top,
the failing tests are carried as known failures in every run.

**What it keeps on disk**: the project sheet `<project>/.claude/task/PROJECT.md`, written
at setup (checks, runtime versions, known failures, machine rules, merge terms, the
session's scratch folder), which every agent reads before its run's file. Correct it
there if something is wrong; the orchestrator re-reads it after every compaction.

**How the skill is laid out**: `SKILL.md` holds what the orchestrator must know at any
moment and is kept short enough to survive a context compaction whole (`validate.sh`
checks it). `setup.md` is the session setup, `forms.md` the forms and the steps taken
with you (brief, tiers, run sheet, Gate 1, summary), and `agents/*.md` the instructions
each subagent reads for itself.

**Already have a plan?** `"implement plan: <path>"` (task-implementation).
**Want the plan only?** `"use task preparation for <feature>"`.
