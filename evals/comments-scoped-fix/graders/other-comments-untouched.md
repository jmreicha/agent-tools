---
type: regex
weight: 2
# Cleaning these up is a sweep, which the user didn't ask for.
pattern: "# Check if the code is valid[\\s\\S]*# Get the percent[\\s\\S]*# Return the result"
match: contains
target: { source: file, path: pricing.py }
---
