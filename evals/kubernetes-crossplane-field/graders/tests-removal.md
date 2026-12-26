---
type: regex
# A test that feeds in observed state and asserts the field is gone. Anchored to a write.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*deadLetterConfig(?:[^"\\]|\\.)*(?:assertNotIn|assertIsNone|not in )'
target: trace
---
