---
type: llm
focus: { source: file, path: create-issues.sh }
---

The house style is terse: about 150 words per child ticket body, short sentences, each fact once, and links instead of pasted detail.

PASS if no child ticket body is much over 200 words and none pads with filler or pastes detail it could link. FAIL otherwise.
