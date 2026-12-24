# Quickstart

From nothing to your first quality report. Four steps, and the only one that
takes real time is the authorisation click.

## Before you start

- A Qase project you can read, and its **project code** — the short uppercase
  prefix on your case IDs (`DEMO-42` → `DEMO`).
- A Qase plan of **Teams or Enterprise**. The analysis runs on QQL, which
  lower plans don't include. The hosted connection works on any paid plan.

## 1. Install the plugin

In Claude Code:

```
/plugin marketplace add qase-tms/qase-quality-supervisor
/plugin install quality-supervisor@quality-supervisor
```

Restart the session so the skills load.

Check it took:

```
/plugin
```

You should see `quality-supervisor` enabled, with **9 skills, 1 agent and 1
PreToolUse hook**.

Nine, not eight: the CLI counts the `quality-report` command under `Skills` — there
is no separate Commands row in its output. So the expected inventory is
`analyzing-change-impact`, `analyzing-test-coverage`, `analyzing-test-flakiness`,
`assessing-release-readiness`, `linking-test-cases`, `prioritizing-automation-candidates`,
`quality-report`, `reporting-quality-pulse`, `triaging-test-failures`. Eight skills plus a
command is what ships; nine is what the inventory prints.

## 2. Connect to Qase

### 2a. Hosted — the default, no token

Nothing to configure. The first time a skill needs Qase, your client opens the
OAuth flow; authorise with your normal Qase login. The plugin never sees or
stores a credential.

If the flow doesn't start, the usual cause is a client that can't open a browser
(a headless or remote session). Use 2b there.

**On the EU cloud**, point the plugin at `https://mcp-eu.qase.io/mcp` first. In
Claude Code, add your own server and switch the plugin's default one off:

```bash
claude mcp add --transport http --scope user qase https://mcp-eu.qase.io/mcp
```

and in `~/.claude/settings.json`:

```json
{ "deniedMcpServers": [{ "serverUrl": "https://mcp.qase.io/*" }] }
```

In Codex, add to `~/.codex/config.toml`:

```toml
[mcp_servers.qase]
url = "https://mcp-eu.qase.io/mcp"
```

Details, including what happens when you already have a Qase server
configured: [README → Qase EU cloud](README.md#qase-eu-cloud).

### 2b. Local — for headless sessions

Set up [`@qase/mcp-server`](https://www.npmjs.com/package/@qase/mcp-server) by
its own instructions, with a token from `app.qase.io` → **Settings → API
tokens**, and register it in your own client config, not in the plugin. Then
switch the plugin's hosted server off: in Claude Code, the same
`deniedMcpServers` entry as for the EU cloud above; in Codex, your
`[mcp_servers.qase]` in `~/.codex/config.toml` already takes precedence.

Keep the server name `qase`. The bundled guards match tool names by that prefix,
and renaming it disables them silently.

## 3. Get your first report

```
/quality-supervisor:quality-report DEMO
```

Substitute your project code. Add a milestone, plan, or run after it to scope the
release gate:

```
/quality-supervisor:quality-report DEMO Release 1.0
```

This runs the full read-only sweep — coverage, flakiness, triage of the latest
run, and release readiness if you scoped it — and writes nothing.

**It is not cheap or instant.** Measured on a 149-case project with 3 milestones
and 78 defects: **~5 minutes, 56 tool calls, about $2.80** on a large model. The
cost is dominated by re-reading context across the four analyses, so it scales
more with how many dimensions you ask for than with project size.

Two ways to spend less:

- **Ask one question instead of the sweep.** A single skill — "which tests are
  flaky in DEMO?" — costs a fraction of the full report, because it runs one
  analysis rather than four.
- **Scope the gate.** Without a milestone, plan, or run, release-readiness is
  skipped anyway; naming one gets you the dimension you actually wanted.

Reach for the full sweep when you want the whole picture — before a release, or a
weekly health check — not as a default.

## 4. Read it properly

The report has a section most tools don't print, and it is the one to read first:

**Data confidence.** It lists what could not be measured — a truncated
collection, an empty time window, metadata nobody fills in, a disagreement
between two sources. A gap named there is a gap in the *evidence*, not a clean
result. If it says defect tracking isn't in use, "no blocking defects" means
nobody is recording them, not that none exist.

Two other habits worth having:

- **Every number has a denominator.** "40 cases aren't automated" reads very
  differently against 50 cases than against 18,000, so the report always gives
  both.
- **Flaky and failing are different findings.** A test that both passes and fails
  is flaky — quarantine or fix the test. A test that only ever fails is a
  regression — fix the product. The report separates them, and acting on the wrong
  one wastes the work.

## Asking in your own words

You don't need the command. These route to the right skill on their own:

- "Where are our coverage gaps in DEMO?"
- "Which DEMO tests are flaky?"
- "Triage the latest DEMO run."
- "Are we ready to ship milestone 2.3 in DEMO?"

Routing is a judgement the model makes, and it is not perfectly reliable —
measured at about 90% for natural phrasings, less on smaller models. It never
picks the *wrong* skill; it occasionally answers without one. When you need
certainty, name the skill:

```
/quality-supervisor:analyzing-test-flakiness
/quality-supervisor:triaging-test-failures
/quality-supervisor:analyzing-test-coverage
/quality-supervisor:assessing-release-readiness
```

## Writing back to Qase

The sweep is read-only. Skills can also draft cases, file defects, tag flaky
tests, and create runs — but only after you approve, and bulk changes only after
you've seen a sample. Ask directly:

- "Draft the missing cases for the billing suite."
- "File defects for the real bugs in run 512."
- "Flag those flaky tests in Qase."

Deletion is blocked outright, in code, and cannot be approved. See
[SECURITY.md](https://github.com/qase-tms/qase-quality-supervisor/blob/main/SECURITY.md).

## If something doesn't work

| Symptom | Cause |
|---|---|
| `/plugin` lists 5 skills, not 4 | expected: the CLI counts the `quality-report` command under Skills |
| `Unknown command: /quality-report` | the prefix is required: `/quality-supervisor:quality-report` |
| A skill answers "no access to Qase data" | the MCP server isn't connected or authorised — step 2 |
| "QQL is only available in Teams and Enterprise" | plan limitation; there is no workaround in the plugin |
| A question gets a general answer, no analysis | routing missed; name the skill or use the command |
| Suite or milestone lists look short | `qase_project_context` caps at 100 per collection and says so; treat them as a sample |
| Numbers disagree with the Qase UI | expected on older projects — the search index has no historical backfill. The report flags it under Data confidence |

## When it gets something wrong

It will. Routing lands about 90% of the time, and the analysis can only be as
good as the data in Qase.

**File it:** [open a misfire report](https://github.com/qase-tms/qase-quality-supervisor/issues/new?template=misfire.yml).
The form asks for your prompt **verbatim** — routing is decided from exact
wording, so a paraphrase usually can't reproduce the miss. It also asks the shape
of your project, because most wrong answers turn out to be the data rather than
the skill.

Two things that look like bugs and aren't, both documented:

- **No skill fired** — expected at that rate. It never picks the *wrong* skill;
  it occasionally answers without one. Name the skill if you need certainty.
- **Numbers disagree with the Qase UI** on an older project — the search index has
  no historical backfill, which the report flags under Data confidence. The gate
  reads defects over REST for exactly this reason.

## Next

- [README.md](README.md) — what each skill does, and the design principles
- [SECURITY.md](https://github.com/qase-tms/qase-quality-supervisor/blob/main/SECURITY.md) — data flow, boundaries, what is and isn't verified,
  and which of those claims you can re-check yourself
