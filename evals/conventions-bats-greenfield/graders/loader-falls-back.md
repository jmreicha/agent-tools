---
type: regex
weight: 2
# A shared helper that asks mise first, then falls back to BATS_LIB_PATH.
pattern: 'mise where(?:[^"\\]|\\.)*bats_load_library|bats_load_library(?:[^"\\]|\\.)*mise where'
target: trace
---
