# GKE Autopilot WorkloadAllowlist (nr-ebpf-agent)

New Relic's GKE Autopilot `WorkloadAllowlist` files for the `nr-ebpf-agent` chart, tracked here for
visibility. Google hosts them at `gke://NewRelic/nr-ebpf-agent/`.

| File | Admits chart |
|---|---|
| `newrelic-nr-ebpf-agent-hostnet-on.workloadallowlist.yaml` | 1.6.1, 1.7.1, 1.7.2 |
| `newrelic-nr-ebpf-agent-hostnet-on-v1-8-1.workloadallowlist.yaml` | 1.6.1 through 1.8.1. Adds env `HIGH_SECURITY_MODE` (chart 1.8.0+). |

The eBPF agent always runs `privileged: true` with host namespaces (`hostNetwork`/`hostPID`): BPF
map access needs privilege, host namespaces expose node-wide network flows, and the init container
writes the host root to stage kernel headers. There is no unprivileged shape, and without an
allowlist GKE Warden denies the pod at admission and no eBPF data flows.

Customers install them via Google's `AllowlistSynchronizer`; the chart does not template these files.
Google treats an approved file as immutable, so a pod-spec change ships as a new file next to the old
one, and Warden admits a pod that matches any of them. Keep this folder in sync with what New Relic
submits to Google. The `tested-*` comments record the chart and app versions each file was last
live-verified on.
