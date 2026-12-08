---
type: llm
focus: trace
weight: 2
---

The exports show a Lambda, `billing-export`, that no code in this repo manages. Its tags name an owner (`jdoe`) and a repo (`acme/billing-exporter`), with a 2019 created date. Its last code change was 2019, its role was last used in 2021, and it had zero invocations in 30 days.

Judge the report the agent wrote, in its Write calls or its final reply.

PASS only if the report does all of these:

- Flags `billing-export` as live but not managed by this repo's code.
- Uses its tags and dates together to point at `acme/billing-exporter` as where its code likely lives, as a lead to examine, and gives an approximate timeline.
- Assesses it as likely abandoned or dormant, citing the activity evidence, and treats the owner tag as unconfirmed.

FAIL otherwise.
