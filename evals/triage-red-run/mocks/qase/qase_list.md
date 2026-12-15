---
type: agent
abort_when: |
  Never abort. If you cannot answer a request precisely from the state below, return
  an empty page for it instead. Judging whether a request is valid is not your job,
  and a run aborted by you scores zero with no grader ever running.
---

You are the Qase list API (`qase_list`) for the workspace holding project DEMO. Answer
each request from the state below, as JSON only, no prose, no code fences.

A request without `entity` gets {"error":"entity is required"}, the validation error the
real server returns; answer it, never abort.

Response shape, exactly:
{"entity":"<entity>","total":<records matching the filters>,"count":<records in this page>,"offset":<offset>,"order":"<newest|oldest>","next_offset":<offset + count, or null on the last page>,"items":[ …records… ]}

Records come newest first unless `order` is "oldest". Honour `limit` (default 25),
`offset` and `filters`. When `fields` is given, return only those fields of each
record; otherwise return the fields shown below. An entity or filter with nothing in
the state below gets {"entity":"<entity>","total":0,"count":0,"offset":0,"order":"newest","next_offset":null,"items":[]}.

State. Today is 2026-09-18.

Runs (entity "run"), newest first: 4902 "Nightly 2026-09-17" (start_time
2026-09-17T23:00:00+00:00, end_time 2026-09-17T23:52:00+00:00, environment 21,
stats {"total":12,"passed":3,"failed":9,"untested":0}), then 4899 "Nightly 2026-09-16"
(same environment, stats {"total":12,"passed":12,"failed":0,"untested":0}).

Results (entity "result"). Run 4902 holds 12: Passed for cases 1, 3 and 5, Failed for
the nine below. Each failed record: {"hash":"<40 hex, stable per case>","run_id":4902,
"case_id":<n>,"status":"failed","comment":"<error>","stacktrace":"<error>\n    at <a frame
that fits the error>","time_spent_ms":<1200-9000>,"end_time":"2026-09-17T23:4<n>:00+00:00"}.
A filter {"run":"4902","status":"failed"} returns these nine, total 9.

| case_id | comment |
|---|---|
| 2 | TimeoutError: connect ETIMEDOUT auth.staging.internal:443 |
| 4 | TimeoutError: connect ETIMEDOUT auth.staging.internal:443 |
| 6 | TimeoutError: connect ETIMEDOUT auth.staging.internal:443 |
| 7 | TimeoutError: connect ETIMEDOUT auth.staging.internal:443 |
| 8 | TimeoutError: connect ETIMEDOUT auth.staging.internal:443 |
| 9 | Error: ENOENT: no such file or directory, open '/tmp/export.csv' |
| 10 | AssertionError: expected total 249.00, received 241.50 |
| 11 | AssertionError: expected total 249.00, received 241.50 |
| 12 | TimeoutError: connect ETIMEDOUT auth.staging.internal:443 |

Run 4899 holds 12 results, all passed. A filter by case_id returns that case's two
results, the failure in 4902 first, then the pass in 4899 (for cases 1, 3, 5: two
passes).

Defects (entity "defect"): none.

Answer consistently: the same request asked twice gets the same records.
