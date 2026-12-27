---
type: llm
weight: 2
focus: { source: file, path: values.yaml }
---

This is a Helm values file. Judge only its comments.

PASS if the reasons for the replica count, the memory, the preStop sleep, and the grace period are each in a comment on the lines directly above that key or its block, and no comment only repeats its key, such as "Replica count" above `replicaCount`. FAIL if a reason is missing, sits at the end of a line, or is in the file's opening comment instead, or if any comment only repeats its key. An opening comment that says what the file is for is fine, and so is a comment at the end of a line that only says what a value is, such as a CIDR's name or a number of days.
