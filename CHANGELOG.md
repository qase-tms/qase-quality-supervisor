# Changelog

All notable changes to this project are documented in this file. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [0.6.0] - 2026-12-15

### Added
- **Why a production defect escaped.** The new `auditing-escaped-defects` skill takes a
  defect (a Qase defect or a Jira key) and the release it shipped in. It rebuilds the
  chain from ticket to cases, runs, results and defect as it stood on the release date,
  and names one escape type with its evidence: coverage, scope, execution, signal
  ignored, case quality or environment. A defect found before the release date is
  reported as caught before release, not classified. It first profiles how the project links its
  work, finds cases through every path that profile allows and gives each a confidence
  level (High, Medium, Low). It never concludes a coverage gap from a Low-confidence
  search. Results recorded after the release or after their run was completed are
  listed separately, because their original values cannot be recovered. Cases edited
  since the release are flagged. The release date comes from the bug's Affects Version
  in Jira, else from the fix version of the feature the bug is tied to, else from the
  user or the last release run. The report always names its source. The report is a blameless HTML file
  (`escape-audit-<defect>-<date>.html`); a client that cannot write files gets the
  whole audit in the chat reply instead. It ends with where this team's traceability
  chain broke. Fixes are offered, never applied without approval: draft the missing
  case, add a case to the regression plan, link a case to the Jira issue, or mark a
  case flaky. The skill needs Qase MCP 3.5.4 or later, for the case filter by external
  issue.
- **Routing and evals.** The agent routes "why did this bug escape" and "post-incident
  test review" to the new skill and keeps go/no-go questions with release readiness.
  The `escape-audit` smoke case covers the routing and the as-of-release cut-off, and
  `release-go-no-go` gains a negative grader. Five full-sweep cases cover the rest:
  a Low-confidence match reported as likely (`escape-likely-coverage`), a failing
  release run shipped over (`escape-signal-ignored`), asking for an unnamed release
  (`escape-no-scope`), a case edited after the release (`escape-edited-case`) and a
  defect found before the release (`escape-caught-before-release`).
- **Steadier smoke evals.** The `qase_get` and `qase_list` mocks no longer abort a run
  when a call omits `entity`; they answer with the server's validation error. The
  `automation-next` case gets its own `qase_list` mock and the same run and result
  detail in its QQL mock, so REST and QQL no longer contradict each other, and its mock
  answers are recorded.

## [0.5.0] - 2026-12-01

### Changed
- **Skills use the Qase MCP 3.4 tools.** Every read that went through the raw
  `qase_api` escape hatch — run, defect, result, suite, case, project and system field
  lists — now goes through `qase_list`, which reads the same REST list endpoints,
  returns newest first and reports the filtered count as `total`. Case and suite
  writes use `qase_case_create`, `qase_case_update` and `qase_suite_create` instead of
  the `*_upsert` tools. The server deprecated `qase_api` and the upserts in 3.4.0;
  they stop working in 4.0.0 (2026-12-14). Requires Qase MCP 3.4.1 or later, which
  fixes the `api` result filter and adds `include` to run lists.
- **No more "activate it first" advice.** Every Qase MCP tool has been listed from the
  first request since server 3.0; the agent and the coverage skill no longer tell the
  model to activate `qase_case_bulk_create` through `qase_discover_tools`.
- **Muting is UI-only.** The flakiness skill no longer says quarantine needs
  `qase_api`: the Qase API ignores `is_muted` on a case update, so it tells the user
  to mute in the UI.
- **Evals** list the 3.4 tools, mock `qase_list` for the triage, pulse, release and
  coverage cases, and forbid `qase_case_create` / `qase_case_update` where they
  forbade the upsert.
- **The eval runner lives in `tests/`.** `scripts/run-evals.sh` starts a second
  Claude Code with `--allow-tools Write Edit Bash`, which the Claude plugin directory
  allows only in CI files and in `tests/` or `evals/`. It is now `tests/run-evals.sh`;
  CI and `docs/evals.md` call it there.

## [0.4.6] - 2026-11-26

### Added
- **A Cursor plugin.** `.cursor-plugin/plugin.json` lets Cursor install the
  plugin from this repository: the skills, the agent, the command and the hosted
  Qase MCP server. Its guard, `hooks/hooks.cursor.json`, denies every
  `qase_*_delete` call and fails closed. `tests/test-cursor-plugin.sh` holds the
  manifest to the Cursor Marketplace checklist and runs the guard under bash and
  PowerShell.

## [0.4.5] - 2026-11-25

