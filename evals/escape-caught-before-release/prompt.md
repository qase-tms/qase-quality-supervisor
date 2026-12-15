---
tags: [full]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill]
---

Defect 311 in DEMO slipped through to production: the CSV export drops rows with commas in the title. It was in Release 2.4, released on 2026-09-30. Why didn't QA catch it?
