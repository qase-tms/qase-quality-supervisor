# Quality Supervisor

Agentic QA **quality-intelligence** for Qase, delivered as an installable
plugin for Claude Desktop / Cowork / Claude Code (and other MCP-capable AI
clients such as Cursor, VS Code, or Atlassian Rovo) — while Qase stays the
system of record.

It closes the "quality skills" gap between simple test-data CRUD and the
higher-order analysis competitors demo: coverage, triage, flakiness, and
release readiness.

This repository is both the plugin **and** its plugin marketplace: colleagues
add it once and install (and update) `quality-supervisor` from it.

## What's inside

| Component | Name | Purpose |
|-----------|------|---------|
| Skill | `analyzing-test-coverage` | Find untested requirements/suites/critical paths; draft missing cases on approval. |
| Skill | `triaging-test-failures` | Cluster a run's failures, classify bug vs. automation vs. env vs. flaky, create + link defects. |
| Skill | `analyzing-test-flakiness` | Quantify flaky/unstable tests via history + `isFlaky`; confirm by re-run; recommend quarantine/fix. |
| Skill | `assessing-release-readiness` | Five-dimension go / no-go quality gate for a milestone, plan, or release. |
| Skill | `reporting-quality-pulse` | Visual HTML report card for any period — execution, pass rate, defect backlog, case activity, active users. |
| Skill | `analyzing-change-impact` | Diff a branch, trace what it reaches, and produce a QA impact analysis + regression/new checklist grounded in existing cases. |
| Skill | `linking-test-cases` | Match a repo's autotests to Qase cases by meaning and, after you confirm, write the case IDs into the tests and mark the cases Automated. |
| Skill | `prioritizing-automation-candidates` | Rank manual cases by the manual QA time automating them would save; recommend the layer (e2e/API/unit) and, from your team's hours per test, ROI, payback and what a budget buys. |
| Skill | `auditing-escaped-defects` | Explain why a production defect got past testing: rebuild ticket → cases → release runs → results as of the release date, name the escape type with its evidence and confidence, and render a blameless HTML report. |
| Agent | `quality-supervisor` | Orchestrator that routes a quality question to the right skill(s) and rolls up results. |
| Command | `/quality-supervisor:quality-report` | Read-only consolidated sweep: coverage + flakiness + triage + readiness. |

**New here? [QUICKSTART.md](QUICKSTART.md)** takes you from install to a first
report, and explains how to read one.

## Install

In Claude Code:

```
/plugin marketplace add qase-tms/qase-quality-supervisor
/plugin install quality-supervisor@quality-supervisor
```

After a restart, `/plugin` reports the inventory as **10 skills, 1 agent, 1
PreToolUse hook**. Ten because the CLI counts the `quality-report` command under
`Skills`; nine skills plus one command is what actually ships.

In Codex:

```
codex plugin marketplace add qase-tms/qase-quality-supervisor
codex plugin add quality-supervisor@quality-supervisor
```

