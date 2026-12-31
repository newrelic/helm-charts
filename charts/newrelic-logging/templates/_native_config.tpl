{{/*
Native (YAML) Fluent Bit configuration. Only rendered when fluentBit.config.format is "native".
*/}}

{{/*
Returns the config format ("legacy" or "native"). Fails on any other value.
*/}}
{{- define "newrelic-logging.config.format" -}}
{{- $format := (.Values.fluentBit.config.format | default "legacy") -}}
{{- if not (has $format (list "legacy" "native")) -}}
  {{- fail (printf "fluentBit.config.format must be 'legacy' or 'native', got '%s'" $format) -}}
{{- end -}}
{{- $format -}}
{{- end -}}

{{/*
Fails when native mode cannot be used: unsupported plugin image, Windows enabled, or
legacy-only values that would be silently dropped.
*/}}
{{- define "newrelic-logging.native.validate" -}}
{{- if eq (include "newrelic-logging.config.format" .) "native" -}}
  {{- if .Values.enableWindows -}}
    {{- fail "fluentBit.config.format 'native' is not supported on Windows yet. Set enableWindows to false or use 'legacy'." -}}
  {{- end -}}
  {{- $tag := (.Values.image.tag | default .Chart.AppVersion | toString | trimPrefix "v") -}}
  {{- if regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+" $tag -}}
    {{- $semver := regexFind "^[0-9]+\\.[0-9]+\\.[0-9]+" $tag -}}
    {{- if not (semverCompare ">=2.2.0" $semver) -}}
      {{- fail (printf "fluentBit.config.format 'native' needs newrelic-fluentbit-output image >= 2.2.0 (Fluent Bit 3.2), got '%s'" $tag) -}}
    {{- end -}}
  {{- end -}}
  {{- range $key := (list "extraInputs" "extraFilters" "extraOutputs" "parsers") -}}
    {{- if (get $.Values.fluentBit.config $key) -}}
      {{- fail (printf "fluentBit.config.%s is classic config and is ignored in native mode. Move it to fluentBit.config.native.files or remove it." $key) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{/*
Root fluent-bit.yaml: includes the customer files and holds the default pipeline.
*/}}
{{- define "newrelic-logging.native.config" -}}
{{- $native := (.Values.fluentBit.config.native | default dict) -}}
{{- $lowData := (include "newrelic-logging.lowDataMode" .) -}}
{{- $service := dict
      "flush" 1
      "log_level" "${LOG_LEVEL}"
      "daemon" "off"
      "http_server" "on"
      "http_listen" "::"
      "http_port" 2020
      "health_check" "on" -}}
{{- $service = mustMergeOverwrite $service (get $native "service" | default dict) -}}

{{- $inputs := list (dict
      "name" "tail"
      "alias" "pod-logs-tailer"
      "tag" "kube.*"
      "path" "${PATH}"
      "multiline.parser" "${LOG_PARSER}"
      "db" "${FB_DB}"
      "mem_buf_limit" "7MB"
      "skip_long_lines" "on"
      "refresh_interval" 10) -}}

{{- $k8s := dict
      "name" "kubernetes"
      "alias" "kubernetes-enricher"
      "match" "kube.*"
      "kube_url" "https://kubernetes.default.svc.cluster.local:443"
      "buffer_size" "${K8S_BUFFER_SIZE}"
      "k8s-logging.exclude" "${K8S_LOGGING_EXCLUDE}" -}}
{{- $filters := list -}}
{{- if $lowData -}}
  {{- $k8s = merge $k8s (dict "labels" "off" "annotations" "off") -}}
  {{- $filters = list $k8s
        (dict "name" "nest" "match" "*" "alias" "kubernetes-attribute-lifter"
              "operation" "lift" "nested_under" "kubernetes")
        (dict "name" "record_modifier" "match" "*" "alias" "node-attributes-enricher-filter"
              "record" "cluster_name ${CLUSTER_NAME}"
              "allowlist_key" (list "container_name" "namespace_name" "pod_name" "stream" "message" "log")) -}}
{{- else -}}
  {{- $filters = list $k8s
        (dict "name" "record_modifier" "match" "*" "alias" "node-attributes-enricher"
              "record" "cluster_name ${CLUSTER_NAME}") -}}
{{- end -}}

{{- $outputs := list (dict
      "name" "newrelic"
      "match" "*"
      "alias" "newrelic-logs-forwarder"
      "licensekey" "${LICENSE_KEY}"
      "endpoint" "${ENDPOINT}"
      "lowdatamode" "${LOW_DATA_MODE}"
      "sendmetrics" "${SEND_OUTPUT_PLUGIN_METRICS}"
      "retry_limit" "${RETRY_LIMIT}") -}}

{{- $metrics := (include "newrelic-logging.native.monitoring" . | fromYaml) -}}
{{- $inputs = concat $inputs (get $metrics "inputs" | default list) -}}
{{- $filters = concat $filters (get $metrics "filters" | default list) -}}
{{- $outputs = concat $outputs (get $metrics "outputs" | default list) -}}

{{- $root := dict "service" $service "pipeline" (dict "inputs" $inputs "filters" $filters "outputs" $outputs) -}}
{{- $files := (get $native "files" | default dict) -}}
{{- if $files -}}
  {{- $root = merge $root (dict "includes" (keys $files | sortAlpha)) -}}
{{- end -}}
{{- toYaml $root -}}
{{- end -}}

{{/*
Native equivalent of newrelic-logging.fluentBit.monitoring.config
*/}}
{{- define "newrelic-logging.native.monitoring" -}}
{{- $fluentBitMetrics := get $.Values.fluentBit "fluentBitMetrics" | default "basic" -}}
{{- if eq $fluentBitMetrics "advanced" -}}
inputs:
  - name: prometheus_scrape
    alias: fb-metrics-collector
    host: 127.0.0.1
    port: 2020
    tag: fb_metrics
    metrics_path: /api/v2/metrics/prometheus
    scrape_interval: 60s
outputs:
  - name: prometheus_remote_write
    match: fb_metrics
    alias: fb-metrics-forwarder
    host: ${METRICS_HOST}
    port: 443
    uri: /prometheus/v1/write?prometheus_server=${CLUSTER_NAME}
    header: Authorization Bearer ${LICENSE_KEY}
    tls: on
    tls.verify: off
    add_label:
      - app fluent-bit
      - source kubernetes
      - pod_name ${HOSTNAME}
      - node_name ${NODE_NAME}
      - tier advanced
      - cluster_name ${CLUSTER_NAME}
      - namespace {{ .Release.Namespace }}
      - daemonset_name {{ include "newrelic-logging.fullname" . }}
{{- else if eq $fluentBitMetrics "basic" -}}
inputs:
  - name: dummy
    tag: buildInfo
    dummy: '{"message":"trigger for basic metric at every 10 minutes scrape_interval"}'
    interval_sec: 600
filters:
  - name: modify
    match: buildInfo
    add: fluentBitVersion ${FBVERSION}
  - name: lua
    match: buildInfo
    script: /fluent-bit/scripts/payload.lua
    call: build_payload
outputs:
  - name: http
    match: buildInfo
    host: ${METRICS_HOST}
    port: 443
    uri: /metric/v1
    format: json
    tls: on
    header:
      - Api-Key ${LICENSE_KEY}
      - Content-Type application/json
    json_date_key: false
{{- end -}}
{{- end -}}