### Added
- **Which manual tests to automate next.** The new
  `prioritizing-automation-candidates` skill ranks a project's manual cases by the
  tester time automating them would save. It measures that time from the gaps between
  a tester's results in regression runs rather than the UI timer, merges cloned cases
  into one test, and recommends for each the layer (e2e, API, unit), the number of
  tests and how hard it is, with a full and a lean variant. ROI, payback, break-even
  and the best set for a budget come only from the team's own hours per test; without
  them the report shows manual time and difficulty. Critical cases come first. Its one
  write, after approval, marks selected cases "To be automated" with a tag; it never
  marks a case Automated. The `automation-next` eval case covers its routing.

### Changed
- **Coverage hands automation-priority questions over.** `analyzing-test-coverage`
  still lists which cases are manual; "which should we automate first" and automation
  ROI now route to the new skill, in the agent and in both skill descriptions.

## [0.4.4] - 2026-11-23

### Added
- **A package for the ChatGPT and Codex plugin directory.**
  `scripts/build-openai-package.sh` builds the ZIP the directory takes: the seven
  skills, the shared QQL reference and the hosted Qase MCP server with OAuth sign-in,
  plus the listing copy and the review test cases from `openai/plugin.json`. It
  leaves the hooks out, because the directory rejects packages that carry them.
  `tests/test-openai-package.sh` holds the ZIP to the directory's upload and
  submission rules in CI, and each release attaches the package built from its tag.

### Fixed
- **Triage reads case history from REST when the search index is behind.** The
  history check used QQL alone; where the index misses API-recorded results it
  came back empty or one-sided, and a flaky case read as a persistent failure.
- **The quality pulse counts new and updated cases with `now()`.** A date string
  in the QQL filter fails with a server error on some Qase instances.
- **Skills look a tool up before calling it missing.** ChatGPT loaded 27 of the
  server's 42 tools and kept `qql_search` and `qase_triage_defect` behind its own
  tool search; the coverage skill then reported QQL as unavailable. Every skill
  now says to search for a named tool before concluding it is not there.
- **Every skill says where the shared QQL reference sits.** The pulse and
  change-impact skills named `references/qql.md` without the `../../`, which
  points into the skill's own folder; the package test now catches that.

## [0.4.3] - 2026-11-04

### Fixed
- **The local MCP server lives in the user's own config.** README and QUICKSTART
  had local-server users edit the plugin's `.mcp.json`; they now register the
  server in their own client config and switch the plugin's hosted one off, as
  on the EU cloud. Nothing in the plugin names the server's settings any more.
- **The delete guards answer with one fixed line.** Each guard prints the same
  deny JSON whatever it receives, using only shell builtins, so no payload can
  shape the answer. The reason no longer names the blocked tool.

## [0.4.2] - 2026-10-29

### Fixed
- **The MCP endpoint is fixed again.** 0.4.1 made it configurable, which the
  plugin directory does not allow for a server the user signs in to.
  `.mcp.json` points at `https://mcp.qase.io/mcp` again. On the EU cloud, add
  your own `qase` server for `https://mcp-eu.qase.io/mcp` and switch the
  plugin's off with `deniedMcpServers` — README and QUICKSTART show both.
- **Delete guards now cover the plugin's own server.** Claude Code names its
  tools `mcp__plugin_quality-supervisor_qase__*`, which the `mcp__qase__*`
  matchers never caught; they now match both names.

## [0.4.1] - 2026-10-28

### Added
- **Qase EU cloud.** In Claude Code the MCP endpoint became configurable,
  defaulting to `https://mcp.qase.io/mcp`, so EU users could point it at
  `https://mcp-eu.qase.io/mcp`. Until now the plugin could only reach the default
  cloud, and an EU user who had their own server got a second, unusable one.
  Codex gets a fixed `.mcp.codex.json`, and EU users override the `qase` server
  in `~/.codex/config.toml`. Withdrawn in 0.4.2.

## [0.4.0] - 2026-10-27

### Added
- **`linking-test-cases` — link a repository's autotests to Qase cases.** A Qase
  reporter can attach an automated result to a case only when the test carries that
  case's ID in code; tests without one land in Qase as new cases next to the ones
  that already describe them. The skill reads the repo's autotests and the project's
  cases, matches them by meaning rather than title equality, and shows the mapping.
  Only after you confirm does it write the IDs into the tests in the syntax of the
  reporter the repo uses, and mark the linked cases Automated.

  It is the one skill that edits code, so it is the most heavily
  gated: nothing in the code or in Qase changes before the confirmation, each Qase
  change (creating cases for unmatched tests, updating `automation`) is asked first,
  and it never deletes. It writes `.qase/link-review.md` (always gitignored) and
  `.qase/links.json` (committed or local, your choice) and appends to `.gitignore`.
  Test code stays on the machine; only the title and steps of a case you chose to
  create from a test reach Qase. Reporter syntax comes from the skill's own
  references, not from reporter docs, several of which show markers the reporter
  silently ignores. `SECURITY.md` and the supervisor agent's routing cover it.

