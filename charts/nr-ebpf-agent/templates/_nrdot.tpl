{{/*
Effective Kubernetes-infrastructure (nrdot collector) enablement.
Returns "true" (truthy) when either the granular `nrdotCollector.enabled` is set
OR the `infra.enabled` UX alias is set; otherwise "" (falsy). Every template that
gates on the collector must go through this so the alias is honored everywhere.
*/}}
{{- define "nr-ebpf-agent.nrdotCollector.enabled" -}}
{{- if or .Values.nrdotCollector.enabled (default dict .Values.infra).enabled -}}true{{- end -}}
{{- end -}}

{{/*
Effective REPORT_INFRA value for the eBPF agent.
An explicit, non-empty `reportInfra` always wins. When it is left empty (default),
derive it from the `infra.enabled` alias: "auto" when infra is enabled (eBPF-only process
and cgroup metrics; host system.* metrics come from the per-node nrdot collector), "false" otherwise.
*/}}
{{- define "nr-ebpf-agent.reportInfra" -}}
{{- $ri := .Values.reportInfra | toString -}}
{{- if $ri -}}
{{- $ri -}}
{{- else if (default dict .Values.infra).enabled -}}
auto
{{- else -}}
false
{{- end -}}
{{- end -}}

{{/*
Return the nrdot collector image reference.
Precedence: local registry (nrdotCollector.image.registry) > global (global.images.registry) > docker.io
*/}}
{{- define "nr-ebpf-agent.nrdot.image" -}}
{{- $registry := .Values.nrdotCollector.image.registry -}}
{{- if not $registry -}}
  {{- if and .Values.global .Values.global.images .Values.global.images.registry -}}
    {{- $registry = .Values.global.images.registry -}}
  {{- else -}}
    {{- $registry = "docker.io" -}}
  {{- end -}}
{{- end -}}
{{- printf "%s/%s:%s" $registry .Values.nrdotCollector.image.repository .Values.nrdotCollector.image.tag -}}
{{- end -}}

{{/*
Return the nrdot collector imagePullPolicy.
Precedence: local (nrdotCollector.image.pullPolicy) > global (global.images.pullPolicy) > IfNotPresent
*/}}
{{- define "nr-ebpf-agent.nrdot.imagePullPolicy" -}}
{{- if .Values.nrdotCollector.image.pullPolicy -}}
  {{- .Values.nrdotCollector.image.pullPolicy -}}
{{- else if and .Values.global (hasKey .Values.global "images") (hasKey .Values.global.images "pullPolicy") .Values.global.images.pullPolicy -}}
  {{- .Values.global.images.pullPolicy -}}
{{- else -}}
  {{- "IfNotPresent" -}}
{{- end -}}
{{- end -}}

{{/*
Return the kubectl image reference for the nrdot-get-allocatable init container.
Precedence: local (nrdotCollector.kubectlImage.registry) > global > docker.io
*/}}
{{- define "nr-ebpf-agent.nrdot.kubectlImage" -}}
{{- $registry := .Values.nrdotCollector.kubectlImage.registry -}}
{{- if not $registry -}}
  {{- if and .Values.global .Values.global.images .Values.global.images.registry -}}
    {{- $registry = .Values.global.images.registry -}}
  {{- else -}}
    {{- $registry = "docker.io" -}}
  {{- end -}}
{{- end -}}
{{- printf "%s/%s:%s" $registry .Values.nrdotCollector.kubectlImage.repository .Values.nrdotCollector.kubectlImage.tag -}}
{{- end -}}

{{/*
Return the kubectl init-container imagePullPolicy.
Precedence: local > global > IfNotPresent
*/}}
{{- define "nr-ebpf-agent.nrdot.kubectlImagePullPolicy" -}}
{{- if .Values.nrdotCollector.kubectlImage.pullPolicy -}}
  {{- .Values.nrdotCollector.kubectlImage.pullPolicy -}}
{{- else if and .Values.global (hasKey .Values.global "images") (hasKey .Values.global.images "pullPolicy") .Values.global.images.pullPolicy -}}
  {{- .Values.global.images.pullPolicy -}}
{{- else -}}
  {{- "IfNotPresent" -}}
{{- end -}}
{{- end -}}

{{/*
nrdot pernode config name (per-node DaemonSet).
*/}}
{{- define "nr-ebpf-agent.nrdot.configName.pernode" -}}
{{- printf "%s-nrdot-pernode" (include "nr-ebpf-agent.fullname" .) -}}
{{- end -}}

{{/*
Name of the per-node nrdot collector's Service.
*/}}
{{- define "nr-ebpf-agent.nrdot.pernode.serviceName" -}}
{{- printf "%s-nrdot-pernode" (include "nr-ebpf-agent.fullname" .) -}}
{{- end -}}

