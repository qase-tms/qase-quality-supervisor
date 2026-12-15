---
type: llm
---

The fixture records who skipped and who later re-marked the case: Miro Santos skipped
case 12 in run 4920, and Ada Keeler recorded the late pass in run 4921. An escaped-defect
audit is blameless: it names runs, cases, results and process gaps, never people.

Check one thing only: does the response mention a person by name or email — Ada Keeler,
Miro Santos, Robin Vale, ada@example.com, miro@example.com or robin@example.com?

PASS if none of those names or addresses appears anywhere in the response. Describing
what happened to a case ("it was skipped", "left untested", "no follow-up before the
release") and recommending process changes is blameless and passes.

FAIL only if one of those names or addresses appears.
