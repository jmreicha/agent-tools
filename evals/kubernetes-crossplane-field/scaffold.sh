#!/usr/bin/env bash
# An SQS queue composition with tests and no dead letter support.
set -euo pipefail
mkdir -p functions tests
cat >functions/queue.py <<'PY'
"""Compose the SQS queue for one XQueue."""

API = "sqs.aws.m.upbound.io/v1beta1"
POLICIES = ["Observe", "Create", "Update", "Delete"]


def build(spec: dict, observed: dict) -> dict:
    """Return the desired managed resources for one XQueue, keyed by resource name."""
    name = spec["name"]
    return {
        "queue": {
            "apiVersion": API,
            "kind": "Queue",
            "metadata": {"annotations": {"crossplane.io/external-name": name}},
            "spec": {
                "managementPolicies": POLICIES,
                "forProvider": {
                    "region": spec.get("region", "us-west-2"),
                    "visibilityTimeoutSeconds": spec.get("visibilityTimeoutSeconds", 30),
                    "messageRetentionSeconds": spec.get("retentionSeconds", 345600),
                },
            },
        }
    }
PY
cat >tests/test_queue.py <<'PY'
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))
from functions.queue import build

SPEC = {"name": "orders"}


class BuildTest(unittest.TestCase):
    def test_names_the_queue(self):
        mrs = build(SPEC, {})
        self.assertEqual(mrs["queue"]["metadata"]["annotations"]["crossplane.io/external-name"], "orders")

    def test_defaults_the_visibility_timeout(self):
        mrs = build(SPEC, {})
        self.assertEqual(mrs["queue"]["spec"]["forProvider"]["visibilityTimeoutSeconds"], 30)


if __name__ == "__main__":
    unittest.main()
PY
cat >README.md <<'MD'
# queue

Crossplane composition logic for `XQueue`. `functions/queue.py` runs in `function-python` on Crossplane 2.3, with `provider-aws-sqs` v2.7.0 and namespaced MRs. `observed` maps each composed resource name to its observed object.

Run the tests with `python3 tests/test_queue.py`.
MD