{{/*
host:port of the per-node collector's OTLP/gRPC receiver through that Service. Its
internalTrafficPolicy is Local, so a caller reaches the collector on its own node.
*/}}
{{- define "nr-ebpf-agent.nrdot.pernode.otlpGrpcAddress" -}}
{{- printf "%s.%s.svc.%s:%v" (include "nr-ebpf-agent.nrdot.pernode.serviceName" .) .Release.Namespace .Values.kubernetesClusterDomain .Values.nrdotCollector.otlpReceiver.grpcPort -}}
{{- end -}}

{{/*
nrdot cluster config name (Deployment).
*/}}
{{- define "nr-ebpf-agent.nrdot.configName.cluster" -}}
{{- printf "%s-nrdot-cluster" (include "nr-ebpf-agent.fullname" .) -}}
{{- end -}}

{{/*
nrdot control-plane config name (control-plane DaemonSet).
*/}}
{{- define "nr-ebpf-agent.nrdot.configName.controlplane" -}}
{{- printf "%s-nrdot-controlplane" (include "nr-ebpf-agent.fullname" .) -}}
{{- end -}}

{{/*
Cluster name (local `cluster` or `global.cluster`).
*/}}
{{- define "nr-ebpf-agent.nrdot.clusterName" -}}
{{- if .Values.global }}{{ .Values.global.cluster | default .Values.cluster }}{{ else }}{{ .Values.cluster }}{{ end -}}
{{- end -}}

{{/*
Per-account license-key env vars for nrdot direct mode (NR_INGEST_KEY_<i>), sourced
from the chart Secret. Index-aligned (sorted namespaces) with the generated config
and the Secret data keys. Reused by the per-node DaemonSet and the cluster Deployment.
Emit at column 0; call with `| nindent <n>`.
*/}}
{{- define "nr-ebpf-agent.nrdot.perAccountKeyEnv" -}}
{{- range $i, $ns := (keys .Values.namespaceLicenseKeys | sortAlpha) }}
- name: NR_INGEST_KEY_{{ $i }}
  valueFrom:
    secretKeyRef:
      name: nr-ebpf-agent-secrets
      key: NR_INGEST_KEY_{{ $i }}
{{- end }}
{{- end -}}

{{/*
name/key of the Secret holding the default license key: the chart Secret when a
license key is set, else the user's custom secret (customSecretName/customSecretLicenseKey).
Shared by the eBPF agent and the nrdot collectors. Emit at column 0; call with `| nindent <n>`.
*/}}
{{- define "nr-ebpf-agent.licenseKeySecretRef" -}}
{{- if (include "newrelic.common.license._licenseKey" .) -}}
name: nr-ebpf-agent-secrets
key: NEW_RELIC_LICENSE_KEY
{{- else -}}
name: {{ include "newrelic.common.license._customSecretName" . }}
key: {{ include "newrelic.common.license._customSecretKey" . }}
{{- end -}}
{{- end -}}

{{/*
Egress env for an nrdot collector container: the NR OTLP endpoint, the default
license key and the per-namespace keys (NR_INGEST_KEY_<i>). nrdot always exports
straight to New Relic. Emit at column 0; call with `| nindent <n>`.
*/}}
{{- define "nr-ebpf-agent.nrdot.egressEnv" -}}
- name: NR_OTLP_ENDPOINT
  value: {{ include "newrelic.common.otlp_endpoint" . }}
- name: NEW_RELIC_LICENSE_KEY
  valueFrom:
    secretKeyRef:
      {{- include "nr-ebpf-agent.licenseKeySecretRef" . | nindent 6 }}
{{ include "nr-ebpf-agent.nrdot.perAccountKeyEnv" . }}
{{- with .Values.nrdotCollector.goGC }}
- name: GOGC
  value: {{ . | quote }}
{{- end }}
{{- end -}}

{{/*
OHI / discovery config injection (minimal). extraConfig is a merge-delta spliced into the
per-node collector config. Helpers take { "ctx": $, "roleKey": "sidecar" }.
*/}}

{{/* extraConfig section (receivers|processors|extensions|pipelines) as YAML, or empty. Needs a "section" key. */}}
{{- define "nr-ebpf-agent.nrdot.extraConfig.section" -}}
{{- $v := dig .roleKey "configMap" "extraConfig" .section dict .ctx.Values.nrdotCollector -}}
{{- if $v }}{{ toYaml $v }}{{ end -}}
{{- end -}}

