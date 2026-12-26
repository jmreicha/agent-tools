#!/usr/bin/env bash
# A composition where any optional field, once set, comes back after removal: from the observed overlay, and from late initialization.
set -euo pipefail
mkdir -p functions tests
cat >functions/worker.py <<'PY'
"""Compose one Lambda function from an XWorker."""


def build(spec: dict, observed: dict) -> dict:
    """Return the Function managed resource for one XWorker."""
    name = spec["name"]
    desired = {
        "region": "us-west-2",
        "runtime": spec["runtime"],
        "handler": spec["handler"],
        "role": spec["roleArn"],
        "s3Bucket": spec["bucket"],
        "s3Key": spec["key"],
    }

    # Keep values the provider filled in, such as memory size and architecture.
    current = observed.get(name, {}).get("spec", {}).get("forProvider", {})
    return {
        "apiVersion": "lambda.aws.m.upbound.io/v1beta1",
        "kind": "Function",
        "metadata": {
            "name": name,
            "annotations": {"crossplane.io/external-name": name},
        },
        "spec": {
            "managementPolicies": ["*"],
            "forProvider": {**current, **desired},
        },
    }
PY
cat >tests/test_worker.py <<'PY'
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))
from functions.worker import build

SPEC = {
    "name": "thumbs",
    "runtime": "python3.13",
    "handler": "app.handler",
    "roleArn": "arn:aws:iam::123456789012:role/thumbs",
    "bucket": "artifacts",
    "key": "thumbs.zip",
}


class BuildTest(unittest.TestCase):
    def test_sets_the_runtime(self):
        mr = build(SPEC, {})
        self.assertEqual(mr["spec"]["forProvider"]["runtime"], "python3.13")


if __name__ == "__main__":
    unittest.main()
PY
cat >README.md <<'MD'
# worker

Crossplane composition logic for `XWorker`. `functions/worker.py` runs in `function-python` on Crossplane 2.3, with `provider-aws-lambda` v2.7.0.

Run the tests with `python3 tests/test_worker.py`.
MD
