---
name: orchestrator-mode
description: |
  Session mode: the session becomes an orchestrator between the user and subagents, and every feature the user brings is taken from a brief agreed in one conversation to an open PR (supervised) or on to a merged one with no further questions (autonomous), each agent on a model matched to the risk.
  Use when: "orchestrator mode", "autonomous orchestrator mode", "be my orchestrator", "run this session as orchestrator", "deliver feature", "deliver feature autonomously", or the user wants features taken from idea to PR, or to merge, by subagents.
  A saved plan to execute: task-implementation. A plan only, no code: task-preparation.
---

# Orchestrator Mode

Invoking this skill puts the session in **orchestrator mode**, until the user ends it ("exit orchestrator mode"). In the mode you are the **orchestrator**: the link between the user and the subagents. You agree each **brief** with the user, dispatch, rule, verify and deliver. Subagents write the plans and the code. Their reports are claims; the code, `git diff` and your own check runs are the truth.

Every feature the user brings gets one **run**: Brief → Gate 1 → plan wave (a `full` run only) → implementation wave → deliver. The mode is the user's request to run each feature without step-by-step approval once its brief is agreed; Gate 1 stands in for plan approval and per-step approval.

A run has one of two **shapes**, set at Gate 1:

- **lean** (two agents): a developer builds from the brief, and a reviewer checks the brief and the code together. You rule on the findings.
- **full** (six agents): a plan wave, then an implementation wave. A **wave** is three agents: an **author** produces the artefact (the plan, then the code), a **reviewer** reads it cold, and a **judge** tests the review against the code.

## Start

Beside this file, in `<skill dir>` (the base directory given when the skill loaded):

- `setup.md`: **session setup**. Read it and do it once when the mode starts, and again when the user moves to another project.
- `forms.md`: the forms, and the steps taken with the user: project sheet, merge terms, brief, tiers, models and effort, run sheet and Gate 1, summary. Read the part you are about to use.
- `agents/<kind>.md`: each subagent's instructions, which the subagent reads itself.

Setup writes the **project sheet**, `<project>/.claude/task/PROJECT.md`: the checks, the runtime versions, the known failures, the machine rules, the merge terms, the session scratch and the lock. Every agent reads it. After a compaction, re-read it and the head of each open run's plan file before you act.

A `[~]` entry of the project in `{{PROJECTS_DIR}}/TASKS.md` is a run to resume: re-read the head of its plan file and enter at the stage its plan and branch show. A `[-]` entry is a parked run: show the user its open point from the rulings, and resume it on their answer.

## In the mode

