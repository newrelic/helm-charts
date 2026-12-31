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
Fails when the chosen format cannot be used: native with an unsupported image or Windows, classic extra
values that native would drop, or native extra values that legacy would drop.
*/}}
{{- define "newrelic-logging.native.validate" -}}
{{- $native := (.Values.fluentBit.config.native | default dict) -}}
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
      {{- fail (printf "fluentBit.config.%s is classic config and is ignored in native mode. Set fluentBit.config.native.%s instead." $key $key) -}}
    {{- end -}}
  {{- end -}}
{{- else -}}
  {{- range $key := (list "extraInputs" "extraFilters" "extraOutputs" "parsers" "multilineParsers") -}}
    {{- if (get $native $key) -}}
      {{- fail (printf "fluentBit.config.native.%s is set but fluentBit.config.format is 'legacy', so it would be ignored. Set format to 'native' or remove it." $key) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{/*
fluent-bit.yaml for native mode. Mirrors the classic file: service, inputs, filters, outputs, then the
extra* lists and the Fluent Bit metrics pipeline, and the parsers sections.
*/}}
{{- define "newrelic-logging.native.config" -}}
{{- $native := (.Values.fluentBit.config.native | default dict) -}}
{{- $filters := (get $native "filters" | default list) -}}
{{- if and (include "newrelic-logging.lowDataMode" .) (get $native "lowDataModeFilters") -}}
  {{- $filters = get $native "lowDataModeFilters" -}}
{{- end -}}
{{- $metrics := (include "newrelic-logging.native.monitoring" . | fromYaml) -}}
{{- $pipeline := dict
      "inputs" (concat (get $native "inputs" | default list) (get $native "extraInputs" | default list) (get $metrics "inputs" | default list))
      "filters" (concat $filters (get $native "extraFilters" | default list) (get $metrics "filters" | default list))
      "outputs" (concat (get $native "outputs" | default list) (get $native "extraOutputs" | default list) (get $metrics "outputs" | default list)) -}}
{{- $root := dict "service" (get $native "service" | default dict) "pipeline" $pipeline -}}
{{- if get $native "parsers" -}}
  {{- $_ := set $root "parsers" (get $native "parsers") -}}
{{- end -}}
{{- if get $native "multilineParsers" -}}
  {{- $_ := set $root "multiline_parsers" (get $native "multilineParsers") -}}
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
