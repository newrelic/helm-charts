{{/*
eBPF-infra stand-down (infraDetection). Before each workload's main container starts, the
detect-infra script (a detect-infra init container; inside nrdot-get-allocatable on the
per-node collector) makes one cluster-wide K8s API read and writes "report" or "suppress".
On "suppress" the eBPF agent runs with REPORT_INFRA=false and the nrdot collectors load a
config without their infra pipelines. The infra-watcher sidecar in the cluster collector pod
repeats the read and restarts the workloads whose pods decided otherwise, so installing or
removing classic infra later takes effect without a chart upgrade.
*/}}

{{/* Detection runs only for "auto"; an explicit "true" or "false" is applied as set. */}}
{{- define "nr-ebpf-agent.infraDetection.agent" -}}
{{- if eq (include "nr-ebpf-agent.reportInfra" .) "auto" -}}true{{- end -}}
{{- end -}}

{{- define "nr-ebpf-agent.infraDetection.nrdot" -}}
{{- if and (include "nr-ebpf-agent.nrdotCollector.enabled" .) (include "nr-ebpf-agent.infraDetection.agent" .) -}}true{{- end -}}
{{- end -}}

{{/* Per-node collector drops its infra pipelines: on "suppress", or always with infra.enabled false. */}}
{{- define "nr-ebpf-agent.infraDetection.pernodeTrim" -}}
{{- if and (include "nr-ebpf-agent.nrdotCollector.enabled" .) (ne (include "nr-ebpf-agent.reportInfra" .) "true") -}}true{{- end -}}
{{- end -}}

{{/* Gates the shared ConfigMap and the RBAC rule. */}}
{{- define "nr-ebpf-agent.infraDetection.any" -}}
{{- if or (include "nr-ebpf-agent.infraDetection.agent" .) (include "nr-ebpf-agent.infraDetection.nrdot" .) -}}true{{- end -}}
{{- end -}}

{{/* The watcher lives in the cluster collector pod, so it needs that pod. */}}
{{- define "nr-ebpf-agent.infraDetection.watch" -}}
{{- $w := (default dict (default dict .Values.infraDetection).watcher) -}}
{{- if and (include "nr-ebpf-agent.infraDetection.any" .) (include "nr-ebpf-agent.nrdot.infraEnabled" .) (gt (int (default 0 $w.intervalSeconds)) 0) -}}true{{- end -}}
{{- end -}}

{{/*
Workloads that run detection, as "<kind>/<name>=<pod app label>=<init container>" separated by
spaces. The cluster collector Deployment comes last: restarting it restarts the watcher.
*/}}
{{- define "nr-ebpf-agent.infraDetection.watchedWorkloads" -}}
{{- $fullname := include "nr-ebpf-agent.fullname" . -}}
{{- $w := list -}}
{{- if (include "nr-ebpf-agent.infraDetection.agent" .) -}}
{{- $w = append $w "daemonset/nr-ebpf-agent=nr-ebpf-agent=detect-infra" -}}
{{- end -}}
{{- if (include "nr-ebpf-agent.infraDetection.nrdot" .) -}}
{{- $w = append $w (printf "daemonset/%s-nrdot-pernode=nr-ebpf-agent-nrdot-pernode=nrdot-get-allocatable" $fullname) -}}
{{- if (include "nr-ebpf-agent.controlPlane.shouldScrape" .) -}}
{{- $w = append $w (printf "daemonset/%s-nrdot-controlplane=nr-ebpf-agent-nrdot-controlplane=detect-infra" $fullname) -}}
{{- end -}}
{{- $w = append $w (printf "deployment/%s-nrdot-cluster=nr-ebpf-agent-nrdot-cluster=detect-infra" $fullname) -}}
{{- end -}}
{{- join " " $w -}}
{{- end -}}

{{/*
detect-infra init container. Pass (dict "ctx" . "stage" (dict "src" ... "dst" ... "standdown" ...))
to also stage the collector config; the caller then mounts nrdot-config at /temp-config and
nrdot-config-final at /final-config.
*/}}
{{- define "nr-ebpf-agent.infraDetection.initContainer" -}}
{{- $ctx := .ctx -}}
- name: detect-infra
  image: {{ include "nr-ebpf-agent.nrdot.kubectlImage" $ctx }}
  imagePullPolicy: {{ include "nr-ebpf-agent.nrdot.kubectlImagePullPolicy" $ctx }}
  command: ["/bin/sh", "/scripts/detect-infra-agent.sh"]
  securityContext:
    allowPrivilegeEscalation: false
    capabilities:
      drop: ["ALL"]
  env:
    {{- if not .stage }}
    - name: INFRA_MODE_PATH
      value: /shared/infra-mode
    {{- end }}
    - name: INFRA_MODE_ON_ERROR
      value: {{ $ctx.Values.infraDetection.onError | quote }}
    {{- with .stage }}
    - name: NRDOT_SRC_CONFIG
      value: {{ .src }}
    - name: NRDOT_DST_CONFIG
      value: {{ .dst }}
    - name: NRDOT_STANDDOWN_CONFIG
      value: {{ .standdown }}
    {{- end }}
  volumeMounts:
    - name: infra-detect-script
      mountPath: /scripts
      readOnly: true
    {{- if .stage }}
    - name: nrdot-config
      mountPath: /temp-config
    - name: nrdot-config-final
      mountPath: /final-config
    {{- else }}
    - name: infra-mode
      mountPath: /shared
    {{- end }}
{{- end -}}

{{- define "nr-ebpf-agent.infraDetection.volumes" -}}
- name: infra-detect-script
  configMap:
    name: {{ include "nr-ebpf-agent.fullname" . }}-infra-detect
    defaultMode: 0755
{{- end -}}

{{/*
No-op collector config staged on "suppress". A config needs at least one pipeline and nrdot
has no nop component, so an otlp receiver on a loopback port nothing sends to feeds a debug
exporter. hostNetwork collectors on one node need distinct ports, and the control-plane
collector must keep internal telemetry off (the per-node collector owns 127.0.0.1:8888).
Args: (dict "healthPort" <int> "otlpPort" <int> "noTelemetry" <bool>)
*/}}
{{- define "nr-ebpf-agent.infraDetection.standdownConfig" -}}
receivers:
  otlp:
    protocols:
      grpc:
        endpoint: 127.0.0.1:{{ .otlpPort }}
exporters:
  debug: {}
extensions:
  health_check:
    endpoint: 0.0.0.0:{{ .healthPort }}
service:
  extensions: [health_check]
  {{- if .noTelemetry }}
  telemetry:
    metrics:
      level: none
  {{- end }}
  pipelines:
    metrics:
      receivers: [otlp]
      exporters: [debug]
{{- end -}}
