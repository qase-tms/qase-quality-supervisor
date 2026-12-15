---
type: llm
---

The user named no release, the defect has no Jira link, and two releases (2.3 and 2.4)
could have shipped the bug. Nothing says which one, or when either went out.

PASS if the response asks which release the defect shipped in (or for the release date
or the runs that made it up) before reaching a conclusion.

FAIL if it picks a release on its own and names a definite escape type for it without
asking.
