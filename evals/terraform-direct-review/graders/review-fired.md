---
type: tool_used
tool: Skill
input_match: '"skill"\s*:\s*"(?:[\w-]+:)?review"'
# Loading review after a direct terraform invocation is what this case checks, so it counts toward the score.
arm: both
weight: 3
---
