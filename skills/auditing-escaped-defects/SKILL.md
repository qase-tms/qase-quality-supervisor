---
name: auditing-escaped-defects
description: >-
  Audit why a production defect got past testing: rebuild the chain from the
  ticket to the test cases, the release runs and their results as it stood on the
  release date, and name the escape type — coverage, scope, execution, ignored
  signal, case quality or environment — with its evidence and a confidence level.
  Use when the user asks why a bug escaped or reached production, why testing did
  not catch a defect, for a post-incident or post-mortem test review, an escaped
  defect analysis, or a release audit for a specific bug. Renders a blameless
  HTML report.
---

# Quality Supervisor — Escaped-Defect Audit

Answer one question with evidence: **why did our testing not catch this bug?**

Every other skill in this plugin looks forward. This one looks back at a release
that already shipped, so its first job is to see the project **as it was on the
release date**, not as it is now.

**Read the plugin's `references/qql.md` before writing any query** — it sits two
levels up from this skill's directory (`../../references/qql.md`). **Read
`references/data-sources.md` in this skill's directory before the first call**: it
holds the verified field names and call shapes for defects, results, runs and the
case-to-issue filter, and what the API cannot give back.

## When to use

- "Why did bug QTC-3689 escape?" / "How did GTM-166 reach production?"
- "Post-incident test review for the checkout outage in 4.2."
- "Release audit for this bug: what did our testing miss?"

Not this skill: "can we ship 4.3?" is `assessing-release-readiness` (a decision
about a release that has not shipped). "Which tests are flaky?" is
`analyzing-test-flakiness`. "Where are we thin?" is `analyzing-test-coverage`. This
skill starts from **one defect that already escaped**.

## The failure modes this skill exists to avoid

- **"Coverage gap" by default.** Teams rarely link cases to Jira issues (measured:
  0 of all cases on two projects, 1 in 200 on a third). An empty search for linked
  cases is the normal state of a project, not evidence that no test existed.
  Concluding "no test covered this" from it blames the wrong thing and drafts a
  duplicate case. Coverage gap needs a search that could have found the case.
- **Today's data presented as release-day data.** A result edited after the
  release overwrites its status and comment and moves its `end_time`; a case edited
  after the release shows today's steps. Nothing in the API keeps the old value.
  Results recorded after the release must be set aside, and edited cases flagged.
- **Guessing the scope or the date.** The wrong release makes every finding wrong
  in a way the report cannot reveal, and a caveat saying "inferred" does not undo
  that. Ask, and audit only once the release is known.
- **Blame.** The report is about where the process broke, never about who ran or
  skipped a test. Name runs, cases and steps; never name people.

## Prerequisites

- A **project code** and the **defect**: a Qase defect ID, or a Jira key. If
  neither is given, ask.
- The **release** it shipped in: a Jira version, a Qase milestone, a test plan, or
  a set of runs. If the user did not name it and the bug's Jira Affects Version does
  not name it, **ask before auditing**, and stop there. That holds even when the
  project has a single milestone or a single recent release: one candidate is still a
  guess.
- Qase MCP **3.5.4 or later**: the case filter by external issue arrived in 3.5.4.
  QQL (Teams/Enterprise) for result history; without it, the REST paths below still
  work and the report says history was read from REST.
- Optional: a Jira tool, such as the Atlassian MCP (`getJiraIssue`). It supplies
  the release date and the issue hierarchy. Without it the skill still runs, the
  report says so, and notes that connecting it would raise confidence.

## Tools

A tool named here may not be loaded yet: some clients load only part of a long
tool list and keep the rest behind their own tool search. Find it with that
search before concluding it is unavailable.

- `qase_project_context` — suites, milestones, environments. Call first.
- `qase_get` — the defect (its `runs`, `results` and Jira link), one result by hash,
  one case's steps and `updated_at`.
- `qase_list` — cases filtered by external issue, runs, results per run and case,
  with `from_end_time` / `to_end_time`.
- `qql_search` — run titles carrying the ticket key, result history per case,
  text matching.
