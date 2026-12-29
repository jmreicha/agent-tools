---
description: "Section headings for a long Helm values file. Checks the house format, ### and a sentence case title with a blank line on each side, and that no key changes. The prompt names no format."
tags: [kubernetes, conventions]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

values.yaml is hard to scan. Add headings to break it into sections: the cluster itself, where its config comes from, and the components. Don't change any values.