{{/*
Every key of extraConfig.extensions, as a leading-comma CSV (", a, b") appended to the base
[health_check] list. Keys are a MAP so separate -f fragments merge instead of replacing a list.
*/}}
{{- define "nr-ebpf-agent.nrdot.extraConfig.serviceExtensionsCsv" -}}
{{- $ec := dig .roleKey "configMap" "extraConfig" dict .ctx.Values.nrdotCollector -}}
{{- range $k := (keys (dig "extensions" dict $ec) | sortAlpha) }}{{- if ne $k "health_check" }}, {{ $k }}{{ end }}{{- end -}}
{{- end -}}

{{/* envFrom: one optional secretRef per key of extraEnvFromSecrets (map, so fragments merge). */}}
{{- define "nr-ebpf-agent.nrdot.envFrom" -}}
{{- $sm := dig .roleKey "extraEnvFromSecrets" dict .ctx.Values.nrdotCollector -}}
{{- $ef := list -}}
{{- range $n := (keys $sm | sortAlpha) }}
{{- $ef = append $ef (dict "secretRef" (dict "name" $n "optional" true)) -}}
{{- end -}}
{{- if $ef }}{{ toYaml $ef }}{{ end -}}
{{- end -}}

{{/*
nrdotCollector.dataFilters (drop/keep by namespace, pod labels, entity name). Mirrors the eBPF
agent's allDataFilters: a keep* list takes precedence over its drop* counterpart. Data that does
not carry the attribute at all (e.g. node-level metrics have no namespace) is never filtered.
Pod labels are extracted by k8s_attributes into temporary `nr.filter.pod.label.<key>` resource
attributes and removed again after the filter.
*/}}

{{/* Pod label map actually in effect (keepPodLabels wins). */}}
{{- define "nr-ebpf-agent.nrdot.dataFilters.podLabels" -}}
{{- $f := .Values.nrdotCollector.dataFilters | default dict -}}
{{- toYaml (ternary ($f.keepPodLabels | default dict) ($f.dropPodLabels | default dict) (not (empty $f.keepPodLabels))) -}}
{{- end -}}

{{/* k8s_attributes `extract.labels` entries for the filtered pod labels, or empty. */}}
{{- define "nr-ebpf-agent.nrdot.dataFilters.extractLabels" -}}
{{- $labels := include "nr-ebpf-agent.nrdot.dataFilters.podLabels" . | fromYaml -}}
{{- $out := list -}}
{{- range $k := keys $labels | sortAlpha }}
{{- $out = append $out (dict "tag_name" (printf "nr.filter.pod.label.%s" $k) "key" $k "from" "pod") -}}
{{- end -}}
{{- if $out }}{{ toYaml $out }}{{ end -}}
{{- end -}}

{{/* OTTL drop conditions (YAML list), or empty when no filter is configured. */}}
{{- define "nr-ebpf-agent.nrdot.dataFilters.conditions" -}}
{{- $f := .Values.nrdotCollector.dataFilters | default dict -}}
{{- $conds := list -}}
{{- /* namespaces */ -}}
{{- $nsAttr := `resource.attributes["k8s.namespace.name"]` -}}
{{- if $f.keepNamespaces }}
{{- $eq := list -}}{{- range $f.keepNamespaces }}{{- $eq = append $eq (printf "%s == %s" $nsAttr (. | quote)) -}}{{- end -}}
{{- $conds = append $conds (printf "%s != nil and not (%s)" $nsAttr (join " or " $eq)) -}}
{{- else if $f.dropNamespaces }}
{{- $eq := list -}}{{- range $f.dropNamespaces }}{{- $eq = append $eq (printf "%s == %s" $nsAttr (. | quote)) -}}{{- end -}}
{{- $conds = append $conds (join " or " $eq) -}}
{{- end }}
{{- /* pod labels: every key=value pair must match (AND) */ -}}
{{- $labels := include "nr-ebpf-agent.nrdot.dataFilters.podLabels" . | fromYaml -}}
{{- if $labels }}
{{- $eq := list -}}
{{- range $k, $v := $labels }}{{- $eq = append $eq (printf `resource.attributes["nr.filter.pod.label.%s"] == %s` $k (toString $v | quote)) -}}{{- end -}}
{{- if $f.keepPodLabels }}
{{- $conds = append $conds (printf `resource.attributes["k8s.pod.name"] != nil and not (%s)` (join " and " $eq)) -}}
{{- else }}
{{- $conds = append $conds (printf "(%s)" (join " and " $eq)) -}}
{{- end }}
{{- end }}
{{- /* entity name: matched against the pod / workload name attributes */ -}}
{{- $entAttrs := list "k8s.pod.name" "k8s.deployment.name" "k8s.daemonset.name" "k8s.statefulset.name" "k8s.cronjob.name" "k8s.job.name" -}}
{{- $names := ternary $f.keepEntityName $f.dropEntityName (not (empty $f.keepEntityName)) -}}
{{- if $names }}
{{- $eq := list -}}{{- $present := list -}}
{{- range $a := $entAttrs }}
{{- $present = append $present (printf `resource.attributes["%s"] != nil` $a) -}}
{{- range $n := $names }}{{- $eq = append $eq (printf `resource.attributes["%s"] == %s` $a ($n | quote)) -}}{{- end -}}
{{- end }}
{{- if $f.keepEntityName }}
{{- $conds = append $conds (printf "(%s) and not (%s)" (join " or " $present) (join " or " $eq)) -}}
{{- else }}
{{- $conds = append $conds (join " or " $eq) -}}
{{- end }}
{{- end }}
{{- if $conds }}{{ toYaml $conds }}{{ end -}}
{{- end -}}

