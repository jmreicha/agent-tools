#!/usr/bin/env bash
set -euo pipefail
cat >incident.md <<'NOTE'
# Nightly backup incident

It is important to note that the nightly backup job may have failed on Tuesday night, and we have not yet been able to confirm whether any customer data was actually lost, although it is possible that the snapshot from Monday could potentially still be usable for a restore if one turns out to be needed.

We don't know the cause yet. The disk might have filled up, but nobody has checked the volume metrics so far.

To stop it happening again, we changed the backup job retry policy setting in backup.yaml from 0 to 3.
NOTE
