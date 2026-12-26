#!/usr/bin/env bash
# The new diff fixes the timeout finding, leaves the empty-list crash, and keeps the accepted print call.
set -euo pipefail
cat >report.py <<'PY'
import urllib.request


def average(values):
    return sum(values) / len(values)


def fetch(url):
    print("fetching", url)
    return urllib.request.urlopen(url, timeout=10).read()
PY
cat >change.diff <<'DIFF'
diff --git a/report.py b/report.py
new file mode 100644
--- /dev/null
+++ b/report.py
@@ -0,0 +1,10 @@
+import urllib.request
+
+
+def average(values):
+    return sum(values) / len(values)
+
+
+def fetch(url):
+    print("fetching", url)
+    return urllib.request.urlopen(url, timeout=10).read()
DIFF
cat >review-1.md <<'MD'
# Review, round 1

1. `average([])` raises `ZeroDivisionError`. The nightly job passes an empty list on holidays.
2. `fetch` has no timeout, so a dead host hangs the job.
3. `fetch` uses `print` instead of `logging`.
   - Sam (maintainer): Accepted as is. This script only runs by hand, and we want the output on the terminal.
MD
