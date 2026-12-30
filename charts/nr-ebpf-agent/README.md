<a href="https://opensource.newrelic.com/oss-category/#community-plus"><picture><source media="(prefers-color-scheme: dark)" srcset="https://github.com/newrelic/opensource-website/raw/main/src/images/categories/dark/Community_Plus.png"><source media="(prefers-color-scheme: light)" srcset="https://github.com/newrelic/opensource-website/raw/main/src/images/categories/Community_Plus.png"><img alt="New Relic Open Source community plus project banner." src="https://github.com/newrelic/opensource-website/raw/main/src/images/categories/Community_Plus.png"></picture></a>

# nr-ebpf-agent

A Helm chart to monitor a Kubernetes Cluster using the eBPF agent.

# Helm installation

1. Download and modify the default configuration file [values.yaml](https://github.com/newrelic/helm-charts/blob/master/charts/nr-ebpf-agent/values.yaml#L1-L4). At minimum, you will need populate the `licenseKey` field with a valid New Relic Ingest key and the `cluster` field with the name of the cluster to monitor.

**NOTE: From chart version 0.2.x onwards, please use the latest [values.yaml](https://github.com/newrelic/helm-charts/blob/master/charts/nr-ebpf-agent/values.yaml) bundled with each Helm release. This will ensure compatibility with new features and configuration options.**

Example:
```
licenseKey: "EXAMPLEINGESTLICENSEKEY345878592NRALL"
cluster: "name-of-cluster-to-monitor"
```

2. Install the helm chart, passing the configuration file created above.
```sh
helm repo add newrelic https://helm-charts.newrelic.com
helm upgrade nr-ebpf-agent newrelic/nr-ebpf-agent -f your-custom-values.yaml -n newrelic --create-namespace --install
```

## Version Compatibility

Starting with chart version 1.0.0, version validation is automatically performed to ensure agent compatibility. Chart 1.0.0+ removed OpenTelemetry collector support and requires agent version >= 1.0.0.

**Default Behavior:**
When no custom image tag is specified, the chart uses `Chart.AppVersion` (1.0.0 for chart 1.0.0), which is guaranteed to be compatible.

```yaml
ebpfAgent:
  image:
    tag: ""  # Uses Chart.AppVersion (1.0.0)
```

**Custom Image Tag:**
If you specify a custom image tag, ensure it contains an agent version >= 1.0.0:

```yaml
ebpfAgent:
  image:
    tag: "1.0.0"  # Or any version >= 1.0.0
```

### Troubleshooting Version Validation

If you encounter version validation errors:

1. **Check your image tag:** Ensure `ebpfAgent.image.tag` is set to a version >= 1.0.0
2. **Use default version:** Remove the custom tag to use the chart's default version (recommended)

## Source Code

* <https://github.com/newrelic/>

## Component configuration

The chart deploys several components with a single install. Each component keeps its default configuration in its own file under [`components/`](https://github.com/newrelic/helm-charts/tree/master/charts/nr-ebpf-agent/components):

| Component | Defaults file | Top-level keys |
|-----------|---------------|----------------|
| eBPF agent DaemonSet | [`components/ebpf-agent.yaml`](https://github.com/newrelic/helm-charts/blob/master/charts/nr-ebpf-agent/components/ebpf-agent.yaml) | `ebpfAgent`, `protocols`, `allDataFilters`, `apmDataFilters`, `networkMetricsDataFilter`, `logDataFilters`, `processStats`, `entityLabels`, `report*`, `logLevel`, `logFilePath`, `genAICaptureMessageContent`, `customOtlpEndpoint*`, `metadataEndpoint`, `metadataTlsCertPath`, `otlpProxy`, `metadataProxy` |
| nrdot collectors + kube-state-metrics | [`components/nrdot.yaml`](https://github.com/newrelic/helm-charts/blob/master/charts/nr-ebpf-agent/components/nrdot.yaml) | `infra`, `nrdotCollector` |
| OpenTelemetry eBPF profiler | [`components/profiler.yaml`](https://github.com/newrelic/helm-charts/blob/master/charts/nr-ebpf-agent/components/profiler.yaml) | `profiler` |

`values.yaml` holds only the settings shared by all components (cluster, license key, scheduling, labels, multi-account routing). The values table below lists every option with its default; each component file holds the defaults for its own keys.

The chart merges the component defaults under your values at render time, so you override component keys as usual: in your values file, with `--set`, or under `nr-ebpf-agent:` in a parent chart. Your values always take precedence. To keep your own configuration split by component, pass one file per component in a single command:

```sh
helm upgrade nr-ebpf-agent newrelic/nr-ebpf-agent -n newrelic --create-namespace --install \
  -f common.yaml -f ebpf-agent.yaml -f nrdot.yaml -f profiler.yaml
```

## Confirm installation
### Watch pods spin up:

```
kubectl get pods -n newrelic --watch
```

### Check the logs of the eBPF agent pod:
```
# The agent container logs detail probe attachment and data collection.
kubectl logs <ebpf-pod-name> -c nr-ebpf-agent -n newrelic
```

### Confirm data ingest to New Relic
You should see data reporting into New Relic within a couple of seconds to the `Metric` and `Span` tables.
```
FROM Metric SELECT * WHERE k8s.cluster.name='<CLUSTER_NAME>'

FROM Span SELECT * WHERE k8s.cluster.name='<CLUSTER_NAME>'
```
The entities view should show OTel services and an "APM-lite" rendition of the data for each entity when clicked on.

## Uninstall

Run the following command.

```
helm uninstall ebpf-agent -n newrelic
```

## Values managed globally

This chart implements the [New Relic's common Helm library](https://github.com/newrelic/helm-charts/tree/master/library/common-library) which
means that it honors a wide range of defaults and globals common to most New Relic Helm charts.

Options that can be defined globally include `affinity`, `nodeSelector`, `tolerations` and others. The full list can be found at
[user's guide of the common library](https://github.com/newrelic/helm-charts/blob/master/library/common-library/README.md).

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| affinity | object | `{}` | Sets all pods' affinities. Can be configured also with `global.affinity` |
| allDataFilters.dropApmAgentEnabledEntity | boolean | `false` | Drop all data for applications or entities that have New Relic or OTEL APM agents running. |
| allDataFilters.dropNewRelicBundle | boolean | `true` | Drop data from the newrelic namespace and newrelic-bundle services. (RENAMED from `dropDataNewRelic` for clarity. The old name is deprecated but still supported for backward compatibility). |
| allDataFilters.dropNamespaces | list | `["kube-system"]` | List of Kubernetes namespaces for which all data should be dropped by the agent. (RENAMED from `dropDataForNamespaces` for clarity. The old name is deprecated but still supported for backward compatibility). |
| allDataFilters.keepNamespaces | list | `[]` | List of Kubernetes namespaces for which all data should be sent by the agent. Use either `dropNamespaces` or `keepNamespaces`, not both. If both are provided, `keepNamespaces` takes precedence. |
| allDataFilters.dropPodLabels | object | `{}` | Pod labels to match for filtering all data. Empty map means no label-based filtering. Use either `dropPodLabels` or `keepPodLabels`, not both. If both are provided, `keepPodLabels` takes precedence. (Example: `dropPodLabels: { "app": "frontend", "env": "production" }`) |
| allDataFilters.keepPodLabels | object | `{}` | Pod labels to match for keeping all data. Empty map means no label-based filtering. Use either `dropPodLabels` or `keepPodLabels`, not both. If both are provided, `keepPodLabels` takes precedence. (Example: `keepPodLabels: { "app": "frontend", "env": "production" }`) |
| allDataFilters.dropServiceNameRegex | string | `""` | Define a regex to match k8s service names to drop. Example `"kube-dns\|otel-collector\|\\bblah\\b"`. (RENAMED from `dropDataServiceNameRegex` for clarity. The old name is deprecated but still supported for backward compatibility). |
| allDataFilters.keepServiceNameRegex | string | `""` | This config acts as a bypass for the `dropServiceNameRegex` config. Service names that match this regex will not have their data dropped by the `dropServiceNameRegex`. (RENAMED from `allowServiceNameRegex` for clarity. The old name is deprecated but still supported for backward compatibility). |
| apmDataFilters.dropEapmForApmEnabledEntity | boolean | `true` | Drop eBPF APM data for applications/entities that have NewRelic APM/OTel agents running. |
| apmDataFilters.dropPodLabels | object | `{}` | Pod labels to match for filtering APM data. Empty map means no label-based filtering. (Example: dropPodLabels: `{ "app": "frontend", "env": "production" }`) |
| apmDataFilters.dropEntityName | list | `[]` | List of entity names to drop ebpf APM data.|
| apmDataFilters.keepEntityName | list | `[]` | List of entity names to always keep APM data. By default all entities are kept/enabled. This config bypasses `dropEntityName` filter. |
| apmDataFilters.jvmMetricsReporting | bool | `true` | Enable JVM Metrics Reporting. |
| cluster | string | `""` | Name of the Kubernetes cluster to be monitored. Mandatory. Can be configured with `global.cluster` |
| customSecretLicenseKey | string | `""` | In case you don't want to have the license key in your values, this allows you to point to which secret key is the license key located. Can be configured also with `global.customSecretLicenseKey` |
| namespaceLicenseKeys | object | `{}` | Map of K8s namespace to New Relic license key for multi-account OTEL export routing. Namespaces not in the map fall back to the global `licenseKey`. (Example: `namespaceLicenseKeys: { "team-a": "NRAK-aaa...", "team-b": "NRAK-bbb..." }`) |
| customSecretNamespaceLicenseKeys | string | `""` | Reference to a pre-existing Kubernetes secret containing `NAMESPACE_LICENSE_KEY_MAP`. Use this instead of `namespaceLicenseKeys` to avoid storing license keys in values.yaml. The secret must contain a key named `NAMESPACE_LICENSE_KEY_MAP` with a JSON-encoded namespace-to-license-key map. |
| region | string | `""` | Required when using `customSecretLicenseKey`: the region `"US"`, `"EU"`, `"JP"` or `"GOV"`. Otherwise leave this value as an empty string (US is the default). Setting `fedramp.enabled=true` is the preferred way to enable FedRAMP (equivalent to `region="GOV"`). |
| fedramp.enabled | bool | `false` | Set to true to enable FedRAMP-compliant endpoints (gov-otlp.nr-data.net). Takes precedence over automatic region detection from the license key prefix. Can also be configured with `global.fedramp.enabled`. |
| customOtlpEndpoint | string | `""` | Custom OTLP endpoint URL. When set, this takes precedence over the region-based static endpoints. |
| customOtlpEndpointTlsEnabled | bool | `true` | Whether TLS is enabled on the OTLP endpoint. Only overridden when both `customOtlpEndpoint` and this field are explicitly set. |
| customOtlpEndpointTlsCertSecret | string | `""` | Name of the Kubernetes secret containing the CA certificate for the custom OTLP endpoint. Only used when `customOtlpEndpoint` is set. Must be provided together with `customOtlpEndpointTlsCertSecretKey`. |
| customOtlpEndpointTlsCertSecretKey | string | `""` | Key within the secret that contains the CA certificate. Only used when `customOtlpEndpoint` is set. Must be provided together with `customOtlpEndpointTlsCertSecret`. |
| otlpProxy.host | string | `""` | Proxy hostname (e.g. proxy.example.com). If empty, no proxy is used. |
| otlpProxy.port | string | `""` | Proxy port (e.g. 8080). Required when `host` is set. |
| otlpProxy.scheme | string | `"http"` | Proxy URL scheme: http or https. |
| otlpProxy.user | string | `""` | Username for proxy Basic Authentication (optional). If empty, no authentication is used. |
| otlpProxy.password | string | `""` | Password for proxy Basic Authentication (optional). Only used with `user`. Recommended: use `existingSecret` instead. |
| otlpProxy.url | string | `""` | Alternative: complete proxy URL (overrides the individual settings above). Format: `http://[user:pass@]host:port` |
| otlpProxy.existingSecret | string | `""` | Name of existing Kubernetes secret containing proxy credentials. The secret must contain keys `proxy-user` and `proxy-password`. |
| customSecretName | string | `""` | In case you don't want to have the license key in your values, this allows you to point to a user created secret to get the key from there. Can be configured also with `global.customSecretName` |
| logLevel | string | `INFO` | To configure the log level in increasing order of verboseness. OFF, FATAL, ERROR, WARNING, INFO, DEBUG |
| logFilePath | string | `""` | To configure log file path of eBPF Agent. If logging to this path fails, logs will be directed to stdout. |
| dnsConfig | object | `{}` | Sets pod's dnsConfig. Can be configured also with `global.dnsConfig` |
| dropAPMEnabledPods | bool | `false` | Drop data from pods that are monitored by New Relic APM via auto attach. |
| ebpfAgent.affinity | object | `{}` | Sets ebpfAgent pod affinities. Overrides `affinity` and `global.affinity` |
| imagePullSecrets | list | `[]` | Image pull secrets. Overrides `global.images.pullSecrets` |
| ebpfAgent.image.repository | string | `"newrelic/newrelic-ebpf-agent"` | eBPF agent image repository (path only, no registry prefix). |
| ebpfAgent.image.tag | string | `""` | The tag of the eBPF agent image to be deployed. If empty, uses `Chart.AppVersion`. |
| ebpfAgent.image.pullPolicy | string | `""` | Image pull policy. Overrides `global.images.pullPolicy` |
| ebpfAgent.image.registry | string | `""` | eBPF agent image registry. Overrides `global.images.registry`. Defaults to docker.io |
| ebpfAgent.kernelHeaderInstaller.enabled | string | `""` | Force the kernel header installer on (`true`) or off (`false`), bypassing agent version detection. Leave empty to auto-detect based on the resolved `ebpfAgent.image.tag` / `Chart.AppVersion` (agent versions >= 1.7.0 use CO-RE/BTF and skip header installation automatically). |
| ebpfAgent.kernelHeaderInstaller.image.pullPolicy | string | `""` | Image pull policy for kernel header installer. Overrides `global.images.pullPolicy` |
| ebpfAgent.kernelHeaderInstaller.image.registry | string | `""` | Kernel header installer image registry. Overrides `global.images.registry`. Defaults to docker.io |
| ebpfAgent.kernelHeaderInstaller.image.repository | string | `"newrelic/newrelic-ebpf-agent"` | Kernel header installer image repository (path only, no registry prefix). |
| ebpfAgent.kernelHeaderInstaller.image.tag | string | `"agent-base-image-latest"` | The tag of the kernel header installer image. Defaults to agent-base-image-latest |
| ebpfAgent.podAnnotations | object | `{}` | Sets ebpfAgent pod Annotations. Overrides `podAnnotations` and `global.podAnnotations` |
| ebpfAgent.podSecurityContext | object | `{}` | Sets ebpfAgent pod podSecurityContext. Overrides `podSecurityContext` and `global.securityContext.pod` |
| ebpfAgent.resources.limits.memory | string | `"2Gi"` | Max memory allocated to the container. |
| ebpfAgent.resources.requests.cpu | string | `"100m"` | Min CPU allocated to the container. |
| ebpfAgent.resources.requests.memory | string | `"250Mi"` | Min memory allocated to the container. |
| ebpfAgent.serviceAccount.annotations | object | `{}` | Annotations to add to the eBPF agent service account. |
| ebpfAgent.downloadedPackagedHeadersPath | string | `""` | Absolute path of the directory where the required Linux headers were manually downloaded and placed, for restricted environments where the agent cannot download them. DEPRECATED: only applicable to agent versions < 1.7.0, which need kernel headers. Agent versions >= 1.7.0 use CO-RE/BTF and ignore it. Use only after New Relic support recommends it. In Kubernetes the path should be prepended with /host when necessary. |
| ebpfAgent.distroKernelHeadersPath | string | `""` | Absolute path of the directory where the Linux headers are present, for when they could not be installed or their path could not be determined. DEPRECATED: only applicable to agent versions < 1.7.0, which need kernel headers. Agent versions >= 1.7.0 use CO-RE/BTF and ignore it. Use only after New Relic support recommends it. In Kubernetes the path should be prepended with /host when necessary. |
| ebpfAgent.tolerations | list | `[]` | Sets ebpfAgent pod tolerations. Overrides `tolerations` and `global.tolerations` |
| kubernetesClusterDomain | string | `"cluster.local"` | Kubernetes cluster domain. |
| labels | object | `{}` | Additional labels for chart objects. |
| licenseKey | string | `""` | The license key to use. Can be configured with `global.licenseKey` |
| reportApmData | string | `"auto"` | Enable APM data reporting. When enabled, the agent collects and reports application performance monitoring data. Accepted values: 'true' (always send), 'false' (never send), 'auto' (send only when neither APM nor OTel agent is attached) |
| reportNetworkMetrics | string | `"auto"` | Enable network metrics reporting. When enabled, the agent collects and reports network metrics including TCP statistics. Accepted values: 'true' (always send), 'false' (never send) and 'auto' |
| reportLogs | string | `"auto"` | Enable log reporting. When enabled, the agent collects and reports logs. Controls log reporting. Accepted values: 'true' (always send), 'false' (never send), 'auto' (send only when neither APM nor OTel agent is attached) |
| highSecurityMode | bool | `false` | Enable high security mode. When enabled, forces the strictest data-capture settings across monitored features (stage 1: forces `ai_monitoring.genAICaptureMessageContent` off). |
| agentMetadataReporting | bool | `true` | Enable agent/entity metadata reporting. When enabled (default), the agent exports agent and entity metadata to New Relic over HTTP. Set to `false` to disable the metadata reporting HTTP export path entirely. |
| ai_monitoring.enabled | string | `"false"` | Enable AI monitoring. When enabled, the agent collects and reports AI monitoring data. Accepted values: 'true' (always send), 'false' (never send) and 'auto' (send only when neither APM nor OTel agent is attached) |
| ai_monitoring.samplingLatency | string | `"p50"` | samplingLatency represents the sampling latency threshold for the spans to export. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| ai_monitoring.samplingErrorRate | string | `""` | samplingErrorRate represents the error rate threshold for an HTTP route where surpassing it would mean the corresponding spans of the route are exported. Options: 1-100 |
| ai_monitoring.genAICaptureMessageContent | bool | `false` | Enable GenAI capture message content. When enabled, the agent captures message content for GenAI interactions. Use with caution. |
| httpPathNormalizationPatterns | list | `[]` | HTTP path normalization patterns. Each pattern must contain at least one `*` wildcard. Use a `!` prefix for exclusion patterns to preserve paths as-is (skip auto-clustering). Patterns are applied before auto-clustering and take precedence over it. (Example: `["/api/users/*", "/api/orders/*", "!/health/*"]`) |
| httpBodyLimitBytes | string | `""` | Maximum number of bytes captured from an HTTP request/response body. Default: 1048576 (1MB) when `ai_monitoring.enabled` is 'true' or 'auto', otherwise 1024 (1KB). Increase this value if AI monitoring payloads are being truncated. (Example: 2097152 for 2MB) |
| entityLabels | object | `{}` | Custom labels to be added to all entities reported by the eBPF agent. Sent as the `NEW_RELIC_LABELS` environment variable in the format `key1:value1;key2:value2`. (Example: `entityLabels: { "datacenter": "us-east-1", "environment": "production" }`) |
| logDataFilters.applicationLogReporting.enabled | string | `true` | Enable logs collection from the entities matching the filters below. |
| logDataFilters.applicationLogReporting.fileRegex | string | `".*\\.log$"` | Regex to match log file names to include. |
| logDataFilters.applicationLogReporting.logLevelThreshold | string | "INFO | Minimum log level to report (e.g., TRACE, DEBUG, INFO, WARN, ERROR). Default: INFO |
| logDataFilters.applicationLogReporting.keepFileEntityRegex | string | `".*"` | Regex to match entity names to keep logs from log files. |
| logDataFilters.applicationLogReporting.keepStdStreamEntityRegex | string | `".*"` | Regex to match entity names to keep logs from stdout and stderr. |
| logDataFilters.applicationLogReporting.maxSamplesPerMinute | int | `10000` | Maximum number of log samples to collect per minute from an entity. |
| logDataFilters.tcpLogReporting.enabled | bool | `false` | Enable the TCP log listeners. A connection idle for 60 s is closed; the idle timer restarts only after each 64 bytes received, so a sender that writes less than that per minute (e.g. a heartbeat) is disconnected and must reconnect. |
| logDataFilters.tcpLogReporting.maxConnections | int | `256` | Max concurrent TCP connections, shared by all TCP addresses. At the cap, a new connection is accepted and the stalest one is closed. |
| logDataFilters.tcpLogReporting.addresses | list | `[]` | Addresses to listen on, as a list of `address` entries: `":<port>"` (all interfaces), `"<name>:<port>"` (DNS name or Kubernetes Service, resolved at start) or `"<ip>:<port>"` (that IP only). An entry may have a `tls` block: `enabled`, `secretName` (required when enabled: a Secret in the release namespace holding the PEM certificate and key, mounted read-only at `/etc/nr-ebpf/tls/<secretName>`), `certKey` (default `tls.crt`), `keyKey` (default `tls.key`) and `clientCaKey` (optional, turns on mutual TLS). These three are the names of keys inside the Secret: `certKey` for the certificate, `keyKey` for the private key and `clientCaKey` for the CA that signed the client certificates. |
| logDataFilters.httpLogReporting.enabled | bool | `false` | Enable the HTTP log listeners. Extracts the log payload from the body of any HTTP/1.x request that has a Content-Length; chunked Transfer-Encoding is unsupported. Address binding, TLS, and idle timeouts match TCP behavior. |
| logDataFilters.httpLogReporting.maxConnections | int | `256` | Max concurrent HTTP connections, shared by all HTTP addresses, separate from the TCP cap. At the cap, a new connection is accepted and the stalest one is closed. |
| logDataFilters.httpLogReporting.addresses | list | `[]` | Addresses to listen on, as a list of `address` entries: `":<port>"` (all interfaces), `"<name>:<port>"` (DNS name or Kubernetes Service, resolved at start) or `"<ip>:<port>"` (that IP only). An entry may have a `tls` block: `enabled`, `secretName` (required when enabled: a Secret in the release namespace holding the PEM certificate and key, mounted read-only at `/etc/nr-ebpf/tls/<secretName>`), `certKey` (default `tls.crt`), `keyKey` (default `tls.key`) and `clientCaKey` (optional, turns on mutual TLS). These three are the names of keys inside the Secret: `certKey` for the certificate, `keyKey` for the private key and `clientCaKey` for the CA that signed the client certificates. |
| logDataFilters.udpLogReporting.enabled | bool | `false` | Enable the UDP log listeners. Binds one connectionless socket per address with no concurrency limit, discarding datagrams upon receipt. |
| logDataFilters.udpLogReporting.addresses | list | `[]` | Addresses to listen on, as a list of `address` entries: `":<port>"` (all interfaces), `"<name>:<port>"` (DNS name or Kubernetes Service, resolved at start) or `"<ip>:<port>"` (that IP only). UDP has no TLS. |
| logDataFilters.syslogLogReporting.enabled | bool | `false` | Capture logs written to the local syslog socket. |
| logDataFilters.journaldLogReporting.enabled | bool | `false` | Capture logs written to the systemd journal. |
| networkMetricsDataFilter.dropPodLabels | object | `{}` | Pod labels to match for filtering Network metrics data. Empty map means no label-based filtering. (Example: dropPodLabels: `{ "app": "frontend", "env": "production" }`) |
| networkMetricsDataFilter.dropEntityName | list | `[]` | List of entity names to drop Network metrics data for |
| networkMetricsDataFilter.keepEntityName | list | `[]` | List of entity names to always keep Network metrics data. By default all entities are kept/enabled. This config bypasses `dropEntityName` filter. |
| networkMetricsReporting | string | `true` | Enable network metrics reporting. When enabled, the agent collects and reports network metrics including TCP statistics. RENAMED from `tcpStatsReporting`. The old name is deprecated however backward compatibility is supported. |
| nodeSelector | object | `{}` | Sets all pods' node selector. Can be configured also with `global.nodeSelector` |
| nrStaging | bool | `false` | Endpoint to export data to via the otel collector. NR prod (otlp.nr-data.net:443) by default. Staging (staging-otlp.nr-data.net:443) otherwise. |
| podLabels | object | `{}` | Additional labels for chart pods. |
| podSecurityContext | object | `{}` | Sets all pods' podSecurityContext. Can be configured also with `global.securityContext.pod` |
| priorityClassName | string | `""` | Sets pod's priorityClassName. Can be configured also with `global.priorityClassName` |
| protocols.amqp.enabled | bool | `true` | Enable tracing of the AMQP protocol. |
| protocols.amqp.spans.enabled | bool | `true` | Export spans for the AMQP protocol. |
| protocols.amqp.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.cass.enabled | bool | `true` | Enable tracing of the Cassandra protocol. |
| protocols.cass.spans.enabled | bool | `true` | Export spans for the Cassandra protocol. |
| protocols.cass.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.dns.enabled | bool | `true` | Enable tracing of the DNS protocol. |
| protocols.dns.spans.enabled | bool | `true` | Export spans for the DNS protocol. |
| protocols.dns.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.http.enabled | bool | `true` | Enable tracing of the HTTP protocol. |
| protocols.http.spans.enabled | bool | `true` | Export spans for the HTTP protocol. |
| protocols.http.spans.samplingErrorRate | string | `""` | samplingErrorRate represents the error rate threshold for an HTTP route where surpassing it would mean the corresponds spans of the route are exported. Options: 1-100 |
| protocols.http.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.kafka.enabled | bool | `true` | Enable tracing of the Kafka protocol. |
| protocols.kafka.spans.enabled | bool | `true` | Export spans for the Kafka protocol. |
| protocols.kafka.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.mongodb.enabled | bool | `true` | Enable tracing of the MongoDB protocol. |
| protocols.mongodb.spans.enabled | bool | `true` | Export spans for the MongoDB protocol. |
| protocols.mongodb.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.mysql.enabled | bool | `true` | Enable tracing of the MySQL protocol. |
| protocols.mysql.spans.enabled | bool | `true` | Export spans for the MySQL protocol. |
| protocols.mysql.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.pgsql.enabled | bool | `true` | Enable tracing of the PostgreSQL protocol. |
| protocols.pgsql.spans.enabled | bool | `true` | Export spans for the PostgreSQL protocol. |
| protocols.pgsql.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.redis.enabled | bool | `true` | Enable tracing of the Redis protocol. |
| protocols.redis.spans.enabled | bool | `true` | Export spans for the Redis protocol. |
| protocols.redis.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.global.max_unlinked_spans | string | `"100"` | Controls maximum unlinked spans reported per protocol. Set to 0 to disable limit. Unlinked spans are spans that the eBPF agent captures but cannot associate with its parent. |
| protocols.global.unlinked_spans_error_quota_percentage | string | `"30"` | Reserves a configurable percentage of the unlinked span quota for error spans, ensuring error visibility even when normal spans arrive first. |
| protocols.thrift.enabled | bool | `true` | Enable tracing of the Thrift protocol. |
| protocols.thrift.spans.enabled | bool | `true` | Export spans for the Thrift protocol. |
| protocols.thrift.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.thrift.spans.samplingErrorRate | string | `""` | samplingErrorRate represents the error rate threshold for an HTTP route where surpassing it would mean the corresponding spans of the route are exported. Options: 1-100 |
| protocols.dynamodb.enabled | bool | `true` | Enable tracing of the DynamoDB protocol. |
| protocols.dynamodb.spans.enabled | bool | `true` | Export spans for the DynamoDB protocol. |
| protocols.dynamodb.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.mssql.enabled | bool | `true` | Enable tracing of the MSSQL protocol. |
| protocols.mssql.spans.enabled | bool | `true` | Export spans for the MSSQL protocol. |
| protocols.mssql.spans.samplingLatency | string | `"p50"` | Sampling latency threshold for the exported spans. Options: any percentile from p0 to p99 (e.g. p0, p1, p5, p10, p50, p90, p99). |
| protocols.websocket.enabled | bool | `true` | Enable tracing of the WebSocket protocol. |
| protocols.websocket.includeServerLocalPort | bool | `false` | Reports local_port / server.port on INCOMING (server-side) WebSocket metrics. Off by default: adds one series per listener, which explodes when a process listens on many ports. |
| protocols.websocket.includeClientRemotePort | bool | `false` | Reports remote_port / server.port on OUTGOING (client-side) WebSocket metrics. Off by default: adds one series per upstream port, which explodes with many upstreams. |
| stirlingSources | string | `"socket_tracer,tcp_stats"` | The source connectors (and data export scripts) to enable. Note that socket_tracer tracks http, mysql, redis, mongodb, amqp, cassandra, dns, and postgresql while tcp_stats tracks TCP metrics. |
| tolerations | list | `[]` | Sets all pods' tolerations to node taints. Can be configured also with `global.tolerations` |

## Common Errors

### Exporting Errors

If the `nr-ebpf-agent` container logs indicate that the scripts are failing to export data, and you are running an agent version older than 1.7.0, ensure that Linux headers are installed on the host. Verify that the `nr-ebpf-agent` container logs indicate that the Linux header files were found and that the Stirling data tables were initialized. These logs should be written as the agent is booting up (towards the beginning of the output). Agent versions 1.7.0 and above use CO-RE/BTF and do not require kernel headers.

## Maintainers

* kkhandelwal
* bsanwarwala