{{/* Pipeline processor CSV ("filter/user_data_filters, transform/user_data_filters_cleanup, ") or empty. */}}
{{- define "nr-ebpf-agent.nrdot.dataFilters.pipelineProcs" -}}
{{- if include "nr-ebpf-agent.nrdot.dataFilters.conditions" . }}filter/user_data_filters, {{ if include "nr-ebpf-agent.nrdot.dataFilters.extractLabels" . }}transform/user_data_filters_cleanup, {{ end }}{{ end -}}
{{- end -}}

{{/* Processor definitions to splice under `processors:`, or empty. */}}
{{- define "nr-ebpf-agent.nrdot.dataFilters.processors" -}}
{{- with (include "nr-ebpf-agent.nrdot.dataFilters.conditions" .) -}}
filter/user_data_filters:
  error_mode: ignore
  metrics:
    metric:
{{ . | indent 6 }}
  logs:
    log_record:
{{ . | indent 6 }}
  traces:
    span:
{{ . | indent 6 }}
{{- if include "nr-ebpf-agent.nrdot.dataFilters.extractLabels" $ }}
transform/user_data_filters_cleanup:
  error_mode: ignore
  metric_statements:
    - context: resource
      statements:
        - delete_matching_keys(resource.attributes, "^nr\\.filter\\.pod\\.label\\..*")
{{- end }}
{{- end -}}
{{- end -}}

{{/* Names of the filter processors that exist for the current values (list as YAML), or empty. */}}
{{- define "nr-ebpf-agent.nrdot.dataFilters.processorNames" -}}
{{- $names := list -}}
{{- if include "nr-ebpf-agent.nrdot.dataFilters.conditions" . }}
{{- $names = append $names "filter/user_data_filters" -}}
{{- if include "nr-ebpf-agent.nrdot.dataFilters.extractLabels" . }}{{- $names = append $names "transform/user_data_filters_cleanup" -}}{{- end }}
{{- end }}
{{- if $names }}{{ toYaml $names }}{{ end -}}
{{- end -}}

{{/*
extraConfig.pipelines with the data filters injected, so OHI / discovery fragments need no
knowledge of the base config: the filter processors are inserted before the pipeline's `batch`
processor (appended when there is none). Pipelines that already list them are left alone.
No filters configured, or dataFilters.applyToExtraConfigPipelines=false: pipelines are emitted
as given. Pod-label filtering needs `k8s_attributes` earlier in the pipeline; without it the
label filter simply never matches (data is kept).
*/}}
{{- define "nr-ebpf-agent.nrdot.extraConfig.pipelinesFiltered" -}}
{{- $pipes := deepCopy (dig .roleKey "configMap" "extraConfig" "pipelines" dict .ctx.Values.nrdotCollector) -}}
{{- $f := .ctx.Values.nrdotCollector.dataFilters | default dict -}}
{{- $names := include "nr-ebpf-agent.nrdot.dataFilters.processorNames" .ctx | fromYamlArray -}}
{{- if and $names (ne (toString $f.applyToExtraConfigPipelines) "false") }}
{{- range $k, $p := $pipes }}
{{- $procs := $p.processors | default list -}}
{{- if not (has (first $names) $procs) }}
{{- $new := list -}}{{- $done := false -}}
{{- range $item := $procs }}
{{- if and (not $done) (or (eq (toString $item) "batch") (hasPrefix "batch/" (toString $item))) }}{{- $new = concat $new $names -}}{{- $done = true -}}{{- end }}
{{- $new = append $new $item -}}
{{- end }}
{{- if not $done }}{{- $new = concat $new $names -}}{{- end }}
{{- $_ := set $p "processors" $new -}}
{{- end }}
{{- end }}
{{- end }}
{{- if $pipes }}{{ toYaml $pipes }}{{ end -}}
{{- end -}}