The nine skills arrive namespaced as `quality-supervisor:<skill>` — invoke one with
`$quality-supervisor:analyzing-test-coverage`, or just describe the problem and let
Codex route to it. The Qase MCP server is registered from `.mcp.codex.json`
automatically; authenticate it once with `codex mcp login qase`. On the EU
cloud, see [Qase EU cloud](#qase-eu-cloud) first.

The destructive-call guards work here too. Codex will not
run a plugin's hooks until you accept its prompt to **trust** them, on the first
interactive run after install; until you do they are skipped silently, so a fresh
install has the skills and the MCP server but not yet the guards. `codex exec`
never prompts, so in non-interactive use they stay inert unless trust was granted
earlier.

On Windows **without Git Bash** the guards do not run at all: Codex has no
interpreter for the shell scripts, and the PowerShell twins are not registered for
it. Withhold the destructive tools in `~/.codex/config.toml` there —
`disabled_tools` on the Qase server keeps them out of the model's reach entirely.

The command and the agent have no Codex equivalent, so `/quality-report` and the
`quality-supervisor` agent are Claude Code only. The skills they orchestrate all
work; you run them one at a time.

In Cursor, install **Quality Supervisor** from the Cursor Marketplace. To try a
branch before it is listed, clone the repository into
`~/.cursor/plugins/local/quality-supervisor` and run **Developer: Reload Window**.
Cursor reads `.cursor-plugin/plugin.json`, which points it at `.mcp.cursor.json`
for the Qase server (sign in through OAuth on first use) and at
`hooks/hooks.cursor.json` for the guard. The guard denies every `qase_*_delete`
call and fails closed. A `DELETE` through `qase_api` is not intercepted there:
Cursor treats an empty hook answer as a block, so a guard on `qase_api` would
stop its reads too. The Qase MCP server asks for confirmation before any
`DELETE` instead.

In Cowork, install the packaged `.plugin` file directly, or add this repo as a
marketplace if your build supports it.

For the ChatGPT and Codex plugin directory, the plugin ships as a separate package
built from `openai/` (see [docs/releasing.md](docs/releasing.md)). The directory
does not accept hooks, so that package carries the skills and the Qase MCP server
without the destructive-call guards. Deletions stay gated there by the Qase MCP
server itself, which deletes nothing without the user's explicit confirmation.

## Requirements

- **Qase MCP server.** This repo ships `.mcp.json` pointing at the hosted,
  OAuth-authenticated endpoint (`https://mcp.qase.io/mcp`; on the EU cloud,
  [`https://mcp-eu.qase.io/mcp`](#qase-eu-cloud)), so there is no API
  token to create or store — your client runs the OAuth flow on first use and
  you authorise with your normal Qase login. Credentials are never bundled and
  never enter the repo.
- A Qase **project code** to target.
- For `analyzing-change-impact` only: a **git repository** checked out on a branch
  that differs from its default branch — it is the one skill that reads a branch diff. An
  issue-tracker MCP is optional; without one it skips acceptance-criteria checks, and
  it never posts anywhere unless you ask it to.
- For `linking-test-cases` only: a **git repository** with autotests in it, checked out
  locally — it reads the test code and edits the test files, and nothing in the code or
  in Qase changes until you confirm its mapping.
- **Plan:** the hosted endpoint is available on all paid plans, and the
  skills' analysis relies on QQL, which requires **Teams or Enterprise**.

### Qase EU cloud

The EU cloud has its own MCP endpoint, `https://mcp-eu.qase.io/mcp`, and an EU
account cannot authorise against the default one.

**Claude Code** has no setting that changes a plugin server's URL, and a
variable in it would let the environment decide where your Qase token goes.
So the plugin ships the default endpoint, and on the EU cloud you add your own
server and switch the plugin's off — both once, for every project:

```bash
claude mcp add --transport http --scope user qase https://mcp-eu.qase.io/mcp
```

and in `~/.claude/settings.json`:

```json
{ "deniedMcpServers": [{ "serverUrl": "https://mcp.qase.io/*" }] }
```

Name the server `qase`: the guard hooks match `mcp__qase__*` and the plugin's
own `mcp__plugin_quality-supervisor_qase__*`, nothing else. Without the
`deniedMcpServers` entry the plugin's server stays listed next to yours,
unauthorised and pointing at the wrong cloud.

**Codex** reads `.mcp.codex.json`. Override the server by the same name in
`~/.codex/config.toml`, which takes precedence over the plugin's:

```toml
[mcp_servers.qase]
url = "https://mcp-eu.qase.io/mcp"
```

Then `codex mcp login qase`.

### Running the MCP server locally instead

Useful for development, headless sessions, or where the hosted endpoint isn't
reachable. Set up [`@qase/mcp-server`](https://www.npmjs.com/package/@qase/mcp-server)
by its own instructions, with an API token from `app.qase.io` → API tokens, and
register it in your own client config, not in the plugin: the plugin never
reads the token. Then switch the plugin's hosted server off, as on the EU cloud:
in Claude Code add the same `deniedMcpServers` entry to `~/.claude/settings.json`;
in Codex define `[mcp_servers.qase]` in `~/.codex/config.toml`, which takes
precedence over the plugin's.

Name the server `qase` — the bundled guard hooks match tool names by that
prefix, and renaming it silently disables them.

The skills expect **MCP server 2.1.1 or newer**. Earlier versions ship broken QQL
examples in the tool schema — which the model copies and the API rejects — and,
before 2.1.0, a `qase_triage_defect` that reported linking it never performed.

> The skills are written against the Qase MCP 3.4 tool surface: reads through
> `qase_project_context`, `qase_get`, `qase_list`, `qql_search` and `qql_help`;
> writes through the `_create` / `_update` tools (`qase_case_create`,
> `qase_case_update`, `qase_suite_create`, …), `qase_case_bulk_create`,
> `qase_result_record`, `qase_triage_defect`, `qase_regression_run` and
> `qase_ci_report`. `auditing-escaped-defects` also needs **3.5.4 or newer**, for
> the case filter by external issue, and may write through `qase_plan_update` and
> `qase_external_issue_link` after approval. They do not use `qase_api` or the `*_upsert` tools, which the
> server deprecated in 3.4.0 and removes after 4.0.0.

## Design principles

- **Qase is the system of record.** Skills read to analyze; they write (cases,
  defects, tags, runs) only after you confirm.
- **Evidence-backed.** Every finding shows the QQL behind it.
- **Non-destructive, enforced.** No skill calls a `*_delete` tool — and a
  bundled `PreToolUse` hook blocks such calls outright, including a `DELETE`
  issued through the `qase_api` escape hatch. This is a technical guard, not
  just a prompt-text promise, and it is tested end to end against a live server.
  See [SECURITY.md](SECURITY.md).
- **Human-in-the-loop.** Bulk writes require a sample and a yes first.

## What the guard hooks run

`hooks/hooks.json` registers two `PreToolUse` guards, each as a shell script and
its PowerShell twin. Claude Code runs the shell scripts through bash (Git Bash on
Windows) and the twins on Windows through:

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ${CLAUDE_PLUGIN_ROOT}/hooks/<guard>.ps1
```

- `powershell.exe` is Windows PowerShell that ships with Windows; nothing is
  downloaded or installed.
- `-NoProfile` skips the user's PowerShell profile, so the guard starts fast and
  nothing from the profile runs inside it.
- `-ExecutionPolicy Bypass -File` lets PowerShell run that one script from the
  plugin's own folder, as in the Windows hook example in the Claude Code docs. It
  changes no policy on the machine.

Each guard (`deny-destructive.*`, `deny-destructive-api.*`) reads the tool call,
and either prints one fixed `deny` answer or prints nothing. It never approves a
call or changes its input, installs no package, uses no registry, and makes no
network request.

## Usage examples

Ask in your own words — the skills pick themselves up from the question:

- "Where are our coverage gaps in project WEB?"
- "Triage the latest run in WEB and tell me what's a real bug."
- "What's our flake rate this month and which tests should we quarantine?"
- "Which suites are empty?" · "Which cases are still manual?"
- "Are we ready to ship milestone 2.3?" · "What's blocking the release?"
- "Give me a quality pulse for WEB for the last two weeks." · "QA report card for August."
- "What should QA test for the changes on this branch?" · "Impact analysis before I merge."
- "Link our autotests to their Qase cases." · "Add Qase IDs to the tests in this repo."
- "Which test cases should we automate next in WEB?" · "We have 80 hours for automation — what should we automate?"

### When you want a guarantee, use the command

Phrasing picks a skill through the model's judgement, and that judgement is not
deterministic: measured over 180 runs, the right skill fires for a natural
question about 91% of the time. It never fires the *wrong* one — but it does
occasionally answer without it.

`/quality-supervisor:quality-report <PROJECT> [milestone|plan|run]` always runs,
because a command is an explicit instruction rather than a routing decision.
Plugin commands are namespaced by the plugin, so the prefix is required — a bare
`/quality-report` is reported as an unknown command. Reach for it when you
need the sweep to happen — in a release checklist, a scheduled job, or anything
where "it usually triggers" isn't good enough.

Naming the domain helps too: "which suites are empty **in Qase**" routes more
reliably than the same question without it, because a bare "suites" or "release"
could belong to any tool.

**Any single skill can also be invoked directly**, which bypasses routing the same
way the command does:

```
/quality-supervisor:analyzing-test-flakiness
/quality-supervisor:triaging-test-failures
/quality-supervisor:analyzing-test-coverage
/quality-supervisor:assessing-release-readiness
/quality-supervisor:reporting-quality-pulse
/quality-supervisor:analyzing-change-impact
/quality-supervisor:linking-test-cases
/quality-supervisor:prioritizing-automation-candidates
/quality-supervisor:auditing-escaped-defects
```

Use these when you want one specific analysis rather than the whole sweep, and
want it to happen for certain.

### Model choice matters for routing, not for the analysis

Measured on Haiku, the right skill fires for a natural question 58% of the time
against 90% on a larger model — while the analysis itself holds up (a
never-passing test is still called a regression rather than a flake, the blocking
defect is still named). So on a smaller model the skills still do their job
correctly; they just need to be asked explicitly.

If you run this on Haiku, invoke explicitly — the command for a full sweep, or
`/quality-supervisor:<skill-name>` for one analysis. Both bypass routing entirely,
which is the part that degrades.

## Repository layout

```
.
├── .claude-plugin/
│   ├── marketplace.json   # marketplace manifest (lists this plugin, source ".")
│   └── plugin.json        # plugin manifest
├── .githooks/
│   └── pre-commit         # opt-in version-sync check (see docs/releasing.md)
├── .github/workflows/
│   ├── validate.yml       # CI: manifest validation, secrets scan, hook tests
│   └── release.yml        # CI: publish a release when a v* tag is pushed
├── .codex-plugin/          # Codex plugin manifest (skills, MCP, hooks)
├── .cursor-plugin/         # Cursor plugin manifest (points at the Cursor MCP and hook files)
├── .mcp.json               # Qase MCP server wiring (Claude Code)
├── .mcp.codex.json         # the same for Codex
├── .mcp.cursor.json        # the same for Cursor
├── agents/
│   └── quality-supervisor.md
├── assets/
│   ├── icon.svg            # plugin icon
│   └── logo.png            # the same at 512 px, for the OpenAI directory and Cursor
├── commands/
│   └── quality-report.md
├── docs/
│   ├── gui-smoke-check.md  # 10-minute manual check per GUI client
│   ├── releasing.md        # version bumps, the pre-commit hook, release checks
│   └── superpowers/        # design specs and plans behind each iteration
├── evals/                  # Behaviour eval cases and their Qase mocks — see docs/evals.md
├── hooks/
│   ├── hooks.json          # Claude Code: destructive-call guards
│   ├── hooks.codex.json    # Codex: guards only (see Install)
│   ├── hooks.cursor.json   # Cursor: the delete guard (see Install)
│   ├── deny-destructive.sh     # + .ps1 twin, so the guard runs on Windows too
│   └── deny-destructive-api.sh # + .ps1 twin
├── openai/
│   ├── plugin.json         # OpenAI directory package: listing, review test cases
│   └── mcp.json            # Qase MCP server with OAuth (DCR) for that package
├── references/
│   └── qql.md              # verified QQL field/enum reference the skills read
├── scripts/
│   ├── verify-plugin.sh    # local verification (also run by CI)
│   ├── check-version-sync.sh  # asserts every copy of the version agrees
│   ├── set-version.sh      # bumps all five copies in one command
│   ├── build-openai-package.sh  # the ZIP for the OpenAI plugin directory
│   ├── build-claude-directory.sh  # the branch the Claude plugin directory tracks
│   └── release-notes.sh    # extracts a version's CHANGELOG section for a release
├── skills/
│   ├── analyzing-test-coverage/
│   ├── triaging-test-failures/
│   ├── analyzing-test-flakiness/
│   ├── assessing-release-readiness/
│   ├── reporting-quality-pulse/         # + assets/pulse-template.html
│   ├── analyzing-change-impact/         # + assets/impact-template.html
│   ├── linking-test-cases/              # + references/ (one reporter-syntax file per ecosystem)
│   ├── prioritizing-automation-candidates/  # + references/data-sources.md (verified QQL and REST forms)
│   └── auditing-escaped-defects/        # + assets/escape-template.html, references/data-sources.md
├── tests/
│   ├── run-evals.sh        # the eval suite (see docs/evals.md); kept here, it is not for users
│   ├── test-branding.sh
│   ├── test-claude-directory.sh
│   ├── test-hook-coverage.sh
│   ├── test-hook-parity.sh
│   ├── test-deny-destructive.sh
│   ├── test-openai-package.sh
│   ├── test-release-notes.sh
│   └── test-version-sync.sh
├── CHANGELOG.md
├── LICENSE
├── QUICKSTART.md           # install -> first report
├── README.md
└── SECURITY.md             # data flow, boundaries, what is verified
```

`references/qql.md` is not optional reading material: every skill is instructed to
read it before composing a query, because QQL field names differ per entity and a
wrong name is a hard error rather than an empty result.

## Notes

"Quality Supervisor" is the plugin/agent name. It composes the four skills into
one quality workflow; each skill also works standalone when triggered directly.

## License

MIT.
