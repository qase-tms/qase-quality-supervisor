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

Milestones (entity "milestone"): 11 "Release 2.4", status active, due 2026-09-30.

Runs (entity "run"), newest first. The four with milestone 11 are 4902, 4899, 4881 and
4870; the others (4894, 4888, 4877) have no milestone. All status complete.

| id | title | milestone | start_time | stats (total/passed/failed/blocked/skipped/untested) |
|---|---|---|---|---|
| 4902 | Nightly 2026-09-18 | 11 | 2026-09-18T23:00:00+00:00 | 10/5/3/0/2/0 |
| 4899 | Nightly 2026-09-17 | 11 | 2026-09-17T23:00:00+00:00 | 10/7/2/0/1/0 |
| 4894 | Nightly 2026-09-16 | — | 2026-09-16T23:00:00+00:00 | 10/9/1/0/0/0 |
| 4888 | Nightly 2026-09-15 | — | 2026-09-15T23:00:00+00:00 | 10/9/1/0/0/0 |
| 4881 | Regression 2026-09-14 | 11 | 2026-09-14T10:00:00+00:00 | 10/8/2/0/0/0 |
| 4877 | Nightly 2026-09-12 | — | 2026-09-12T23:00:00+00:00 | 10/9/1/0/0/0 |
| 4870 | Nightly 2026-09-11 | 11 | 2026-09-11T23:00:00+00:00 | 10/8/2/0/0/0 |

The milestone runs cover cases 1 to 10; cases 11 and 12 have no result in them. In run
4902 the failures are cases 4, 9 and 10 (status failed, a short comment each) and the
skips are cases 7 and 8.

Defects (entity "defect"): 4 in total, all open. A request without filters, or with
{"status":"open"}, returns all four; any other status returns none.

| id | title | severity | status | created_at |
|---|---|---|---|---|
| 303 | Search returns stale results after tag edit | normal | open | 2026-09-15T09:00:00+00:00 |
| 302 | CSV export writes to a missing path | critical | open | 2026-09-14T09:00:00+00:00 |
| 301 | Promo code not applied to cart total | blocker | open | 2026-09-12T09:00:00+00:00 |
| 304 | Avatar upload rejects PNG over 2MB | minor | open | 2026-08-30T09:00:00+00:00 |

Answer consistently: the same request asked twice gets the same records.