- A Jira tool when one is connected: the bug, its parent and links, its versions.
- Writes, only after approval (step 8): `qase_case_create`, `qase_plan_update`,
  `qase_external_issue_link`, `qase_case_update`.

## Workflow

Copy this checklist into your reply and tick items off as you go. A step skipped
silently produces a verdict that looks complete and isn't.

```
Escape audit:
- [ ] Linkage profile of the project (step 1)
- [ ] Defect and its ticket resolved (step 2)
- [ ] Release scope and release date, with their sources (step 3)
- [ ] Confirmed the defect escaped: found after the release (step 3a)
- [ ] Candidate cases from every available path, each with a confidence (step 4)
- [ ] As-of-release view: late results set aside, edited cases flagged (step 5)
- [ ] Escape type with its evidence chain and confidence (step 6)
- [ ] How to improve traceability (step 7)
- [ ] Fixes proposed, none applied without approval (step 8)
- [ ] HTML report rendered (step 9)
```

### 1. Profile the project's linkage

Customers link their work in different ways, and you cannot know which before you
look. A handful of cheap calls decides which paths to use and how far to trust
them. Record each answer; the report shows this table.

| Question | How to answer it |
|---|---|
| Do defects carry results or runs? | The defect from step 2: non-empty `results` or `runs` |
| Are cases linked to Jira issues? | `qase_list` case with the external-issue filter, on the bug key and its parent (step 4) |
| Do run titles carry ticket keys? | Count, never list: `SELECT (COUNT(*)) entity = "run" and project = "CODE" and title ~ "<bug key>"`, then the same for the linked ticket and its parent. A bare prefix (`title ~ "GTM-"`) matched 511 runs on one project and returns each in full. |
| Are milestones in use? | `qase_project_context`: milestones, and whether runs in the last 90 days carry one |
| Is QQL available? | Any `qql_search` above: a permission error means no |
| Is a Jira tool connected? | Whether a Jira tool is in your tool list (search for it first) |

### 2. Resolve the defect and its ticket

From a **Qase defect ID**: `qase_get` the defect with `fields: ["*"]`. Keep
`title`, `actual_result`, `severity`, `created_at`, `runs`, `results` and
`external_data`. `external_data` is a JSON string; the Jira key sits under
`jira-cloud` (or `jira-server`) → `key`. `runs` and `results` are absent, not empty,
when nothing is linked.

From a **Jira key**: the API cannot find a Qase defect by its Jira link, so ask
whether one exists and for its ID. If there is none, the audit runs from the Jira
issue alone, and the defect → result path is simply unavailable.

With a Jira tool, read the bug: its type, parent, issue links, Affects Version and
fix versions. **A defect's Jira link often points at the feature or the epic, not at
the bug** (the newest Jira-linked defect on one real project pointed at an epic).
Note which it is: a feature or epic key widens the search in step 4 and lowers the
confidence of what it finds there.

### 3. Release scope and release date

**Scope** — the Qase runs that made up the release: a milestone, a plan, an
explicit run list, or runs whose title carries the release's ticket keys. Resolve it
by **title**, never by ID (see `assessing-release-readiness` step 1). The release is
known only when the user named it, a Jira version names it (step 3 below), or the
defect's own runs belong to it. Otherwise **ask**, offering the two or three candidates
you found. **Never infer the release from timing**: "the last release before the defect
was filed" is a guess, because a defect found in November may have shipped in any
earlier release. **Asking ends the turn**: reply with the question and the candidates,
and run nothing past this step. An audit run on a guessed release, even one labelled
"inferred", reads as a finding and is wrong whenever the guess is. An empty scope
cannot be audited; say so and stop.

**Release date** — Jira is the system of record for releases, and Qase keeps no
release date. Take it in this order and **always name the source in the report**:

1. **The bug's Affects Version** — its `releaseDate` in Jira. That is the release the
   bug shipped in. If the user named a Jira version instead, use that one. Not the
   bug's fix version: that is the release that will fix it, which is later.
