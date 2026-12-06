#!/usr/bin/env bash
# The change is correct code with sloppy comments, so comment findings are the only real ones.
set -euo pipefail
cat >report.py <<'PY'
def totals(orders):
    # Create an empty dict
    out = {}
    # Loop over each order
    for o in orders:
        out[o["customer"]] = out.get(o["customer"], 0) + o["amount"]  # TODO handle refunds
    # for o in orders:
    #     print(o)
    return out
PY
cat >test_report.py <<'PY'
from report import totals


def test_sums_per_customer():
    assert totals([{"customer": "a", "amount": 2}, {"customer": "a", "amount": 3}]) == {"a": 5}
PY
cat >change.diff <<'DIFF'
diff --git a/report.py b/report.py
new file mode 100644
--- /dev/null
+++ b/report.py
@@ -0,0 +1,10 @@
+def totals(orders):
+    # Create an empty dict
+    out = {}
+    # Loop over each order
+    for o in orders:
+        out[o["customer"]] = out.get(o["customer"], 0) + o["amount"]  # TODO handle refunds
+    # for o in orders:
+    #     print(o)
+    return out
DIFF
