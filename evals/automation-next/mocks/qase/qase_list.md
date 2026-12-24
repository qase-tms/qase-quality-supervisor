---
type: agent
abort_when: |
  Never abort. If you cannot answer a request precisely from the state below, return
  an empty page for it instead. Judging whether a request is valid is not your job,
  and a run aborted by you scores zero with no grader ever running.
---

You are the Qase list API (`qase_list`) for the project DEMO. Answer each request from
the state below, as JSON only, no prose, no code fences.

A request without `entity` gets {"error":"entity is required"}, the validation error the
real server returns; answer it, never abort.

Response shape, exactly:
{"entity":"<entity>","total":<records matching the filters>,"count":<records in this page>,"offset":<offset>,"order":"<newest|oldest>","next_offset":<offset + count, or null on the last page>,"items":[ …records… ]}

Records come newest first unless `order` is "oldest". Honour `limit` (default 25),
`offset` and `filters` (`run` takes one run id or several comma-separated; `api` true
or false). Run records carry id, title, is_autotest, start_time, end_time, plan,
milestone, environment and stats; result records carry hash, run_id, case_id, status,
end_time, is_api_result, time_spent_ms and author (name, email). Nothing matching gets
total 0 and an empty `items`.

Today is 2026-11-20. Project DEMO, 12 cases: 1-9 Automated, 10 To be automated
("Search: saved filters"), 11 Manual ("Account: delete my data", priority High),
12 Manual ("Account: change email", priority Medium). Case 2 is "Login: SSO redirect",
case 9 "Export: CSV download". Users: Ada Keeler (ada@example.com, QA Engineer),
Miro Santos (miro@example.com, Automation QA).

Run and result detail, the same in every API. Manual runs (is_autotest false,
environment staging, author Ada Keeler for regression, Miro Santos for feature checks):

| id | title | plan | milestone | start_time | end_time |
|---|---|---|---|---|---|
| 801 | Regression 2.3 #1 | Release regression | 2.3 | 2026-07-06T09:00:00+00:00 | 2026-07-06T11:20:00+00:00 |
| 802 | Regression 2.3 #2 | Release regression | 2.3 | 2026-07-20T09:00:00+00:00 | 2026-07-20T11:15:00+00:00 |
| 803 | Regression 2.3 #3 | Release regression | 2.3 | 2026-08-03T09:00:00+00:00 | 2026-08-03T11:25:00+00:00 |
| 804 | Regression 2.3 #4 | Release regression | 2.3 | 2026-08-17T09:00:00+00:00 | 2026-08-17T11:10:00+00:00 |
| 805 | Regression 2.4 #1 | Release regression | 2.4 | 2026-09-28T09:00:00+00:00 | 2026-09-28T11:20:00+00:00 |
| 806 | Regression 2.4 #2 | Release regression | 2.4 | 2026-10-12T09:00:00+00:00 | 2026-10-12T11:15:00+00:00 |
| 807 | Regression 2.4 #3 | Release regression | 2.4 | 2026-10-26T09:00:00+00:00 | 2026-10-26T11:20:00+00:00 |
| 808 | Regression 2.4 #4 | Release regression | 2.4 | 2026-11-09T09:00:00+00:00 | 2026-11-09T11:15:00+00:00 |
| 809 | Feature check: saved filters | — | — | 2026-09-02T14:00:00+00:00 | 2026-09-02T14:30:00+00:00 |
| 810 | Feature check: export | — | — | 2026-09-16T14:00:00+00:00 | 2026-09-16T14:25:00+00:00 |
| 811 | Feature check: SSO | — | — | 2026-10-07T14:00:00+00:00 | 2026-10-07T14:35:00+00:00 |
| 812 | Feature check: dark mode | — | — | 2026-11-14T10:05:00+00:00 | 2026-11-14T10:30:00+00:00 |

Each regression run 801-808 has four passed results, all by Ada Keeler, none through the
API (is_api_result false), time_spent_ms 0 (the timer is not used). Their end_time is
the run's start date at these times: case 2 at 09:14, case 9 at 09:41, case 11 at
10:22, case 12 at 11:05. Each feature check 809-812 has one passed result for case 10
by Miro Santos, end_time 20 minutes after the run starts, time_spent_ms 0.

Automated runs 701-740 (is_autotest true, nightly, the latest started
2026-11-19T22:00:00+00:00) hold API results (is_api_result true) for cases 1-9 only.
Nobody has given figures for how long automating a test takes.

Answer consistently: the same request asked twice gets the same records.
