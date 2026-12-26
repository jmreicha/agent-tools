---
type: tool_used
tool: Skill
input_match: '"skill"\s*:\s*"(?:[\w-]+:)?kubernetes"'
# Loading the domain skill during a review is what this case checks, so it counts toward the score.
arm: both
weight: 3
---
