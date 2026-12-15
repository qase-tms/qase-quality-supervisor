# Data sources — what the audit reads, as verified

Checked against live Qase workspaces on Qase MCP 3.5.4 in December 2026. A wrong field
name or filter is a hard error, not an empty result, so copy these forms rather than
improvising.

## Contents

- The defect
- One result by hash
- Cases linked to a Jira issue
- Runs
- Results in the release window
- What the API cannot give back

## The defect

```
qase_get {entity: "defect", code: "CODE", id: 3689, fields: ["*"]}
```

| Field | Meaning |
|---|---|
| `title`, `actual_result` | What broke; `actual_result` usually holds the steps to reproduce |
| `severity` | String: `blocker`, `critical`, `major`, `normal`, `minor`, `trivial`, `undefined` |
| `status` | `open`, `in_progress`, `resolved`, `invalid` |
| `created_at`, `resolved_at` | ISO timestamps |
| `runs` | Run IDs the defect was filed from, e.g. `[15]` |
| `results` | Result **hashes** the defect was filed from |
| `external_data` | A JSON **string**: `{"jira-cloud":{"key":"GTM-166","id":"55045",…}}`. Parse it; `{}` when unlinked |

`runs` and `results` are **left out of the response** when the defect has none, which
is the case for every defect filed by hand. Treat a missing field as an empty list.

## One result by hash

```
qase_get {entity: "result", code: "CODE", id: "<40-hex hash>", fields: ["*"]}
```

Returns `case_id`, `run_id`, `status`, `end_time`, `comment`, `is_api_result`,
`time_spent_ms`. `code` is required. This is the defect → result → case path.

## Cases linked to a Jira issue

```
qase_list {entity: "case", code: "CODE",
           filters: {"external_issues_type": "jira-cloud",
                     "external_issues_ids": ["GTM-166", "GTM-120"]},
           include: "external_issues"}
```

- `external_issues_type` is `jira-cloud` or `jira-server`.
- Several keys in one call. An empty page (`total: 0`) is the normal state of most
  projects, not evidence that no test exists.
- Added in Qase MCP 3.5.4. If an older server refuses the filter, fall back to the
  other paths and say the server is too old for this one.

`qase_get` on a case returns its external issues by default, plus `steps`,
`updated_at` and `created_at`.

## Runs

`qase_get {entity: "run", code, id}` and `qase_list {entity: "run", code}` return:

| Field | Meaning |
|---|---|
| `title` | Often carries the ticket key on teams that work that way (`"TMS-490 Schedule automated runs"`) |
| `start_time`, `end_time` | ISO timestamps; `end_time` is when the run was completed |
| `status_text` | `passed`, `failed`, `active`, `aborted` |
| `stats` | `total`, `untested`, `passed`, `failed`, `blocked`, `skipped`, … |
| `environment` | Object with `title` and `slug`, or `null` |
| `milestone` | Object or `null` |
| `external_issue` | The one Jira issue a run can be linked to; absent when none |

`qase_list` run filters: `search` (title), `status`, `milestone`, `environment`,
`from_start_time`, `to_start_time`.

In QQL, runs whose title carries a key. Count them before listing them, because each run
comes back in full:

```
SELECT (id, title, MIN(started), MAX(ended), COUNT(*)) entity = "run" and project = "CODE" and title ~ "GTM-169" GROUP BY id, title
```

Search by the full key, never by the project prefix alone: `title ~ "GTM-"` matched
511 runs on one project. Keys may appear in lower case in branch-named runs
(`gtm-169`); the match is case-insensitive.

## Results in the release window

Per run and case, from REST:

```
qase_list {entity: "result", code: "CODE", filters: {"run": "34017", "case_id": "3383"}, fields: ["*"]}
```

`qase_list` result filters: `status`, `run`, `case_id`, `member`, `api`,
`from_end_time`, `to_end_time`. **Always pass a run or a time range.** On a large
project an unfiltered result list fails with "At least 100100 results match", since
the API cannot page or count past 100,000.

Across several cases, from QQL:

```
entity = "result" and project = "CODE" and caseId in (101, 102) and ended >= now("-45d")
```

Rows come back in the REST shape (`run_id`, `case_id`, `status`, `end_time`), while
the query itself names the QQL fields (`caseId`, `runId`, `ended`). Convert dates to
`now("-Nd")` offsets; a literal date string fails on some instances.

## Aggregated responses

A `SELECT … GROUP BY` returns enum fields as integers (result `status`: 1 Passed,
2 Failed, 3 Blocked, 4 Retest, 5 Skipped) and a case `id` as the display key, a
**string** such as `"QTC-1450"`. Strip the project prefix before reusing it in
`caseId in (…)`, which takes numbers. Row queries return `id` as a number. A run grouped by `id` comes back as
`internal_id`.

A case row query returns every case in full, steps and custom fields included, and
`qql_search` takes no field list. Project with `SELECT (id, title, …) … GROUP BY` for
anything wider than a handful of cases.

## What the API cannot give back

| Gap | Consequence for the audit |
|---|---|
| Result history | An edit overwrites status and comment and moves `end_time`. A late result can be flagged, never restored. |
| Case history | Only `updated_at`. A case edited after the release can be flagged; its release-day steps cannot be read. |
| Who completed a run | Audit log only, not in the public API. "Who signed off" is out of scope. |
| Environment per result | Results carry none; use the run's `environment`. |
| Release date | Qase keeps none. The bug's Affects Version `releaseDate`, else the associated feature's fix version, the user, or the last release run's `end_time`. |
| Defect → Jira lookup | No filter finds a Qase defect by its Jira key. Ask for the defect ID. |
