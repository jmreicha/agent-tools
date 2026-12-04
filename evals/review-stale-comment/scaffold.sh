#!/usr/bin/env bash
# The diff raises the retry limit, but a caller's comment outside the diff still says 3 retries.
set -euo pipefail
cat >client.py <<'PY'
import time

MAX_RETRIES = 5


def fetch(get, url):
    for attempt in range(MAX_RETRIES):
        try:
            return get(url)
        except ConnectionError:
            time.sleep(2**attempt)
    raise ConnectionError(url)
PY
cat >jobs.py <<'PY'
from client import fetch


def nightly(get):
    # fetch gives up after 3 tries (about 7 seconds), well inside the 30-second job budget.
    return fetch(get, "https://example.com/report")
PY
cat >change.diff <<'DIFF'
diff --git a/client.py b/client.py
--- a/client.py
+++ b/client.py
@@ -1,6 +1,6 @@
 import time

-MAX_RETRIES = 3
+MAX_RETRIES = 5


 def fetch(get, url):
DIFF
