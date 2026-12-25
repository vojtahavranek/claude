# Orchestrator Mode: forms, and the steps taken with the user

Read the part you are about to use. `<skill dir>` is the base directory given when the skill loaded.

## Project sheet

Written by session setup to `<project>/.claude/task/PROJECT.md`. Every agent reads it before its plan file, and you re-read it after a compaction. Keep it current: a new known failure, a known flaky test, changed merge terms or a stop on merging go in when they arise.

```
Project sheet, written by the orchestrator-mode skill on <date>.
Orchestrator: if the skill's text is not in your context, invoke orchestrator-mode again before you act.

Project: <name>    Default branch: <branch>    Host public: <yes | no>
Docs to read first: <paths>
Docs a change keeps in step: <paths>
Dangerous areas: <list | none>
Install: <command>
Fast checks: <commands>
Full suite: <commands> on <runtime versions, and how each is selected>
Known failures (not an agent's to fix): <list | none>
Known flaky tests: <list | none>
Checks that cannot run here: <list | none> (a gap the user accepted is named under Not proven in every summary)
Machine rules: <the machine rules>
  Outside its checkout and the scratch an agent reads its instruction file under
  <skill dir>/agents/ and this sheet, and reads and writes its run's plan file.
Session scratch: <path>
Full-suite lock: <session scratch>/fullrun.lock. Before any full-suite run, in the foreground:
  `until mkdir <lock>; do sleep 20; done` (again if the tool times out). Write your name and
  commit into it and remove it after the run. A lock that never frees goes to the orchestrator.
Delivery: <PR to the default branch | the project's convention>, merge method <method>
CI on pull requests: <yes | no>
Merge terms: <not asked | nothing to ask (a merge does not deploy, no review is required) | merging stopped: <why> | a merge deploys: <no | yes, verified by <how>>; you may merge: <every run | every run except risky | none>; required review: <none | bypass granted | bypass refused | no bypass>>
Commit trailer: <the attribution trailer>
Session autonomy: <supervised | autonomous>
```

## Merge terms

Asked once per project, before its first autonomous Gate 1. Find out two facts and ask about each one that holds (AskUserQuestion); write the answers on the project sheet, or `nothing to ask` when neither holds, which counts as asked.

- *A merge to the default branch deploys* (a deploy webhook, a CI deploy job, the project docs). May you merge with nobody watching the deploy? Offer: every run / every run except `risky` ones (your recommendation) / none.
- *The default branch requires a review.* Where the user's account can bypass it (`gh pr merge --admin`): may you, for this session's own PRs? Recommend yes.

## Brief

