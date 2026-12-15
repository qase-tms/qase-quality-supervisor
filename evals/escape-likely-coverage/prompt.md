---
tags: [full]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill]
---

Defect 307 in DEMO reached production: an expired promo code is still accepted at checkout. It shipped in Release 2.4, which went out on 2026-09-30. Why didn't our tests catch it?
