# Models: which one does which work

The one place that names models and effort levels. The global `CLAUDE.md` and the skills name a **level**; this table says what the level means today. When new models come out, edit this file and nothing else.

**Checked:** 2026-12-22, against Opus 5.6, Sonnet 5.6, Haiku 5.5 and Fable 5.2.

| Level | For | Pick | Range |
|-------|-----|------|-------|
| `mechanical` | search, lookup, an edit with no judgement in it | Sonnet · low | Haiku · low for pure search |
| `small` | a small, well-defined change, or the review of one | Sonnet · medium | Opus · low when Sonnet falls short |
| `standard` | normal coding, code review, judging a review | Opus · medium | Opus · high when the code is tangled |
| `deep` | planning, architecture, hard debugging, any review of a risky change | Opus · high | Opus · xhigh for a plan whose design is really open, or after a failed round |
| `second opinion` | the two cases below, nothing else | Fable · high | |

The table is a guide: pick inside the range by what the work needs, and give a one-clause reason for a pick outside it. The user's choice wins over the table, and so does the project's own CLAUDE.md.

- **`second opinion`** is for a problem on which `deep` or `standard` failed twice, or an extra reviewer on a decision that is hard to reverse (a database schema, a risky migration, splitting a system), with the user's yes. It comes on top of the normal reviewer and never replaces it.
- **Effort is not a safety margin.** Go higher for a reason in the task, not because the change matters. `max` only when the user asks for it.
- **Do not raise Sonnet above medium.** Move to Opus · low instead: about the same cost per task, better results.
- **A reviewer** is a fresh agent, on a level no lower than its author's. After a `second opinion` author, `deep` is enough.

## Why these picks

Measured in the first days after the 5.6 release, partly by vendors, so treat small differences as noise.

- **Opus over Fable.** Artificial Analysis index and cost per task: Opus 5.6 59 at $1.44 (low), 59 at $1.62 (medium), 61 at $2.20 (high), 62 at $3.48 (xhigh); Fable 5.2 58 at $11.00 (high). [Source](https://artificialanalysis.ai/models/comparisons/claude-opus-5-6-vs-claude-fable-5-2)
- **Coding on medium.** Opus 5.6 is flat from low to xhigh on FrontierCode-AA (53 to 54%); Anthropic's own FrontierCode run gives 56% on medium and 57.6% on xhigh. [Source](https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6)
- **Review on medium or high, not xhigh.** CodeRabbit: Opus 5.6 catches 73 to 76% of known issues at every effort; critical bugs 81% on medium, 85% on high, 78% on xhigh. Sonnet 5.6 on medium: 70% and 81%. [Source](https://www.coderabbit.ai/blog/claude-opus-sonnet-5-6-code-review)
- **Reviews need a judge.** In the same test only about 38% of the comments Opus posted on high matched a known issue.
- **Sonnet's ceiling.** Sonnet 5.6 on high costs $1.40 per task for an index of 54; Opus 5.6 on low costs $1.44 for 59. [Source](https://artificialanalysis.ai/articles/claude-opus-5-6-and-sonnet-5-6)
- **Judgement, not data:** the effort for planning, both `second opinion` cases, and Haiku for search. No benchmark found measures them.

## Updating

1. Compare the new model with the current pick by score **and** cost per task, at each effort level; the best score at maximum effort says little about medium.
2. Change the table, the reasons and the **Checked** line together.
3. Agents are started by family name (`opus`, `sonnet`), so a new version in a family is used at once; only the ranking and the effort need a look.