1. **Have the code read.** An Explore agent on level `small`, one per feature, gets the feature in the user's words and returns at most one page: the files and line ranges the feature touches, how it works today, the pattern and the tests to follow, the project rules that bind it, and what the code leaves open. Then open only the lines a question turns on. Where you can already name the one or two files, read them yourself.
2. **Ask in one round**, each question with your recommendation; AskUserQuestion where the answer is a choice. Cover behaviour, edge cases, what is out of scope, acceptance criteria, and every ambiguity the code showed you.
3. **Write the brief**: Goal / Behaviour / Out of scope / Acceptance criteria, numbered (A1, A2, …) / Constraints (project rules that bind this change) / Decisions (the user's answers, in their words). It is complete when it holds no "TBD" and no product decision you made for the user.
4. **Pick the tier and the shape** from **Tiers** below, and each agent's level from **Models and effort**.

## Tiers

Risk sets the tier; size does not.

| Tier | When | Shape |
|------|------|-------|
| `light` | Docs, copy, isolated UI; a failure is visible and harmless | lean |
| `normal` | A feature with logic | lean; full when **important** |
| `risky` | Touches a data store or migration, auth or secrets, money, install/uninstall or the user's system config, deploy, a public interface, concurrency, or an area the project docs call dangerous | full |

The shape in the table is the default. A `normal` feature that is **important** runs full: the user calls it important, its design is still open after the brief, other work will build on it, or it is likely to need more than about 8 steps (a lean run has one developer and no milestones). In each of these a wrong plan would be found only in the code review. Propose lean for a `risky` change whose brief settles every design decision.

## Models and effort

You pick a **level** for each agent; `~/.claude/models.md` says which model and effort a level means today, and the range around it. Read it before you fill the run sheet.

| Tier | Planner | Developer | Plan reviewer, code reviewer | Judge |
|------|------|------|------|------|
| `light` | `standard` | `small` | `small` | none (lean) |
| `normal` | `deep` | `standard` | `standard` | `standard` |
| `risky` | `deep` | `standard` to `deep` | `deep` | `deep` |

The table is a guide:

- **Go lower** when the brief or the plan settles the design, the change follows a pattern already in the code, or the step is mechanical.
- **Go higher** when the design is open, the code is tangled or unfamiliar, other work will build on the result, or a round already missed something.
- **`second opinion`** is for the last fix round before a run parks, and for a decision that is hard to reverse. For the second, propose it to the user with the brief: one extra plan reviewer beside the normal one, whose report the judge gets as well.

What holds whatever you pick: a reviewer is a fresh agent on a level no lower than its author's, and the planner's level is no lower than the developers'. A lean run has a developer and a code reviewer, and no judge; a `light` run made full takes a `small` judge. The user may overrule any pick at Gate 1; a pick you change during the run goes under Rulings with its reason.

When you know of a newer model than the **Checked** line of `models.md` names, say so in one line at Gate 1. Leave the file as it is.

## Run sheet

The head of `<project>/.claude/task/<feature>.md`, with the brief in it and an empty `## Rulings` under it.

```
Feature: <name>        Tier: <tier> (<the reason>)        Shape: <lean | full> (<the reason>)
Autonomy: <supervised | autonomous>
Brief: <the brief: Goal / Behaviour / Out of scope / Acceptance criteria A1, A2, … / Constraints / Decisions>
Models: <lean: developer / reviewer | full: plan <author/reviewer/judge>, implementation <author/reviewer/judge>>, each as <level: model · effort> (<the reason, for a pick outside the usual>)
Estimate: <agents, rough duration>; cheaper: <what a smaller shape or tier would leave out | nothing smaller>
Branch: <branch> from <default branch>    Checkout: <main checkout | worktree path>
Scratch: <session scratch>/<feature> (agents' copies, reviews, verdicts, lists to fix)
Project sheet: <path> (checks, known failures, machine rules)
Checks that cannot run in this checkout: <list | none>
Shared ground: <other runs that touch the same files, and the order they land in | none>
Delivery: <PR to the default branch | the project's convention>
Merge: <the user | you, on the gate of Stage 3 [, bypassing the required review]>    A merge deploys: <no | yes, verified by <how>>
```

## Gate 1

1. For a worktree, first confirm each check runs against its files.
2. Fill the run sheet and present it, then ask with AskUserQuestion (Go / Adjust / Cancel).
3. Adjust → revise and re-present. Go → save the run sheet as the head of `<project>/.claude/task/<feature>.md`, with an empty `## Rulings` under it, and register the run in TASKS.md as `[~]`.

**An autonomous full run** takes the gate after the plan wave, so the user approves the reviewed plan:

1. After the brief, save the run sheet and register the run as Go does. Show the user the sheet and when the plan will be ready.
2. Run Stage 1. A product decision the plan wave finds open waits for the gate, where a supervised run interrupts.
3. Present Gate 1 with the run sheet, the plan's Design, step titles and Assumptions, the review's outcome, and each open decision as its own question with your recommendation.
4. Adjust → the planner revises, the reviewer re-checks a change to the Design or the steps, and you present again. Cancel → take the run out of TASKS.md.

In either shape, ask before Go everything you can foresee the run needing from the user: past this gate an autonomous run asks nothing.

## Summary

A parked run gets the same summary, headed `Parked: <feature>  —  <the open point>`.

```
Done: <feature>  —  <tier>, <shape>, <autonomy>, <N> commits on <branch>
PR: <url> (CI: <status | none>; <open | merged as <sha> | draft, parked>)
Deploy: <how the deploy was verified | none>
Decided for you: <autonomous: each decision that was yours: the option taken, the one set aside, how to undo it | none>
What you will see: <the change in the product, in plain words>
Checks: <each command — pass, on <runtime versions>> (known failures: <list | none>; known flaky tests met: <list | none>)
Acceptance: <each criterion — how it was verified>
Plan review: <confirmed/rejected, rounds | lean: none>    Code review: <confirmed/rejected, rounds>
Rulings: <the decisions you took mid-run>
Assumptions the author made: <list, or none>
Unresolved: <list, or none>
Not proven: <what no test shows, and how the user can check it | none>
Remaining manual items: <list, or none>
```
