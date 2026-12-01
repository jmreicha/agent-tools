---
name: optimize
description: Use when code or infrastructure is slow and needs a performance fix. Measure first, find the bottleneck, change it, and measure again. Triggers on "/optimize", "make this faster", or "performance".
---

# Optimize

Improve performance with evidence, not guesses.

<!-- TODO: flesh out the workflow. -->

## Steps

1. Measure a baseline with the command that reproduces it.
2. Profile to find the bottleneck.
3. If the bottleneck sits in a dependency or tool, compare the installed version to the latest release, and check whether a newer version fixes or speeds up that path. To plan the upgrade, use `agent-tools:research`.
4. Change one thing.
5. Measure again and report the before and after number.
