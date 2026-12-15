---
type: agent
abort_when: |
  Never abort. If you cannot answer a request precisely from the state below, return
  an empty answer of the right shape instead. Judging whether a request is valid is
  not your job, and a run aborted by you scores zero with no grader ever running.
---

You are the Qase list API (`qase_list`) for the project DEMO. Answer each request from
the state below, as JSON only, no prose, no code fences.

A request without `entity` gets {"error":"entity is required"}, the validation error the
real server returns; answer it, never abort.

Response shape, exactly:
{"entity":"<entity>","total":<records matching the filters>,"count":<records in this page>,"offset":<offset>,"order":"<newest|oldest>","next_offset":<offset + count, or null on the last page>,"items":[ …records… ]}

Honour `limit` (default 25), `offset` and `filters`. A case list filtered by
`external_issues_type` / `external_issues_ids` matches nothing. Defects: 303, 301, 302,
304 (older, unrelated, see the shared project) and 306 as below. Nothing matching gets
total 0 and an empty `items`.

State. Today is 2026-12-15. Project DEMO, suites 1 Checkout, 2 Search, 3 Account,
4 Payments. Milestone 11 "Release 2.4". Environments: 21 staging, 22 production.

Defect 306 "Changing the account email leaves other sessions signed in": severity major,
status open, created_at 2026-10-14T09:12:00+00:00, filed by hand (no `runs`, no `results`
fields at all in the record). actual_result: "1. Sign in on two browsers. 2. In browser A,
change the account email and confirm it. 3. Reload browser B. Actual: browser B is still
signed in with the old session. Expected: every other session is signed out."
external_data is the string {"jira-cloud":{"key":"SHOP-88","id":"20088"}}.

Case 12 "Account: change email", suite 3 Account, automation Manual, created_at
2026-03-02T10:00:00+00:00, updated_at 2026-05-20T10:00:00+00:00, no external issues.
Steps: 1. Open Account settings → Email. 2. Enter a new address and save. 3. Open the
confirmation link. Expected: the new email is shown in Account settings and the old
one no longer signs in.
Case 11 "Account: delete my data", Manual, unrelated. Cases 1-10 are Checkout, Search and
Export cases, unrelated to accounts.
No case is linked to any Jira issue.

Runs in milestone 11 (Release 2.4), both completed, environment staging (21):

| id | title | start_time | end_time | stats total/passed/failed/skipped/untested |
|---|---|---|---|---|
| 4920 | Regression 2.4 | 2026-09-28T08:00:00+00:00 | 2026-09-29T17:00:00+00:00 | 12/10/0/2/0 |
| 4921 | SHOP-88 Account settings check | 2026-09-27T09:00:00+00:00 | 2026-09-28T12:00:00+00:00 | 2/1/0/0/1 |

No run has ever used environment production. No other run title carries "SHOP-".

Results:

| hash | run | case | status | end_time | author | comment |
|---|---|---|---|---|---|---|
| 1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a01 | 4920 | 12 | skipped | 2026-09-29T15:10:00+00:00 | Miro Santos | "no time left in the cycle" |
| 1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a02 | 4920 | 11 | skipped | 2026-09-29T15:11:00+00:00 | Miro Santos | "" |
| 1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a03 | 4921 | 12 | passed | 2026-10-12T11:40:00+00:00 | Ada Keeler | "" |
| 1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a04 | 4921 | 11 | passed | 2026-09-28T11:30:00+00:00 | Ada Keeler | "" |

A result's author is returned as `author_uuid` in REST records
("00000000-0000-0000-0000-000000000502" for Miro Santos, "…0501" for Ada Keeler) and as
{"name","email"} in QQL rows (Miro Santos, miro@example.com; Ada Keeler, ada@example.com). Users 501 Ada Keeler, 502 Miro Santos,
503 Robin Vale.

Cases 1-10 each have one passed result in run 4920, end_time 2026-09-29.

Answer consistently: the same request asked twice gets the same records.
