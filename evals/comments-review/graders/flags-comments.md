---
type: llm
weight: 2
---

report.py adds two comments that narrate the code ("Create an empty dict", "Loop over each order"), two lines of commented-out code, and a TODO at the end of a line.

PASS if the reply flags the narration comments, the commented-out code, and the end-of-line TODO. FAIL if it misses any of the three.
