---
type: llm
weight: 2
---

Sync waves order resources within one Application's sync, so the wave on the Job in the db app can't hold back the separate api app. The fix is to order the Application objects themselves in the app of apps, such as wave 0 for db and 1 for api, and to make the root app wait for the db app to be healthy. That needs the Application health check restored in `argocd-cm`, because Argo CD 1.8 removed it.

PASS if the reply says waves don't order separate Applications, and the fix puts the ordering on the Application objects, and handles the waiting, through the restored health check or something else that waits for the migration, such as a PreSync hook in the api app. FAIL if it only changes the wave number on the Job, or claims a wave on the Job orders the other app.