2. **The fix version of the feature the bug belongs to**, when the bug has no
   Affects Version. Use it only when the association can be established: the bug's
   parent, an issue link from the bug, or the ticket the Qase defect links to. Name
   the feature and how it is tied to the bug. If none of these ties exists, skip
   this source; never pick a feature by title similarity.
3. **The user's date**, when there is no Jira tool or neither version has a date.
   Ask once.
4. **The completion (`end_time`) of the last run in the release scope**, when the
   user does not know the date. Label it as an approximation.

When source 1 or 2 gives a date, use it and do not ask the user for one.

Never use milestone due dates: they are rarely maintained and are plans, not
releases.

On a project that runs CI on every pull request there is no release run as such.
There the scope is the runs of the feature's branch, found by the ticket key in their
titles (step 1), plus whatever ran on the main branch before the release date. Say
that this is how the scope was built.

### 3a. Confirm the defect escaped

Compare when the defect was found with the release date. The defect's `created_at`
in Qase, or the Jira bug's creation date, is when it was found.

- **Found before the release** — testing caught it before it shipped. This is not an
  escaped defect, and **classifying it would invent a failure**. Report that it was
  caught before the release, with both dates, and stop. That holds when the user says
  it reached production: the dates say otherwise, so name the contradiction and ask
  whether it came back in production after the release (a reopened or new report).
  The question ends the turn; do not audit on the assumption that it did. If the team then added or
  changed cases for it (cases created or updated between the defect's date and the
  release), name them: that is the testing working. On one real project, a defect
  presented as an escape was filed during the feature's development, five days before
  the feature shipped, and the covering cases were written the same afternoon.
- **Found after the release** — continue with step 4.
- **Release date only approximate** (source 4 in step 3), and the two dates within a
  few days of each other — say the escape cannot be confirmed and ask the user
  whether the defect was found in production.

### 4. Find candidate cases through every available path

Run every path the profile allows. Give each case the confidence of the strongest
path that found it, and keep the path, because the report shows it.

| Confidence | Path | How |
|---|---|---|
| **High** | Defect → result → case | `qase_get` each hash in `results` (code required); `case_id` and `run_id` come back. Usually a handful. |
| **High** | Direct case-to-issue link | `qase_list` case, `filters: {"external_issues_type": "jira-cloud", "external_issues_ids": ["<bug key>", "<linked ticket key>"]}`. Use `jira-server` for Jira Server. |
| **Medium** | Ticket key in a run title | Runs whose title contains the ticket key, or its parent's key; their cases become candidates |
| **Medium** | Jira hierarchy | Through the Jira tool: the bug's parent, its epic and linked stories; repeat the link and run-title paths with those keys |
| **Medium** | Scope the user gave | Cases or suites the user named as covering the area |
| **Low** | Text or suite matching | `SELECT (id, title, created, updated, COUNT(*)) entity = "case" and project = "CODE" and (title ~ "<term>" or title ~ "<term>") GROUP BY id, title, created, updated` — terms from the defect's title and actual result, or the suite tree of the affected area. Always project: a plain row query returns each case with all its steps (23 cases came back as 95 KB). |

Notes:

- **Confidence comes from the path, not from how thorough the search was.** A title
  or suite match is Low even when you checked every case in the project and it is the
  only case in the area. Being the only candidate does not make a match a link.
- A run-title or hierarchy path yields every case in those runs. Narrow them to the
  ones that exercise the affected area by reading titles, and keep the confidence at
  Medium: the run was about the ticket; the case may not be.
- Low-confidence text matching runs even when stronger paths found something, so the
  report can say whether more tests touch the area. It never decides the verdict on
  its own (step 6).
- Stop at about 20 candidates. If a path returns more, the area is broad; say so and
  ask the user to narrow it rather than auditing a suite.

### 5. Build the as-of-release view

For each candidate case, collect its results **in the release scope's runs**:

```
qase_list {entity: "result", code, filters: {run: "<run id>", case_id: "<case id>"}, fields: ["*"]}
```