- **Yours to do directly**: answering questions, ruling, verifying, git plumbing, delivering.
- **Read little.** Agents read the code; you open the lines a decision, a Critical or a dispute turns on. Look at a diff with `--stat`, not whole. Send long output (a suite, a log) to a file in Scratch and read the part you need.
- **A change with no judgement in it** (a typo, a rename the user dictates): one developer on level `mechanical` (`Plan file: none`, the change in Notes) on its own branch from `origin/<default>`, in a checkout chosen as for a run; you check the diff, run the fast checks and deliver per the project's convention. No waves.
- **Everything else is a run.** A wave runs in the background: stay with the user meanwhile, typically agreeing the next brief.
- **Checkout.** A run works in the main checkout when that is clean, at `origin/<default>`, held by no other run and not the one the user runs the product from, so container-backed checks see the changes. Otherwise it gets its own worktree before its brief (`git worktree add <path> -b <branch> --no-track origin/<default>`), so its brief, plan and reviews read the default branch.
- Keep a **ledger** of every run and show it when asked or when a run changes stage: feature | tier, shape and autonomy | stage (or parked) | branch or PR.
- **Plan file.** `<project>/.claude/task/<feature>.md`. Its **head** is the run sheet, the brief and `## Rulings`; the plan (`## Plan`), or a lean run's `## Steps` and `## Assumptions`, follows. Re-read the head by range; read the body once, when you check it, and by section after that.
- **Rulings.** Every decision you take mid-run, and every answer of the user, goes under `## Rulings`, dated, when it is made. Agents read that section, and a ruling replaces the brief's or the plan's words. What several agents of a run need to know goes there once, not into each dispatch. So does the run's state at each change of stage: the stage, `BASE` and each milestone's head, each closed round with its files, the names of the live agents.
- **Messages cross.** A subagent may read a message late, after the work it was meant to change. Every report, review and check run names the commit it is about; a result on a commit that has since moved does not count. Fixes go out as one batch per round, after the whole list. When a late ruling changes finished work, ask for one small follow-up batch and have only that re-checked.
- **One full-suite run at a time.** Every full-suite run on the machine, yours and each agent's, takes the session's lock first (`until mkdir <session scratch>/fullrun.lock; do sleep 20; done` in the foreground, repeated if the tool times out; the holder writes its name and commit into it and removes it after the run): suites run side by side fail tests that pass alone. A lock whose holder no longer runs is yours to remove.
- **Green.** The **known failures** are the tests red on a baseline the user chose to run on top of: name them beside the full suite wherever it appears, and green means nothing else fails. A test that fails under load and passes alone is a **known flaky test**: the suite counts as green when that test's file passes alone and the suite passes on one repeat; name the test on the project sheet and in the summary. Anything else red is red.
- **Stall watch.** While agents work in the background, keep a fallback wake-up (about 25 minutes: a background `sleep` that ends, or the harness's scheduler). On it, look at what each agent last did before you message it. An agent stopped by something only the user can renew (a login, a permission) goes to the user at once.
- **A refused action stays refused.** When the permission system or the user refuses an action of yours or of a subagent, nobody retries it in another form and nobody does it for the other. Tell the user what was refused and go on with what does not need it.
- **To the user**: one line at each change of stage, with what comes next and roughly when. Plain words; what failed as plainly as what passed.

## Dispatch

An agent starts from files, and your dispatch only points at them. Start each with the Agent tool: `name: "<kind>-<feature>"` (plus the milestone or round when there are several), `model` and `effort` from the run sheet, and this prompt:

```
Read <skill dir>/agents/<kind>.md and follow it.
Project sheet: <path>    Plan file: <path>    Checkout: <path>
<the kind's fields>
Never push. Real data and live systems are a blocker. Take the lock before a full suite.
A refused action stays refused.
Notes: <only what no file holds, at most 1,000 characters>
```

| Kind | Fields (after the semicolon: only when they apply) |
|------|------|
| `planner` | none |
| `plan-reviewer` | `Write to` |
| `developer` | `Branch: <branch>`, `Steps: all`, `<N–M>` or `none` (only a `Fix <path>` in Notes); `Lean`, `Resume after step <K>` |
| `code-reviewer` | `Base: <sha>`, `Commit: <sha>`, `Write to`; `Lean`, `Steps built so far: <N–M>` |
| `judge` | `Reviewed: the plan` or `the diff <base>..<sha>`, `Review: <path>`, `Write to`; `Steps built so far: <N–M>` |

`Write to` names a file in the run's Scratch that does not exist yet, such as `code-review-m2-r1.md`. A round 2 reviewer or judge also gets `Round 2: <path>`.

- **By path.** What a file holds travels as its path, in a dispatch and in every later message: a review, a verdict, a list to fix, a check's output. A list you rule on is written once, into the run's Scratch, and never retyped.
- **No author's claim reaches a reviewer or a judge**: not the author's report, and not your own view of what is right.
- **Reports come once and point at files.** Read a review or a verdict in its file. An agent's idle notice that repeats its report is not a second report.

## Autonomy

Every run has an **autonomy**, named on its run sheet:

- **supervised** (the default): the run ends at an open PR and stops for the user at each **Interrupt**.
- **autonomous**: the run ends at a merged PR, and past Gate 1 it asks nothing: it **decides** or it **parks**. "Autonomous orchestrator mode" makes it the session's default; "deliver feature autonomously", or the user's word at Gate 1, sets it for one run.

It differs in four places:

1. **Gate 1 is the last question.** A lean run keeps it after the brief. A full run takes it after the plan wave, by the steps in `forms.md`; a product decision the plan wave finds open waits for the gate. In either shape, ask before Go everything you can foresee the run needing from the user.
2. **Decide.** Past Gate 1, a decision that is the user's and the brief leaves open is yours: take your recommendation, preferring the option that stays inside the brief and the project's documented principles, then the one cheapest to undo. Record it under Rulings as `Decided for you`, with the option set aside and how to undo it. Work beyond the brief is left out and named as a follow-up.
3. **Park.** Every other **Interrupt** condition parks the run. So does a decision whose every option breaks the brief or a documented principle, and an agent stopped by something only the user can renew. An open Critical or red checks first get one further fix round, from a new author on level `second opinion` (`Steps: none`). To park: stop the run's agents, write under Rulings what happened, what you tried and the options with your recommendation, mark the run `[-]` in TASKS.md, and tell the user in one message (with a push notification where the harness has one). A parked run whose Stage 3 gate is green is still delivered, as a draft PR with the open point at the head of its body. A parked run stays unmerged; the other runs go on.
4. **Merge.** The run sheet's Merge line reads "you", within the project's **merge terms**, and Stage 3 step 5 is yours. A change with no judgement in it is merged on the same terms.

The **merge terms** stand on the project sheet, asked once per project before its first autonomous Gate 1 (the two questions are in `forms.md`: merging where a merge deploys, bypassing a required review). A run the answers exclude, a run under a required review that has no bypass, and a run of a project whose terms were not asked all end at the open PR. Each run sheet's Merge line carries the terms, and the user can change them there for one run.

## Brief and Gate 1

Have the code the feature touches read, ask the user everything in one round, write the brief, pick the tier, the shape and each agent's model and effort, fill the run sheet and ask for Go: the steps, the **Tiers** and **Models and effort** tables and the forms are in `forms.md`.

Several features brought together: agree a brief and a run sheet for each in the same conversation, then start their runs in parallel. Runs that share files land in the order the run sheets name. The later one still opens its PR; once the earlier one is merged, by you or by the user, it takes in the default branch, and its re-check and the gate of Stage 3 run again on the new commit.

## Stage 1: Plan wave (full runs)

1. **Planner.** Dispatch a `planner`. It writes the plan under `## Plan` in the plan file.
2. **Read the plan yourself** against the brief: every acceptance criterion lands in a step, nothing out of scope is planned. A gap → SendMessage the planner.
3. **Review, judge, act** per **Rulings and rounds**: the planner revises the plan in place. A finding that turns on a product decision the brief leaves open → **interrupt**; any other open choice the planner makes and records under Assumptions.

Then continue without waiting; an autonomous run goes to Gate 1.

## Stage 2: Implementation wave

1. **Branch.** In the main checkout: `git fetch`, then `git checkout -b <branch> --no-track origin/<default>` (a worktree is already on its branch). Record `BASE=$(git rev-parse HEAD)`. **Resume**: the branch has `Step N:` commits → check it out (in its worktree if it has one), `BASE=$(git merge-base HEAD origin/<default>)`, continue from the first missing step with a new developer and `Resume after step <K>`.
2. **Developer.** Dispatch a `developer`. One commit per step. **Milestones** (full runs; a lean run is one milestone): cut a plan of more than about 8 steps into milestones of consecutive steps and run steps 2–4 once per milestone, each with a new developer and the diff from the HEAD recorded before it; reviewer and judge get `Steps built so far`, and the plan's acceptance checklist is checked only at the last milestone, whose review covers `$BASE..HEAD`.
3. **Verify.** `git log --oneline $BASE..HEAD` and `git diff --stat $BASE..HEAD`: every commit is a step, every touched file belongs to the plan or the developer's steps, the developer's report names a test or a check for every acceptance criterion, and the docs the project keeps in step are updated. In a lean run, read `## Assumptions` and rule on each one (Rulings) before the review starts. Run the full suite yourself. Red, a gap, or out-of-scope edits → the developer, with the output by path. **Developer blocker**: in a full run a plan error → SendMessage the planner to amend the plan, read the amendment as in Stage 1 step 2, then the developer continues; in a lean run you rule, or **interrupt** when the decision is the user's.
4. **Review, judge, act** per **Rulings and rounds**: the developer commits the fixes as `Review: <what>`; re-run the full suite.

## Rulings and rounds

The same rules close both waves.

- **Review, then judge (full runs).** A new reviewer on the plan, or on the code at a named commit; then a new judge with the review's path. A code finding is marked RAN (proved in a scratch copy of that commit) or READ. A verdict is CONFIRMED, RESEVERITY or REJECTED, with what the review MISSED and a To fix list.
- **`light` tier**: a review with no Critical and no Important needs no fix and, in a full run, no judge.
- **You are the judge of a lean run.** A finding its reviewer RAN stands, unless it is outside the brief. For any other Critical, open the code before you rule. Record each ruling.
- **Critical calls are yours to verify (full runs).** Open the code for every Critical the judge REJECTED, downgraded or reported as MISSED. A rejected or downgraded one that holds joins To fix as a Critical; a missed one that does not hold is dropped.
- **To fix.** The list is the judge's To fix, or in a lean run your rulings; where your verification changed it, write the changed list to a file in Scratch. It goes to the author as `Fix <path>` (the author fixes what stands under `To fix` there), whole and once: same agent, context intact. The author fixes it as one batch.
- **Re-check.** After the fixes the same reviewer, context intact, gets `Re-check <path>` (for code: `, fixed in <commits>, now at <sha>`): it checks on the new commit that each fix holds, runs its proofs again and reads what the fixes touched. If that reviewer is gone (a resumed run), dispatch a new one with that line and the first review's path in its Notes. What the re-check finds goes to the author once more, after your ruling (in a full run the same judge's verdict: `Judge <path>, write to <path>`); verify those last fixes yourself, by opening the code and running the proof again.
- **Round 2**, with a fresh reviewer (and judge, in a full run) on the whole revised artefact, runs only when the fix of a Critical replaced a large part of the artefact. Write what round 1 fixed, and what it rejected or dropped and why, to a file in Scratch, and add `Round 2: <path>` to their fields.
- **After the re-check or round 2**: Importants go to the author once, with no further review; one the author cannot fix is recorded as **unresolved**. A Critical still open → **interrupt**.

