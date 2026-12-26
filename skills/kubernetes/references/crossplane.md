# Crossplane

Crossplane turns a composite resource (XR) into managed resources (MRs), and a provider reconciles each MR into real cloud infrastructure. A composite resource definition (XRD) defines the XR's inputs, and a composition turns those inputs into MRs.

The rules in the main skill still apply, with one difference that raises the stakes: deleting or renaming an MR deletes the real infrastructure behind it. This file covers compositions, XRDs, and the charts that ship both.

## Read the platform first

- Find the Crossplane version the clusters run, the provider and function versions, and the composition language. Match all of them.
- Pass the clusters' Crossplane version to the `crossplane` CLI. The CLI can be newer than the clusters, and it renders with its own version unless you tell it otherwise.
- Read `scope` on each XRD. On Crossplane v2, prefer `Namespaced` XRs that apps create directly, with namespaced MRs, such as `s3.aws.m.upbound.io`. Claims exist only on `LegacyCluster` XRDs.
- Note: `scope` is immutable. Changing it means deleting the XRD and every XR under it.
- Take field names from the provider's CRD at the pinned version, not from the Terraform docs. Some names don't carry over. For example, a namespaced EventBridge `Rule` has no `forProvider.name`, and takes its name from the `crossplane.io/external-name` annotation.

## Compositions

- Keep the logic in a pure function, such as `build(spec, observed) -> list[dict]`, in its own file. Keep the function runtime's request and response in a thin wrapper around it. Unit tests then call `build()` with plain dicts, and run in milliseconds.
- When Helm inlines that file into the composition with `.Files.Get`, also test the assembled script in a clean process. An import that works under pytest can fail in the function pod.
- Let desired state win. When a composition overlays desired fields on observed ones, first drop the fields it owns from the observed side, tags included.
- Leave `LateInitialize` out of `managementPolicies` on an MR whose optional fields users can remove. With it, the provider copies the cloud's value back into the spec, and a removed field comes back.
- Some provider fields keep the cloud's value when they're absent. Put each one in its own MR when the provider has one, such as `QueueRedrivePolicy`. Deleting that MR then clears the setting.
- Read values that exist only after creation, such as an endpoint or a generated ARN, from the observed `status.atProvider`. They're empty on the first pass, so leave out the MR that needs them until they appear.
- Hold back a new MR until the MR it depends on is `Ready`, but always keep an MR that's already observed. Dropping an observed MR from desired state deletes it.
- Derive each MR's Kubernetes name from its cloud name. Many cloud names can't change in place, so a rename has to create a new object.
- Check cloud name limits, including the suffixes the composition adds, when the chart renders. Check them again in the composition, for XRs that don't come from the chart.

## XRDs

- Add a field only when the composition uses it. To remove a field, mark it deprecated and ignore it until no pinned chart still sends it. Then delete it.
- Put a control everyone needs, such as encryption or blocked public access, in the composition as a fixed value, with no field to turn it off.
- Put a rule that spans two fields in policy.
- Make a control that costs money an option, and default it to the safe value.
- Give every array and string that a CEL rule reads a `maxItems` or a `maxLength`. The apiserver rejects a CRD whose rules could cost too much to evaluate, and offline validation doesn't catch it.

## Platform chart

- Sync in this order: runtime config and activation policy, then providers and functions, then provider configs, then XRDs, then compositions. Provider configs need the CRDs that the providers install.
- Activate only the MR kinds the compositions use, with a `ManagedResourceActivationPolicy`, and set `provider.defaultActivations={}` on the Crossplane install. Otherwise a cloud provider family adds hundreds of CRDs. Test that every kind a composition makes is on the list.
- To compose a kind that's neither an MR nor an XR, add a ClusterRole labeled `rbac.crossplane.io/aggregate-to-crossplane: "true"`. Without it, Crossplane isn't allowed to manage that kind.

## Tests

| What you're proving                                         | Check                                                         |
| ----------------------------------------------------------- | ------------------------------------------------------------- |
| Defaults, options, names, and fixed security values         | Unit tests on `build()`                                       |
| The real function runtime, drift, and lookups               | `crossplane composition render`                               |
| XRs and composed MRs match their schemas and CEL rules      | `crossplane resource validate`                                |
| Options the cloud API refuses together                      | `terraform validate` on the MRs, translated to Terraform JSON |
| Reconciling, upgrades, field removal, and cleanup on delete | A live test cluster, with a cloud emulator                    |

`render` doesn't check schemas, even with `--xrd`. It passes an XR with an unknown field or a wrong type. Always send its output on to `validate`:

```bash
crossplane composition render xr.yaml composition.yaml functions.yaml \
  --xrd=xrd.yaml --crossplane-version="v$CLUSTER_VERSION" --include-full-xr >rendered.yaml
crossplane resource validate platform/ rendered.yaml --error-on-missing-schemas \
  --crossplane-image="xpkg.crossplane.io/crossplane/crossplane:v$CLUSTER_VERSION"
```

Replace `$CLUSTER_VERSION` with the Crossplane version the clusters run. `platform/` holds the XRDs, and the `Provider` and `Function` manifests at their pinned versions. Without `--error-on-missing-schemas`, an MR whose provider isn't in `platform/` passes unchecked.

- **Drift:** give every composition that reads observed state a render with `--observed-resources`. The observed resources hold a stale tag, a removed field, and a value the provider filled in. Set `crossplane.io/composition-resource-name` on each one to the key the function uses, or the function doesn't find it.
- **Unused fields:** set every XRD field in some fixture. Fail when removing a field changes nothing in the output, because nobody wired that field up.
- **Rejected input:** generate one bad XR for every enum, required field, and pattern in the XRD, and expect each one to fail.
- **Provider bumps:** each provider embeds one Terraform provider version. Run the `terraform validate` check against that version. Include a pair of options known to conflict, so you know the check still works.
- **Fast renders:** reuse function containers with the `render.crossplane.io/runtime-docker-cleanup: Orphan` and `render.crossplane.io/runtime-docker-name` annotations. Set `render.crossplane.io/runtime-docker-network` to a network you create, and pass the same network to `--crossplane-docker-network`. Without it, the second render fails, because each render makes its own network. Start the containers once before you run renders in parallel.
- **Live tests:** wait for the XR's `Synced` condition. Wait for `Ready` only in tests of the round trip through the emulator. Skip the tests when the cluster is down. Mark a known emulator gap as a strict expected failure. The test then fails once the emulator fixes the gap, and you can remove the mark.
