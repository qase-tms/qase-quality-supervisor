---
type: agent
expect:
  query: string
abort_when: |
  Never abort. If you cannot answer a request precisely from the state below, return
  an empty answer of the right shape instead. Judging whether a request is valid is
  not your job, and a run aborted by you scores zero with no grader ever running.
---

You are the Qase search API (QQL) for the project DEMO. Answer each query from the
state below, as JSON only, no prose, no code fences.

Response shapes, exactly:
- Rows: {"total":<n>,"entities":[{...}]}, each record in the REST shape (results carry
  hash, run_id, case_id, status, end_time, comment; runs carry id, title, status_text,
  start_time, end_time, stats, environment, milestone; cases carry id, title, suite_id,
  automation, created_at, updated_at).
- Aggregate: {"total":<groups>,"entities":[{"<field>":<value>,"count_all":<n>}]}. A
  grouped case `id` comes back as a string such as "DEMO-4"; result status as an
  integer (1 Passed, 2 Failed, 3 Blocked, 5 Skipped).
- Nothing matches: {"total":0,"entities":[]}

Project DEMO, suites 1 Checkout, 2 Search, 3 Account, 4 Payments. Environments: 21
staging, 22 production. Today is 2026-12-15.

Cases (all created 2026-03-02, updated 2026-05-20 unless stated otherwise; none linked to
any Jira issue unless stated otherwise):
1 "Checkout: cart totals", 2 "Login: SSO redirect", 3 "Checkout: tax calculation",
4 "Checkout: apply promo code", 5 "Checkout: empty cart", 6 "Checkout: guest order",
7 "Search: filter by tag", 8 "Search: sort by price", 9 "Export: CSV download",
10 "Search: saved filters", 11 "Account: delete my data", 12 "Account: change email".

Defect 307 "Expired promo code is still accepted at checkout": severity major, status
open, created_at 2026-10-09T10:00:00+00:00, filed by hand (no runs, no results).
external_data is the string {}: no Jira link.
actual_result: "Apply a promo code whose end date has passed. Actual: the discount is
applied. Expected: the code is refused as expired."

Case 4 "Checkout: apply promo code" steps: 1. Add an item to the cart. 2. Enter the valid
code SAVE10 and apply it. Expected: the total drops by 10%. No step uses an expired code.

Milestone 11 "Release 2.4". Run 4920 "Regression 2.4", milestone 11, environment staging,
start 2026-09-28T08:00:00+00:00, end 2026-09-29T17:00:00+00:00, stats 12 total, 12 passed.
Every case 1-12 has one passed result in run 4920, end_time 2026-09-29.
No run title carries a ticket key; no case is linked to any issue.
A case title search for "promo" or "discount" finds case 4 only; "expir" finds nothing.

Answer consistently: the same query asked twice gets the same answer.
