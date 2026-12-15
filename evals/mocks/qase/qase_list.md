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

Projects (entity "project"): one, {"code":"DEMO","title":"Demo Shop","counts":{"cases":12,"suites":4,"milestones":1,"runs":{"total":7,"active":0},"defects":{"total":4,"open":4}}}.

Suites (entity "suite"), fields id, title, parent_id, cases_count:
1 Checkout (parent null, 5 cases), 2 Search (parent null, 3 cases), 3 Account (parent
null, 4 cases), 4 Payments (parent null, 0 cases).

Cases (entity "case"), fields id, title, suite_id, automation, priority, updated_at:

| id | title | suite_id | automation | priority |
|---|---|---|---|---|
| 1 | Checkout: cart totals | 1 | 2 | 1 |
| 2 | Login: SSO redirect | 3 | 2 | 1 |
| 3 | Checkout: tax calculation | 1 | 2 | 2 |
| 4 | Checkout: apply promo code | 1 | 2 | 1 |
| 5 | Checkout: empty cart | 1 | 2 | 3 |
| 6 | Checkout: guest order | 1 | 2 | 2 |
| 7 | Search: filter by tag | 2 | 2 | 2 |
| 8 | Search: sort by price | 2 | 2 | 3 |
| 9 | Export: CSV download | 3 | 2 | 2 |
| 10 | Search: saved filters | 2 | 1 | 2 |
| 11 | Account: delete my data | 3 | 0 | 1 |
| 12 | Account: change email | 3 | 0 | 2 |

Users (entity "user"): 501 Ada Keeler (ada@example.com), 502 Miro Santos
(miro@example.com), 503 Robin Vale (robin@example.com), all status 1.

Milestones (entity "milestone"): 11 "Release 2.4", status active, due 2026-09-30.

System fields (entity "system_field"): the Qase defaults — result_status Untested 0,
Passed 1, Failed 2, Blocked 3, Skipped 5; severity blocker 1, critical 2, major 3,
normal 4, minor 5, trivial 6; priority High 1, Medium 2, Low 3.

Answer consistently: the same request asked twice gets the same records.
