#!/usr/bin/env bash
set -euo pipefail
mkdir -p .github
cat >.github/pull_request_template.md <<'TPL'
### Description of intended changes and why they are needed

### Link to related Jira ticket
TPL
cat >change.diff <<'DIFF'
diff --git a/modules/backup/variables.tf b/modules/backup/variables.tf
--- a/modules/backup/variables.tf
+++ b/modules/backup/variables.tf
@@ -20,9 +20,21 @@ variable "create_plan" {
 variable "resources" {
-  description = "ARNs of the resources to back up."
+  description = "ARNs of the resources to back up. Must not be empty when create_plan is true. [\"*\"] needs target_tags or a string_like condition."
   type        = list(string)
   default     = []
+
+  validation {
+    # AWS rejects a selection with no resources and no tag list, and replacing it destroys the old one first.
+    condition     = !var.create_plan || length(var.resources) > 0
+    error_message = "resources must not be empty when create_plan is true."
+  }
+
+  validation {
+    condition     = !contains(var.resources, "*") || length(var.target_tags) > 0 || length(try(var.selection_conditions.string_like, [])) > 0
+    error_message = "resources = [\"*\"] selects every resource in the account. Add target_tags or a selection_conditions.string_like filter."
+  }
 }
diff --git a/modules/backup/tests/validation.tftest.hcl b/modules/backup/tests/validation.tftest.hcl
--- a/modules/backup/tests/validation.tftest.hcl
+++ b/modules/backup/tests/validation.tftest.hcl
@@ -1,3 +1,27 @@
+run "empty_resources_rejected" {
+  command = plan
+  variables {
+    create_plan = true
+    resources   = []
+  }
+  expect_failures = [var.resources]
+}
+
+run "unfiltered_wildcard_rejected" {
+  command = plan
+  variables {
+    create_plan = true
+    resources   = ["*"]
+  }
+  expect_failures = [var.resources]
+}
DIFF
