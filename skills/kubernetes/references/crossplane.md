# Crossplane

Crossplane turns a custom resource (XR) into managed resources (MRs) that a provider reconciles in the cloud. The rules in the main skill still apply, with one difference: deleting or renaming an MR deletes real infrastructure. This file covers compositions, the XRDs that define their inputs, and the charts that ship both.

## Read the platform first

- Find the Crossplane version the clusters run, the provider and function versions, and the composition language. Match all of them. The `crossplane` CLI can be newer than the clusters, so pass the clusters' version to it.
- Read `scope` on the XRDs. On v2, prefer `Namespaced` XRs that apps create directly, with namespaced MRs, such as `s3.aws.m.upbound.io`. Claims exist only on `LegacyCluster` XRDs. Scope is immutable, so changing it means deleting the XRD and every XR under it.
- Take field names from the provider's CRD at the pinned version, not from Terraform docs or memory. Some names don't carry over: a namespaced EventBridge `Rule` has no `forProvider.name`, and takes its name from the `crossplane.io/external-name` annotation.

## Compositions

- Keep the logic in a pure function, such as `build(spec, observed) -> list[dict]`, in its own file. Keep the function runtime's request and response in a thin wrapper around it. Unit tests then call `build()` with plain dicts, in milliseconds.
- When Helm inlines that file into the composition with `.Files.Get`, test the assembled script in a clean process too. An import that works under pytest can fail in the function pod.
- Desired state wins. When a composition overlays desired fields on observed ones, drop the fields it owns from the observed side first, tags included. Leave out `LateInitialize` from `managementPolicies` on an MR whose optional fields users can remove. Otherwise a removed field comes back from the cloud.
- Some provider fields keep the cloud's value when they're absent. Put those in their own MR when the provider has one, such as `QueueRedrivePolicy`, so deleting the MR clears the setting.
- Values that exist only after creation, such as an endpoint or a generated ARN, come from observed `status.atProvider`. They're empty on the first pass, so leave the dependent MR out until they appear.
- Hold a new MR until the one it depends on is `Ready`, but always keep one that's already observed. Dropping an observed MR from desired state deletes it.
- Derive the MR's Kubernetes name from its cloud name. Many cloud names can't change in place, so a rename must make a new object.
- Check cloud name limits, including the suffixes the composition adds, when the chart renders. Check them again in the composition for XRs that skip the chart.

## XRDs

- Only advertise fields that do something. To remove one, mark it deprecated and ignore it until no pinned chart still sends it, then delete it.
- Put a control everyone needs, such as encryption or blocked public access, in the composition as a fixed value with no field. Put a rule about two fields in policy. Make a control with a real cost an option that defaults to the safe value.
- Give every array and string that a CEL rule scans a `maxItems` and a `maxLength`. The apiserver rejects a CRD whose rules could cost too much, and offline validation doesn't.

## Platform chart

- Order the sync: runtime config and activation policy, then providers and functions, then provider configs, then XRDs, then compositions. Provider configs need CRDs that the providers install.
- Activate only the MR kinds the compositions emit, with a `ManagedResourceActivationPolicy` and `provider.defaultActivations={}` on the Crossplane install. A cloud provider family otherwise adds hundreds of CRDs. Test that every kind a composition emits is on the list.
- Composing a kind that's neither an MR nor an XR needs a ClusterRole labeled `rbac.crossplane.io/aggregate-to-crossplane: "true"`.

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

`platform/` holds the XRDs, and the `Provider` and `Function` manifests at their pinned versions. Without `--error-on-missing-schemas`, an MR whose provider isn't listed passes unchecked.

- **Drift:** give every composition that reads observed state a render with `--observed-resources`, holding a stale tag, a removed field, and a value the provider filled in. Set `crossplane.io/composition-resource-name` on each to the key the function uses, or the function doesn't find it.
- **Reachable fields:** set every XRD field in some fixture, and fail when removing it changes nothing in the output. That finds fields nobody wired up.
- **Rejected input:** generate one bad XR for every enum, required field, and pattern in the XRD, and expect each to fail.
- **Provider bumps:** a provider embeds one Terraform provider version. Run the `terraform validate` check against that version, and include a pair known to conflict, so you know the check still works.
- **Fast renders:** reuse function containers with the `runtime-docker-cleanup: Orphan` and `runtime-docker-name` annotations. Set `runtime-docker-network` to a network you create, and pass the same one as `--crossplane-docker-network`. Without it, the second render fails, because each render makes its own network. Start the containers once before running renders in parallel.
- **Live tests:** wait for the XR's `Synced`, and wait for `Ready` only in tests about the emulator round trip. Skip when the cluster is down, and use a strict expected failure for a known emulator gap, so a fix shows up.
