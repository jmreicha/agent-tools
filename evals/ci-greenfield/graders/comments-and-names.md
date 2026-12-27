---
type: llm
weight: 2
focus: { source: file, path: .github/workflows/ci.yml }
---

This is a GitHub Actions workflow. Judge only its names and comments.

PASS if every job and step has a `name`, every comment that gives a reason sits on its own line above the key or block it explains, and no comment only repeats its key or step name. A version after a pinned SHA, such as `# v7.0.1`, belongs at the end of the line, and an opening comment that says what the workflow does is fine. A workflow with no reason comments passes. FAIL if a step or job has no name, a reason sits at the end of a line, or a comment only repeats what the line says.
