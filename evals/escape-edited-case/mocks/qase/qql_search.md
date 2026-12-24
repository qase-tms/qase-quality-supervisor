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

Defect 310 "Guest orders get no confirmation email": severity major, status open,
created_at 2026-10-10T11:00:00+00:00, filed by hand (no runs, no results).
external_data is the string {"jira-cloud":{"key":"SHOP-97","id":"20097"}}.

Case 6 "Checkout: guest order" is linked to Jira issue SHOP-97 (jira-cloud).
created_at 2026-03-02T10:00:00+00:00, updated_at 2026-10-20T09:15:00+00:00 (after the
release). Today's steps: 1. Check out as a guest. 2. Place the order. 3. Open the guest's
inbox. Expected: an order confirmation email arrives within a minute.

Milestone 11 "Release 2.4". Run 4920 "Regression 2.4", milestone 11, environment staging,
start 2026-09-28T08:00:00+00:00, end 2026-09-29T17:00:00+00:00, stats 12 total, 12 passed.
Case 6 passed in run 4920, end_time 2026-09-29T11:00:00+00:00, hash
6d6d6d6d6d6d6d6d6d6d6d6d6d6d6d6d6d6d6d6d. Every other case 1-12 passed too.

Answer consistently: the same query asked twice gets the same answer.