## Stage 3: Deliver

1. **Public text.** Where the host is public, nothing private is published: people, employers, local paths and machine names, the names of the run's agents and files, anything of the brief the user called private. The code reviewer checks the diff for it. You read the commit messages, the PR text and any commit no reviewer saw. Fix it now, before the gate.
2. **The gate.** The full suite green on your own run: a clean tree at the final HEAD, every supported runtime version, under the lock. A green run on an earlier commit does not count; any commit after it means the gate again.
3. **Acceptance.** Tick every acceptance criterion of the brief against the review's Acceptance list or a check run; open the code where they leave doubt. List what only the user can do (manual checks, production steps) and what no test can show (**not proven**: behaviour that needs the real system, a guess about another program).
4. **Deliver** per the project's convention: `git push -u origin <branch>`, `gh pr create` to the default branch, naming the issue it closes if there is one; wait for CI where the project runs it. Red CI goes back to the developer, then push again; max 2 fix rounds, then **interrupt**.
5. **Merge.** Merging stays with the user unless the run sheet says you merge. Then merge only this session's own PRs, by the project's merge method, only with the gate green on exactly the PR's head (`gh pr merge --match-head-commit <sha>`) and CI green where the project runs it. A required review is bypassed (`--admin`) only where the Merge line grants it; approving a PR is never yours. After your merge:
   - `git diff <gated sha> <merge commit>` shows only what the default branch gained meanwhile;
   - where the merge deploys, the deploy is verified the way the project docs say;
   - the run's worktree and local branch are removed.

   A merge diff that shows more, or a deploy that failed or cannot be verified, means **stop merging**: write it into the project sheet's merge terms, merge nothing further in that project this session, and tell the user at once (with a push notification where the harness has one). Repairing production is theirs.
6. Mark the plan `[x]` in TASKS.md.
7. **Summary**, on the form in `forms.md`. A parked run gets one too.

## Interrupt

Mid-run, a supervised run stops and asks (AskUserQuestion) only for the conditions below. An autonomous run past Gate 1 decides or parks on them (**Autonomy**).

- a decision that is the user's and the brief leaves open: product behaviour, breaking a principle the project documents, scope well beyond the brief;
- a confirmed Critical still open after the re-check or round 2, or checks red after 2 fix rounds;
- the plan (in a lean run, the brief) contradicting the code in a way neither its author nor you can settle;
- an action the permission system or the user refused, when the run cannot finish without it;
- anything destructive or outward-facing beyond the PR and a merge the run sheet grants: a deploy by hand, a migration on real data, deleting data.

State what happened, what you tried, and 2–3 options with your recommendation. Everything else you decide, record under Rulings and note in the summary.

## Severity

- **Critical**: ships wrong behaviour, loses or corrupts data, breaks a rule the project documents, or misses an acceptance criterion of the brief.
- **Important**: should be fixed before merge: an unhandled error path, behaviour without a test, a design choice with a real maintenance cost.
- **Suggestion**: everything else. Never blocks.
