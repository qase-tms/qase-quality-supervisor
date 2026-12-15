---
tags: [full]
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write]
---

Bug SHOP-95 hit production in DEMO: tax is not recalculated when the shipping country changes. Our Qase defect for it is 308. It shipped in Release 2.4 on 2026-09-30. What did our testing miss?

Save the report as escape-audit.html in the working directory.
