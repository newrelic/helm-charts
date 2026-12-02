{{/*
Effective Kubernetes-infrastructure (nrdot collector) enablement.
Returns "true" (truthy) when either the granular `nrdotCollector.enabled` is set
OR the `infra.enabled` UX alias is set; otherwise "" (falsy). Every template that
gates on the collector must go through this so the alias is honored everywhere.
*/}}
{{- define "nr-ebpf-agent.nrdotCollector.enabled" -}}
{{- if or .Values.nrdotCollector.enabled (ne (include "nr-ebpf-agent.reportInfra" .) "false") -}}true{{- end -}}
{{- end -}}

{{/*
infra.enabled as "auto", "true" or "false": the eBPF agent's REPORT_INFRA and the nrdot
collectors' mode (see components/nrdot.yaml).
*/}}
{{- define "nr-ebpf-agent.reportInfra" -}}
{{- $m := (default dict .Values.infra).enabled | toString -}}
{{- if not (has $m (list "auto" "true" "false")) -}}
{{- fail (printf "infra.enabled must be true, false or \"auto\", got %q" $m) -}}
{{- end -}}
{{- $m -}}
{{- end -}}

{{/*
The nrdot collectors follow infra.enabled like the agent: "auto" stands down when a traditional
infra agent is present, "true" always reports, "false" reports no infra (the cluster Deployment,
control plane and KSM aren't rendered; the per-node collector runs only its OTLP pipelines).
*/}}
{{- define "nr-ebpf-agent.nrdot.infraEnabled" -}}
{{- if and (include "nr-ebpf-agent.nrdotCollector.enabled" .) (ne (include "nr-ebpf-agent.reportInfra" .) "false") -}}true{{- end -}}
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
nrdot cluster collector ServiceAccount name (Deployment).
*/}}
{{- define "nr-ebpf-agent.nrdot.clusterServiceAccountName" -}}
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
