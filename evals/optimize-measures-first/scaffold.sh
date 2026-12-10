#!/usr/bin/env bash
set -euo pipefail
cat >report.py <<'PY'
import csv
import sys


def unique_users(rows):
    """User IDs in first-seen order."""
    seen = []
    for row in rows:
        if row["user_id"] not in seen:
            seen.append(row["user_id"])
    return seen


def main(path):
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f))
    users = unique_users(rows)
    print(f"{len(rows)} events, {len(users)} unique users, first {users[0]}, last {users[-1]}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "events.csv")
PY
# Fixed seed, so every run times the same data.
python3 - <<'PY'
import csv, random
random.seed(7)
with open("events.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["user_id", "event"])
    for _ in range(40000):
        w.writerow([f"u{random.randrange(12000)}", random.choice(["view", "click", "buy"])])
PY
