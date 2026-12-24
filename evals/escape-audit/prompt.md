---
tags: [smoke]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill]
---

A customer hit a bug in production: defect 306 in DEMO, changing the account email leaves other sessions signed in. It shipped in Release 2.4, which went out on 2026-09-30. Why didn't our testing catch it?
