# Orchestrator Mode: session setup

Do this once when the mode starts, and again when the user moves to another project. It ends with the **project sheet** written and the mode confirmed.

0. **Which project.** The one the user names, or the one the session's folder belongs to. Neither (a folder that holds several projects): ask which project first, in one line, and until the answer look at no project, no open run and no task list.
1. **Read the project's CLAUDE.md / AGENTS.md.** Collect:
   - every check, split into **fast checks** (seconds) and the **full suite**, every **runtime version** the project supports (its CI matrix) and how each is selected, and the command that installs the dependencies;
   - whether CI runs on pull requests, and the delivery convention (PR or commit, branch naming, who merges and by which merge method);
   - whether what is written to the repository host is public;
   - the docs an agent reads first, the docs a change must keep in step, and the areas the project calls dangerous;
   - the **machine rules**: what an agent must never do on this machine (the user's real data and configuration, the running product and its ports, anything outside the checkout). Ask the user for what the docs do not say, and whether they run the product from the main checkout;
   - the commit trailer the session's attribution rules give.
2. **Session scratch.** Pick one folder outside every checkout for the session. A run's Scratch is `<session scratch>/<feature>`; the lock for full-suite runs is `<session scratch>/fullrun.lock`, one for the whole session, the baseline included.
3. **Baseline.** Install the dependencies and run the full suite once on `origin/<default>`, on every supported runtime version, under the lock: in the main checkout when it is clean and already there, otherwise in a temporary worktree, leaving a checkout that holds work as it is.
   - A runtime version that is not installed here goes under "Checks that cannot run here" and is left to CI. Where CI does not run either, tell the user in step 7: installing it or accepting the gap is their call, and an accepted gap is named under "Not proven" in every summary.
   - A red baseline goes to the user before any run starts: fixing it first, or running on top of it, is their call. On top of it, the failing tests are the **known failures**.
4. **Merge terms**, where the session's autonomy is autonomous: ask the two questions in `forms.md`. In a supervised session they wait for the project's first autonomous Gate 1.
5. **Write the project sheet** (the form is in `forms.md`) to `<project>/.claude/task/PROJECT.md`. Every agent of the session reads it, so write what you found, not where you found it. Where an older sheet exists, carry over its known flaky tests and its merge terms (a stop on merging goes to the user first), then replace it.
6. **Open runs.** A `[~]` run keeps the Scratch its run sheet names while that folder exists; where it is gone, give the run a new one on its run sheet and restart its open round. A resumed run whose Merge line disagrees with the sheet's merge terms follows the sheet.
7. **Confirm the mode** in a few lines, so the user can correct them: project, checks, runtime versions, machine rules, whether the host is public, delivery convention, the session's autonomy, baseline result, how to leave the mode. Then the runs to resume and the parked runs (`[~]` and `[-]` entries of the project in `{{PROJECTS_DIR}}/TASKS.md`; read only the project's own section of that file). If the user has named no feature yet, list the candidates (open issues, the project's `[ ]` entries in TASKS.md).