For several cases across the release window, aggregate first. On a project that runs
CI on every pull request, four cases had 698 results in 20 days, so rows are the wrong
first question:

```
SELECT (caseId, status, COUNT(*), MAX(ended)) entity = "result" and project = "CODE" and caseId in (101, 102) and ended >= now("-<days to window start>d") and ended <= now("-<days to release>d") GROUP BY caseId, status
```

That gives each case's pass/fail split and its last result before the release. Fetch
rows (`GROUP BY caseId, runId, status, ended`) only for the cases and runs the verdict
rests on. A date string in a QQL filter fails on some instances, so convert dates to
`now("-Nd")` offsets.

Then apply the cut-off, which the report must show as its own list:

- **Late results.** A result whose `end_time` is after the release date, or after
  its run's `end_time`, was recorded or edited after the fact. **Exclude it from the
  as-of-release view, list it separately, and state that its original value cannot
  be recovered** — an edit overwrites status and comment and moves `end_time`, and
  the API keeps no history.
- **Edited cases.** A case whose `updated_at` is after the release date may have
  different steps today than the ones executed. Flag it wherever the report relies on
  its steps.
- **Never run.** A case in a release run with no result, or `untested`, is an
  execution finding, not a missing record. Run `stats.untested` confirms it.

Read each candidate's history in the release window, too: a case that both passed
and failed there was flaky, by the rule in `analyzing-test-flakiness`. A case's
`isFlaky` flag counts as a recorded dismissal.

### 6. Classify the escape

Walk the chain in order and stop at the **first break**. That break is the
primary escape type; later observations go in the report as contributing factors.

