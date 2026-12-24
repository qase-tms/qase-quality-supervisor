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

State. Today is 2026-09-18; "the last week" is 2026-09-11 to 2026-09-18.

Projects (entity "project"): one, {"code":"DEMO","title":"Demo Shop"}.

Runs (entity "run"), newest first, all status complete, environment 21, user_id 502
(Miro Santos). Nothing older than 4870 exists in the window; the run before it is
4866 "Nightly 2026-09-10" (start_time 2026-09-10T23:00:00+00:00, stats total 30,
passed 28, failed 2).

| id | title | start_time | end_time | stats (total/passed/failed/blocked/skipped) |
|---|---|---|---|---|
| 4902 | Nightly 2026-09-18 | 2026-09-18T23:00:00+00:00 | 2026-09-18T23:52:00+00:00 | 31/26/4/0/1 |
| 4899 | Nightly 2026-09-17 | 2026-09-17T23:00:00+00:00 | 2026-09-17T23:47:00+00:00 | 30/26/3/1/0 |
| 4894 | Nightly 2026-09-16 | 2026-09-16T23:00:00+00:00 | 2026-09-16T23:39:00+00:00 | 30/27/3/0/0 |
| 4888 | Nightly 2026-09-15 | 2026-09-15T23:00:00+00:00 | 2026-09-15T23:44:00+00:00 | 30/27/2/0/1 |
| 4881 | Regression 2026-09-14 | 2026-09-14T10:00:00+00:00 | 2026-09-14T11:12:00+00:00 | 33/29/3/0/1 |
| 4877 | Nightly 2026-09-12 | 2026-09-12T23:00:00+00:00 | 2026-09-12T23:38:00+00:00 | 30/26/3/1/0 |
| 4870 | Nightly 2026-09-11 | 2026-09-11T23:00:00+00:00 | 2026-09-11T23:41:00+00:00 | 30/26/3/0/1 |

These total 214 results: 187 passed, 21 failed, 2 blocked, 4 skipped.

Defects (entity "defect"), all open, member_id 503 (Robin Vale) for 301 and 302, 501
for 303 and 305:

| id | title | severity | status | created_at |
|---|---|---|---|---|
| 305 | Avatar upload rejects PNG over 2MB | minor | open | 2026-09-16T09:00:00+00:00 |
| 303 | Search returns stale results after tag edit | normal | open | 2026-09-15T09:00:00+00:00 |
| 302 | CSV export writes to a missing path | critical | open | 2026-09-14T09:00:00+00:00 |
| 301 | Promo code not applied to cart total | blocker | open | 2026-09-12T09:00:00+00:00 |

Cases (entity "case"): 12 in total. Cases 10, 11 and 12 were created in the window
(created_at 2026-09-12, 2026-09-14, 2026-09-16), member_id 501 (Ada Keeler); cases 1
to 9 were created 2026-06-01, and 2, 4, 5, 7, 9 were updated in the window
(updated_at between 2026-09-12 and 2026-09-17), all by member 501.

Users (entity "user"): 501 Ada Keeler (QA Engineer), 502 Miro Santos (Automation QA),
503 Robin Vale (Engineering Manager).

Answer consistently: the same request asked twice gets the same records.