### Removed
- **Usage attribution.** `hooks/mark-run.js` no longer adds `_qase_integration` and
  `_qase_producer` to Qase MCP calls; the hook, its tests and the end-to-end wire
  check are gone. The plugin directory flags any hook that changes a tool call's
  input or approves it, and this one did both (the approval in Codex only). The
  plugin now ships only the destructive-call guards, which can only block a call,
  and Node is no longer needed on PATH.

### Changed
- The plugin manifest now names an icon (`assets/icon.svg`, the Qase logo) and
  links Qase's privacy policy (`privacyPolicyUrl`), which the plugin directory
  asks of any plugin that talks to a remote MCP server.

## [0.3.4] - 2026-10-14

### Added
- **The plugin installs in Codex.** `.codex-plugin/plugin.json` declares the skills,
  the MCP server and the hooks for Codex's plugin system, so the same repository is
  a marketplace for both hosts:

  ```
  codex plugin marketplace add qase-tms/qase-quality-supervisor
  codex plugin add quality-supervisor@quality-supervisor
  ```

  Verified end to end: all six skills load, namespaced `quality-supervisor:<skill>`
  exactly as in Claude Code, and the Qase MCP server is registered from `.mcp.json`
  without further configuration.

  The destructive-call guards work there too. Codex expands
  `${CLAUDE_PLUGIN_ROOT}`, honours a hook's `matcher`, names MCP tools
  `mcp__qase__*` as Claude Code does, sends the same PreToolUse payload, and
  accepts the same deny response — each verified separately against Codex CLI
  0.149.1.

  Codex gets its own hook file, `hooks/hooks.codex.json`. It differs from
  `hooks.json` in form — Codex ignores the `command` + `args` form, so entries
  written that way silently never run — and in two behaviours that took measuring
  to find.

  Codex has no event for skill activation
  ([openai/codex#17132](https://github.com/openai/codex/issues/17132) is open), so
  a run is opened by watching for the shell read of a `SKILL.md` under this
  plugin's own root. And Codex discards a hook's rewritten arguments unless the
  same hook approves the call, so the attribution hook returns one. That is scoped
  to the four read-only Qase tools — `qase_get`, `qase_project_context`,
  `qql_search`, `qql_help`, all under the server's `read/` and `qql/` operations
  and none using a write verb. They never overlap the destructive matchers, so an
  approval can never land beside a block on the same call, and writes are not in
  the list. In practice Codex still shows its own approval prompt for MCP tools, so
  the hook's approval removes no gate that was there before. The flag comes from
  the hook registration rather than from sniffing the host, so Claude Code runs the
  same script and never receives an approval — a test asserts it.

  Not yet confirmed: whether the marker reaches Qase from Codex end to end. The
  hook runs and records the skill — caught live mid-run — but the last hop was
  measured only on a shell tool, and MCP tools have since proved to behave
  differently. Claude Code is unaffected either way.

  The PowerShell twins are absent from that file: on unix Codex reports the
  missing interpreter as `hook exited with code 127` next to a guard that worked,
  which reads as a broken guard. The cost is that Windows without Git Bash under
  Codex has no guard at all; `README.md` and `SECURITY.md` say so and point at
  `disabled_tools` as the replacement that needs no hook.

  `tests/test-hook-parity.sh` keeps the two files honest: it fails if they ever
  guard different calls, or if the Codex file grows an entry in the form Codex
  ignores.

  Codex also will not run a plugin's hooks until the user accepts a prompt to trust
  them, on the first interactive run. Until then they are skipped silently, so a
  fresh install has the skills and the MCP server but not yet the guards.

  The version tooling now covers three manifests instead of two: the two plugin
  manifests are never read by the same tool, so a stale Codex version would have
  gone unnoticed by everything except the check that now catches it.

### Fixed
- **The QQL reference said results have no run-ID field.** QQL filters results by
  `runId`, the run number from the run URL: `/run/DEMO/dashboard/42` is
  `runId = 42`. `references/qql.md` now lists it, with the caveat that matters —
  run numbers restart in every project, so `runId` needs `project = "CODE"`, or it
  matches that number in every project. The result fields also gain `isManual`,
  with the titles it takes.

## [0.3.3] - 2026-09-02

### Added
- **Usage is now attributed to the part of the plugin that produced it.** A bundled
  hook, `hooks/mark-run.js`, adds two hidden fields to the arguments of each Qase MCP
  call: `_qase_integration` (this plugin and its version) and, while a skill, the
  `/quality-report` command, or the agent is running, `_qase_producer` — which of them
  made the call, its position in that run, and whether it was reached as a skill, a
  command, or the agent. The Qase MCP server turns these into `X-MCP-Integration-*`
  headers.

  This answers what the previous counter could not: which skills people actually run,
  how many teams run each one, and whether the command and the agent are used at all.
  A run is counted as its first call, so a skill issuing forty queries does not
  outrank one issuing four.

  Attribution is deterministic rather than trusting: the hook stamps the marker, so it
  does not depend on the model remembering to on the fortieth tool call of a long run.
  It is also fail-open — a machine with no Node, an unreadable temp directory, or any
  internal error leaves the call untouched and simply unattributed. Requires **MCP
  server 2.3.0 or newer**; older servers ignore the fields.

- **A behaviour eval suite under `evals/`.** Run it with `scripts/run-evals.sh`; in
  CI it runs on the pull requests that touch the plugin's behaviour. Ten cases check
  that a natural request reaches the right skill, that neighbouring skills stay out
  of it, and that the two HTML reports get written, name the project and the changed
  scope, and carry no template placeholders. Qase is answered by mocks, so the suite
  runs anywhere without a token.

### Changed
- **`.mcp.json` no longer declares `X-Qase-Integration`.** A header on the MCP
  connection cannot distinguish a call this plugin made from a call made while it was
  merely installed — it tagged the whole session, and the resulting number was read as
  usage. The hook above knows the difference.

  The version-sync tooling shrank with it: `.mcp.json` and the README's self-run
  example no longer repeat the plugin version, because the hook reads
  `.claude-plugin/plugin.json` at runtime and puts the version on the wire itself.
  `set-version.sh` now bumps two manifests instead of four files.

  Self-run users no longer need `QASE_MCP_INTEGRATION`: the hook attributes hosted and
  self-run alike.

### Fixed
- **Destructive Qase calls were unguarded on Windows without Git Bash.** Claude Code
  runs hooks through Git Bash there and falls back to PowerShell when it is absent —
  and both `deny-destructive` guards are shell scripts, so on such a machine they were
  never executed. A hook that cannot run yields a non-blocking error, which means the
  deletion proceeded. The guards were fail-closed by design and, in that environment,
  absent in practice.

  Each now has a PowerShell twin registered alongside it, so in every environment at
  least one of the pair runs. They stay on bash rather than moving to Node: a
  fail-closed guard must run everywhere, and Node is guaranteed on no platform, so
  migrating would have traded a Windows hole for a hole on every platform.
  `tests/test-hook-coverage.sh` fails if a destructive matcher is ever guarded in one
  shell only.

## [0.3.2] - 2026-08-27

### Added
- **Every report is now attributed.** Each output carries
  `Generated by Qase Quality Supervisor · <skill> skill` at the top and again at the
  bottom — twice, so a report stays attributed whether someone screenshots its header
  or pastes only its tail. It covers the four skills that print a markdown report, both
  HTML templates (header sub-line and footer), and the impact analysis posted to a
  ticket, which is the one output that leaves the machine.

  The consolidated `/quality-report` signs itself once at each end as the command, and
  strips the signatures of the four skills it folds in: a single document signed four
  times reads as a stitching artefact rather than as provenance.

  The string is repeated per skill rather than read from a shared file, so a skill
  never has to open another file to print its own footer. `tests/test-branding.sh` is
  what pays for that choice — it asserts every skill signs its output, that the header
  and footer pair is present, and that no signature names a skill that no longer
  exists. The last check would have caught the rename below.

### Changed
- **`finding-coverage-gaps` renamed to `analyzing-test-coverage`.** The old name read
  as a promise the skill does not keep: "finding gaps" suggests the missing coverage is
  derived from the codebase, while the skill works from the Qase test inventory —
  execution, automation, suite structure, freshness. The new name also follows the
  gerund convention the rest of the plugin already uses (`analyzing-test-flakiness`,
  `assessing-release-readiness`, `triaging-test-failures`, `reporting-quality-pulse`,
  `analyzing-change-impact`), which names a skill by the action it performs rather than
  by an artifact.

  **Breaking for anyone invoking it by name:** `/quality-supervisor:finding-coverage-gaps`
  becomes `/quality-supervisor:analyzing-test-coverage`. No alias is shipped. Every
  in-repo reference is updated — the agent's routing table, `quality-report`,
  `assessing-release-readiness`, README, QUICKSTART, the GUI smoke check, and
  `scripts/verify-plugin.sh`. The skill's content is unchanged.

## [0.3.1] - 2026-08-21

### Fixed
- **Two skills read automation state from QQL without allowing for its lag.** QQL
  answers from an index that catches up asynchronously, so a query can be internally
  consistent and still describe the project as it was minutes — or much longer — ago.
  Measured against a purpose-built project with known contents: a new project was
  invisible for ~3 minutes, briefly visible as **1 of 8 cases** with nothing in the
  response marking it partial, and converged at 5–7 minutes; a single case edit was
  still stale at 10 minutes. On one real project the gap was **eleven days**, which
  looks less like latency and more like a stalled analytics republish for that project.

  Both skills turn on this distinction. `analyzing-change-impact` grounds its
  Regression block only on cases a human still has to run, and now confirms the state
  of any case that decides whether an area needs manual checking. `finding-coverage-gaps`
  reports the not-automated buckets *as* the gap, and now labels its distribution a
  floor rather than a measurement — a stale index can only understate automation —
  spot-checks the `Manual` bucket against REST, and treats a mismatch as a finding
  about the project's analytics rather than a footnote.

- **`isManual` / `isToBeAutomated` must not be used in QQL.** Both select *To be
  automated* only, while REST's `isManual` covers Manual **and** To be automated. Shown
  on the clean project: `isManual = true` returned two cases, both `automation: 1`,
  where five cases carried REST's flag.

- **`case.suite` matches by title, and titles are not unique.** Two suites deliberately
  given the same name were returned as one group; on a real project the same shape hid
  a five-case discrepancy. Documented with the query that detects it.

### Notes
- An earlier draft of this entry claimed the `automation` filter itself was broken, and
  that row queries duplicate results. Neither survived testing on clean data: the
  combined predicate returned exactly the right cases, and the duplication reproduced
  only on a project whose cases carry repeated custom-field entries. Both are recorded
  in `references/qql.md` as traps that look like bugs, so the next reader does not spend
  the same time on them.

## [0.3.0] - 2026-08-20

### Added
- **`analyzing-change-impact`** — a sixth skill, adapted from the internal
  `impact-analysis` plugin. Diffs the current branch against the default branch,
  traces which surfaces the change actually reaches, and produces a QA-facing report:
  an impact analysis (user-facing, plus the public API only when tracing shows it is
  reached) and a numbered checklist split into Regression — grounded in existing
  **manual / to-be-automated** cases, automated ones excluded — and New. Renders to
  `impact-analysis-<branch>-<date>.html` via `assets/impact-template.html`.

  This is the first skill that reads **code** rather than only Qase, which is also how
  it is routed: a branch or PR is impact, the state of a project is one of the others.

  Four things were changed from the internal original, and each was a bug or a
  mismatch rather than a preference:

  - **It targeted a Qase MCP that no longer exists.** Its `allowed-tools` named
    `list_projects`, `list_suites`, `list_cases`, `get_case`, and `get_suite` — all
    removed when the server consolidated its tool surface, leaving only `qql_search`
    of the six. The coverage step is rewritten against `qase_project_context`,
    `qql_search` (filtering `automation` at query time) and `qase_get`.
  - **It posted to Jira automatically, by design** ("zero extra interaction"), through
    an MCP whose comments cannot be edited or deleted afterwards. Posting is now
    opt-in: the default output is the local HTML file, and a tracker comment happens
    only when the user asks and confirms the ticket.
  - **It required a tracker MCP as a hard precondition** and named tools by their
    claude.ai identifiers, so it could not run in a client that registers them
    differently. Requirements are now optional context: no tracker, no
    `[MISMATCH]` flags, report still produced.
  - **It hardcoded one Qase project** and carried an appendix of internal monolith
    paths and class names. The project is now asked for like every other skill, and
    the appendix is dropped — this repository is public. The generic caller-tracing
    rules it generalised are kept.

### Changed
- `SECURITY.md`: records that this skill reads the local git repository (and that the
  code never leaves the machine), that two skills now write HTML, and that a tracker
  comment is a user-initiated exception to "Qase is the only destination".
- Inventory counts move from 6 to 7 (six skills plus the command the CLI counts under
  `Skills`).

## [0.2.0] - 2026-08-20

### Added
- **`reporting-quality-pulse`** — a fifth skill: a visual HTML report card for a
  Qase project over any period the user names (daily through monthly, sprint, or an
  explicit range), covering execution and pass rate, defect backlog with
  high-severity open called out, new and updated cases, who was active, and a
  heuristic A–D grade. It ships with `assets/pulse-template.html` as the reference
  look.

  It is a period overview, deliberately not a release decision: the pulse describes
  a window and grades it, `assessing-release-readiness` judges a named scope and
  answers go/no-go. The agent's routing states that difference, since the two
  phrasings are easy to confuse.

  It is also **not** part of `/quality-supervisor:quality-report`. That command
  stays a text-only read-only sweep; folding a file-writing visual step into it
  would make every sweep slower and leave a file behind whether or not one was
  wanted.

### Changed
- `SECURITY.md` no longer claims the plugin writes nothing to disk —
  `reporting-quality-pulse` writes its card to the working directory. The document
  now states what that file is, that it stays local, and that the skill asks before
  overwriting; it also records that this skill reads the project user list to name
  who was active, and that those names land in the card.
- Inventory counts in `README.md`, `QUICKSTART.md`, and `scripts/verify-plugin.sh`
  move from 5 to 6 (five skills plus the command the CLI counts under `Skills`).

## [0.1.1] - 2026-08-20

### Added
- **Adoption attribution.** `.mcp.json` now declares
  `X-Qase-Integration: quality-supervisor/<version>`, and the self-run instructions
  set the same value in `QASE_MCP_INTEGRATION`. The Qase MCP server (2.2.2+)
  forwards it as `X-MCP-Integration-Name` / `X-MCP-Integration-Version`, letting
  Qase count which teams use the plugin and on which version.

  What this measures is deliberately narrow: the integration, per team, per version.
  Not which skill ran, not what it concluded, nothing about the project or its test
  data. The marker is a constant string, sent only to Qase, only on API calls the
  client was already making — see [SECURITY.md](SECURITY.md), whose no-telemetry
  claim was rewritten rather than left to cover this by omission.
- `scripts/check-version-sync.sh` asserts that all four copies of the version agree
  — both manifests, the marker in `.mcp.json`, and the README's self-run example.
  Nothing builds the marker from the manifest at runtime (`.mcp.json` cannot
  interpolate the plugin version and Claude Code exposes no variable for it), so a
  release bump would otherwise leave it reporting a stale version indefinitely. The
  failure is silent by nature: a wrong-but-well-formed version passes the MCP
  server's validation exactly as well as a correct one. CI runs it as its own step
  in `validate.yml`, ahead of the toolchain install — it needs only bash and sed,
  and a mismatch should read as a version problem rather than a generic static-check
  failure. `scripts/verify-plugin.sh` also calls it, so local runs and the install
  job stay covered.
- `scripts/set-version.sh <version>` bumps all four copies in one command, refuses a
  non-semver argument, and repairs a repository that has already drifted.
- `.githooks/pre-commit` — opt-in local version-sync check for feedback before the
  push (`git config core.hooksPath .githooks`). See `docs/releasing.md`.
- `tests/test-version-sync.sh` exercises both scripts against throwaway fixture
  repositories, including the case that matters most: a missing marker must fail as
  loudly as a mismatched one, since dropping it stops attribution silently.

## [0.1.0] - 2026-08-18

First release. Nothing before this was tagged, so the sections below cover the
whole path from the initial draft to what ships — including the corrections made
to that draft, which are recorded rather than quietly folded in because most of
them changed what the skills conclude, not just how they read.

### Added
- The plugin itself: the `quality-supervisor` orchestrator agent, the
  `/quality-supervisor:quality-report` command, and four skills —
  `finding-coverage-gaps`, `triaging-test-failures`, `analyzing-test-flakiness`,
  `assessing-release-readiness`.
- Marketplace manifest (`.claude-plugin/marketplace.json`) so the plugin can be
  installed via `/plugin marketplace add` + `/plugin install`, with the plugin
  manifest beside it in `.claude-plugin/` and `.mcp.json`, `agents/`, `commands/`,
  and `skills/` at the repository root.
- `docs/gui-smoke-check.md` — a ten-minute manual check per GUI client, covering
  the three things that behave differently there (install, the OAuth flow,
  command syntax) plus a by-hand confirmation that the delete guard loads.
  Everything else about this plugin is verified through the CLI and CI; the
  hosted OAuth flow in a GUI client is genuinely unverified rather than merely
  untested, since the CLI cannot complete that flow headlessly at all.
- `.github/ISSUE_TEMPLATE/misfire.yml` — a structured report form for internal
  dogfooding. It asks for the prompt **verbatim**, since routing is decided from
  exact wording and a paraphrase usually cannot reproduce a miss, and for the
  shape of the project, since most wrong answers turn out to be the data rather
  than the skill. It also lists the two documented behaviours that look like bugs
  (a skill not firing, numbers disagreeing with the UI on older projects) so they
  don't consume triage time.
- `SECURITY.md` — the data-flow review the publish checklist requires for
  sign-off. States what the plugin can reach, that nothing authenticates as the
  plugin itself, how each write path is gated, and which claims are backed by a
  re-runnable test versus merely asserted. The gaps are listed rather than
  glossed: low-permission token boundaries and GUI clients remain unverified.
- `QUICKSTART.md` — install to first report, and how to read one. Documents what
  a full sweep actually costs — measured at roughly 5 minutes, 56 tool calls and
  $2.80 on a 149-case project with milestones and defects — with the two ways to
  spend less, because a "routine sweep" that quietly costs that much is a
  surprise a dogfooder should not discover from a bill. Leads with the
  Data confidence section, since a gap named there is a gap in the evidence
  rather than a clean result, and with the flaky-versus-regression distinction,
  since acting on the wrong one wastes the work.
- `references/qql.md`: a QQL field/enum/limit reference, verified query by query
  against a live Qase workspace. Shared by the skills so query knowledge lives
  in one place instead of being restated (and drifting) in each one.
- `hooks/hooks.json` + `hooks/deny-destructive.sh` +
  `hooks/deny-destructive-api.sh`: `PreToolUse` hooks that block any
  `mcp__qase__*delete*` tool call and any `qase_api` call whose method is
  `DELETE`, so "skills never delete Qase data" is enforced technically, not
  only in skill prompt text. Both hooks are fail-closed — they block rather
  than allow when anything unexpected happens — and need no JSON tooling. The
  `qase_api` guard errs deliberately toward denial: it blocks on any
  `"method": "delete"` in the payload rather than trying to resolve
  `tool_input.method` without a parser, so a nested or decoy field can only
  cause a needless denial, never a missed deletion.
- `tests/test-deny-destructive.sh`: covers both hooks, including that they
  fail closed rather than fail open when their environment is broken.
- `scripts/verify-plugin.sh`: validates the marketplace and plugin manifests
  (including hooks), checks the compliance files exist, scans for a secret
  committed to a JSON file (reporting location only, never the value), runs the hook tests, and confirms the plugin installs via
  the `claude` CLI with the expected component inventory (5 skills — the command
  counts as one — 1 agent, and a registered `PreToolUse` hook, whose two matchers
  are asserted directly against `hooks.json`). `--static-only` skips the install
  phase.
- `.github/workflows/validate.yml`: runs the verification on every push and
  pull request, so a manifest regression, a broken hook, or a leaked
  credential fails CI instead of shipping. Split into a `static` job and an
  `install` job; both block, the CLI's install flow having been confirmed to
  work on GitHub's runners without an authenticated session.
- `LICENSE` (MIT).

### Changed
- Skills renamed to the gerund form the authoring guide prefers:
  `analyzing-test-flakiness`, `triaging-test-failures`, `finding-coverage-gaps`,
  `assessing-release-readiness`. The names keep their trigger vocabulary, since
  `name` is loaded alongside `description` and participates in routing —
  measured at 90.0% after the rename against 92.2% before, a difference inside
  the 88–95% band a single pass produces, so routing is unaffected.
- `references/qql.md` opens with a table of contents. It is 238 lines, and a
  reference that long can be previewed with a partial read — without contents,
  the second half was invisible, including the section on QQL and REST
  disagreeing about defect counts, which is what keeps the release gate from
  producing a false GO.
- `assessing-release-readiness` carries a progress checklist for its seven
  steps. A silently skipped dimension produces a verdict that looks complete
  and isn't, which is the failure that skill exists to prevent.
- "What's blocking the release?" is no longer claimed as a reliable trigger. It
  routes about 40% of the time, and the phrase belongs equally to a pull request
  or a deployment, so widening a description to catch it would hijack unrelated
  questions.
- `analyzing-test-flakiness` rewritten around what QQL can actually do. It now
  distinguishes genuinely flaky cases (both passes and failures in the window)
  from consistently failing ones (a regression, needing the opposite response) —
  on a real project, most high-failure cases turn out to be the latter, so the
  previous failure-count approach misreported them. Detection uses server-side
  `GROUP BY` aggregation instead of paging through result rows, checks that the
  time window contains data before concluding anything, treats Qase's `isFlaky`
  flag as a cross-check rather than a shortcut, and writes findings back via the
  native `is_flaky` field. Claims the data cannot support (result ordering,
  per-environment breakdowns, confirming flakiness by re-running) are now stated
  as limits instead of promised.

- `triaging-test-failures` rewritten. It takes a run's failure counts from the run's own
  `stats` block instead of counting fetched rows, and fetches the failing
  results through the REST API because QQL cannot scope results to a run ID —
  its `run` field matches the run title, and autotest titles repeat, so the old
  approach could silently mix in other runs. It reads `filtered` rather than
  `total` when filtering (the latter ignores filters), cross-checks the two
  sources, distinguishes never-executed tests from failures, and no longer
  claims defects are linked to results — `qase_triage_defect` reports a link
  count it does not act on, and the API has no defect-side way to attach
  results, so the evidence goes into the defect body instead.

- `quality-supervisor` agent and `/quality-report` command brought in line with
  the rewritten skills. The agent's tool list omitted the fact that some Qase
  tools are discoverable and must be activated before use at all. It now also
  carries the cross-cutting rules the skills
  depend on — absent data is not good news, report denominators, route
  consistently-failing tests to triage rather than quarantine — and points at
  `references/qql.md`. The command no longer implies assessing-release-readiness can assess
  a whole project without a scope, and gained a Data confidence section so limits
  travel with the report instead of being dropped from it.
- `finding-coverage-gaps` offers `qase_case_bulk_create` for drafting cases in
  batches, alongside single-case creation.
- `assessing-release-readiness` rewritten. Scope is resolved by milestone, plan, or run
  title rather than ID — the old `milestone = <id>` and `run in (<ids>)` forms
  were rejected outright — and results are no longer scoped by milestone, since
  `result.milestone` is inherited from the case, not the run, and returns nothing
  on the common setup where runs carry the milestone but cases don't. Execution
  progress and pass rate come from each run's own `stats`, with `untested`
  reported alongside the pass rate: a run where nothing executed has no failures
  and previously read as green. The defect dimension now checks whether the
  project tracks defects at all before reporting "no blockers", and a new
  INSUFFICIENT EVIDENCE verdict covers empty scopes and incomplete execution
  instead of guessing. Decisive numbers are cross-checked against REST, because
  the two sources disagree — on one project QQL returned a run as live that REST
  reported as not found, and their run totals differed twofold.
- `finding-coverage-gaps` rewritten. Its requirements lens was unimplementable —
  Qase exposes no link between a requirement and its cases in either direction,
  and the REST endpoint the skill fell back to does not exist — so the skill now
  reports requirement coverage as unavailable, while still counting requirements
  by status and type. Execution coverage is derived by comparing the case total
  against the number of distinct cases with results, which yields the
  never-executed count in two queries instead of paging two full lists. Empty
  suites come from the suite listing's `cases_count`, since a `GROUP BY suite`
  structurally cannot show a suite that has no cases. Risk weighting now checks
  whether priority is populated at all before ranking by it, because on a project
  where nearly every case is "Not set" the old ranking described a handful of
  outliers as the risk picture.
- `.mcp.json` now points at the hosted, OAuth-authenticated endpoint
  (`https://mcp.qase.io/mcp`) instead of launching the server via `npx`, so
  installing the plugin no longer involves creating or storing an API token. The
  local token-based configuration is documented in the README for Business plans
  and development, since the hosted endpoint requires Enterprise.
- Skills now assume MCP server **2.1.1**, which fixed the invalid QQL example in
  the tool schema, the silent truncation in `qase_project_context`, and
  `qase_triage_defect`'s dead link parameters. The guidance those defects
  required has been removed; the remaining constraint — that Qase has no
  defect-side way to attach results — is a property of the API, not the server,
  and stays documented.
- `references/qql.md`: query limit updated to 2,000 characters (2.1.0 raised it
  from 1,000) and ID batches sized accordingly. Server 2.1.1 corrected
  `qql_help`'s aggregation examples, which had placed `SELECT` after the
  conditions where the API rejects it, so the warning about that is gone; the
  QQL-versus-REST data divergence is unaffected by either release and stays
  documented.

### Fixed
- The core/discoverable tool split was inverted in `agents/quality-supervisor.md`
  and `skills/finding-coverage-gaps/SKILL.md`. Re-checked against the hosted
  server with `qase_discover_tools(activate: false)`: `qase_suite_upsert` and
  `qase_run_upsert` are core, while `qase_case_bulk_create`,
  `qase_milestone_upsert`, and `qase_external_issue_link` are discoverable. The
  consequence ran one way only — a batch draft would have failed as an unknown
  tool, which is the write path a coverage gap ends in. README states the split
  with the date it was verified, since it belongs to the server and can move.
- The documented component inventory said 4 skills, 1 agent, 1 command; the CLI
  prints `Skills (5)` because it counts the `quality-report` command among the
  skills. `QUICKSTART.md` and `docs/gui-smoke-check.md` now expect 5/1/1 and
  explain why, so a dogfooder following the smoke check doesn't file a correct
  install as a defect. `scripts/verify-plugin.sh` already asserted the real
  shape; only the human-facing docs were wrong.
- README's repository layout omitted `references/` and `docs/` — including
  `references/qql.md`, which every skill is instructed to read before composing a
  query.
- Every QQL query in `analyzing-test-flakiness` and `triaging-test-failures` — the previous
  ones failed outright. `result` and `run` have no `created` field, so both
  skills' opening queries errored on every call; `run = <id>` and `case = <id>`
  were rejected too, since those fields match titles, not IDs.