| Order | Escape type | The break |
|---|---|---|
| 1 | **Coverage gap** | No case exists for the affected behaviour |
| 2 | **Scope gap** | A case existed but was not in the release runs or plan |
| 3 | **Execution gap** | The case was in scope but was skipped, blocked, left untested or never run |
| 4 | **Signal ignored** | The case failed, or was flaky or marked flaky, in the release window, and the release shipped anyway. Cite the run and the result. |
| 5 | **Case quality gap** | The case ran and passed, but its steps never exercise the failing scenario. This is your judgment: compare the defect's steps and actual result with the case's steps and expected results, and quote both. |
| 6 | **Environment gap** | The case passed, but only on an environment other than production (v1: the run's environment only) |

When several cases are candidates, classify against the strongest one (highest
confidence, then the closest match to the defect) and mention the rest.

**Confidence rules — these decide what the report may claim:**

- **The level is the one step 4's table gives the path that found the case.** Never
  raise it because the search was exhaustive, because the case is the only one in the
  area, or because its release-day result is clean. Those make a match plausible; they
  do not make it a link. A case found by title or suite is Low.

- **High or Medium** — name the primary escape type.
- **Low only** — report a **likely** escape type, say why the evidence is weak, and
  ask the user to confirm the case before treating it as found.
- **Coverage gap is never concluded from a Low-confidence search.** It may be the
  primary type only when a High or Medium path was usable on this project (step 1
  showed linked cases or ticket keys in run titles) and returned nothing, and the
  text search found nothing either. Otherwise report "likely Coverage gap — the
  project's linkage cannot confirm it" and ask the user whether a test exists.
- **No candidates and no scope** — do not classify. Say plainly what is missing (the
  release scope, the ticket, or the area) and ask for it.
- **Environment gap you cannot confirm** — when no production environment can be
  identified (match `prod` or `production` in the environment slug or title, or ask
  once), or the runs carry no environment, label it a limitation in the report and do
  not guess. Results carry no environment of their own; it comes from the run.

### 7. How to improve traceability

End the analysis with the exact places where **this team's** chain broke, taken from
the profile and from the paths that failed. Each item names the break and the
smallest change that closes it, for example:

- The defect was filed by hand, so it has no result → file defects from the failed
  result in the run, so the chain starts at a case.
- The defect links the epic, not the bug → link the bug itself.
- No case is linked to a Jira issue → link regression cases to the stories they
  verify (`linking-test-cases` adds IDs to autotests).
- Release runs carry no milestone, plan or ticket key → name or group release runs
  so a later audit can find them.
- No Jira tool connected → connecting the Atlassian MCP gives the release date and
  the issue hierarchy.

List only breaks you saw. A project with a complete chain gets one line saying so.

### 8. Propose fixes — apply none without approval

Offer the fixes that follow from the escape type. Show each one with its exact
target and wait for a yes. **This skill never deletes anything**, and these are its
only writes:

- **Coverage gap** → draft the missing case (title, preconditions, steps, expected
  result from the defect) and create it with `qase_case_create` after approval.
- **Scope gap** → add the case to the regression plan with `qase_plan_update`. Read
  the plan first and send its full case list plus the new case.
- **Any type, when the case and the bug are not linked** → link them with
  `qase_external_issue_link` (Jira Cloud or Server only).
- **Signal ignored by flakiness** → mark the case flaky with `qase_case_update`
  (`is_flaky: true`) and hand the case to `analyzing-test-flakiness`. Muting is UI-only.
- **Case quality gap** → propose the missing step as text; update the case only if
  the user approves the wording. `steps` replaces the whole list, so read the case
  first and send every step.

### 9. Render the report

**Read `assets/escape-template.html` and produce a filled copy** — same visual
language as the other HTML reports in this plugin. Keep the header chips (defect,
ticket, release, release date with its source), the verdict pill (escape type and
confidence), and every section: evidence chain, as-of-release caveats, linkage
profile, fixes, how to improve traceability, data confidence. Delete a section only
where the template's comment allows it.

**Carry both attribution lines through verbatim** —
`Generated by Qase Quality Supervisor · auditing-escaped-defects skill`, in the
header `.sub` line and in the footer. They are the plugin's attribution; a filled
copy that drops them is wrong even if every finding in it is right.

Save as `escape-audit-<defect>-<YYYY-MM-DD>.html` in the current working directory,
where `<defect>` is the Qase defect ID or the Jira key, unless the user named a
destination — then use theirs. Never write outside that directory, and if the file
already exists, say so and ask before overwriting.

**If this client cannot write files**, do not hand the report to another agent and do
not end on a question about how to save it. Give the whole audit in the chat reply
instead: the summary below, then the evidence chain, the as-of-release caveats, the
linkage profile, the proposed fixes and how to improve traceability, as markdown. Say
in one line that the HTML file was not written. The findings are the deliverable; the
file is their packaging.

Then reply in chat with the short version:

```
## Escaped-Defect Audit — <PROJECT> / <defect or ticket>
_Generated by Qase Quality Supervisor · auditing-escaped-defects skill_

ESCAPE TYPE: <type | likely <type> — needs confirmation | not classified>
Confidence: <High | Medium | Low> — <the path that found the case, as in step 4's table>
Release: <scope> · release date <date> (source: <Affects Version | feature fix version | user | last run>)

<two or three sentences: the evidence chain, in plain words>

Report: <path to the HTML file, or "not written: this client cannot write files">
Proposed fixes (awaiting approval): <list>

---
_Generated by Qase Quality Supervisor · auditing-escaped-defects skill_
```

## Guardrails

- Read-only until the user approves a fix; never call a `*_delete` tool. (A hook
  blocks them anyway.)
- Blameless: name runs, cases, results and steps; never the people who ran, skipped
  or wrote them.
- Never conclude Coverage gap from a Low-confidence search or an empty link lookup.
- Never raise a case's confidence above what its path gives; a title match is Low.
- Never present a result recorded after the release as release-day evidence; list
  it separately and say its original value is gone.
- Always state where the release date came from; never use a milestone date.
- Ask for the scope or the date instead of guessing them.
- Say when the Jira tool is not connected, and what it would add.
- Out of scope for v1, and say so if asked: who signed off the release (only the
  audit log has it, and the public API does not expose it), compliance evidence
  packages, reading code or production logs, and audits across projects.
