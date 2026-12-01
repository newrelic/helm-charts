{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "newrelic-logging.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "newrelic-logging.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if ne $name .Release.Name -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s" $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}


{{/* Generate basic labels */}}
{{- define "newrelic-logging.labels" }}
app: {{ template "newrelic-logging.name" . }}
chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
heritage: {{.Release.Service }}
release: {{.Release.Name }}
app.kubernetes.io/name: {{ template "newrelic-logging.name" . }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "newrelic-logging.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}


{{/*
Create the name of the fluent bit config
*/}}
{{- define "newrelic-logging.fluentBitConfig" -}}
{{ template "newrelic-logging.fullname" . }}-fluent-bit-config
{{- end -}}

{{/*
Return the licenseKey
*/}}
{{- define "newrelic-logging.licenseKey" -}}
{{- if .Values.global}}
  {{- if .Values.global.licenseKey }}
      {{- .Values.global.licenseKey -}}
  {{- else -}}
      {{- .Values.licenseKey | default "" -}}
  {{- end -}}
{{- else -}}
    {{- .Values.licenseKey | default "" -}}
{{- end -}}
{{- end -}}

{{/*
Return the cluster name
*/}}
{{- define "newrelic-logging.cluster" -}}
{{- if .Values.global}}
  {{- if .Values.global.cluster }}
    {{- .Values.global.cluster -}}
  {{- else -}}
    {{- .Values.cluster | default "" -}}
  {{- end -}}
{{- else -}}
    {{- .Values.cluster | default "" -}}
{{- end -}}
{{- end -}}

{{/*
Return the customSecretName
*/}}
{{- define "newrelic-logging.customSecretName" -}}
{{- if .Values.global }}
  {{- if .Values.global.customSecretName }}
      {{- .Values.global.customSecretName -}}
  {{- else -}}
      {{- .Values.customSecretName | default "" -}}
  {{- end -}}
{{- else -}}
    {{- .Values.customSecretName | default "" -}}
{{- end -}}
{{- end -}}

{{/*
Return the customSecretLicenseKey
*/}}
{{- define "newrelic-logging.customSecretKey" -}}
{{- if .Values.global }}
  {{- if .Values.global.customSecretLicenseKey }}
      {{- .Values.global.customSecretLicenseKey -}}
  {{- else -}}
    {{- if .Values.global.customSecretKey }}
        {{- .Values.global.customSecretKey -}}
    {{- else -}}
        {{- .Values.customSecretKey | default "" -}}
    {{- end -}}
  {{- end -}}
{{- else -}}
  {{- if .Values.customSecretLicenseKey }}
      {{- .Values.customSecretLicenseKey -}}
  {{- else -}}
      {{- .Values.customSecretKey | default "" -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{/*
Returns nrStaging
*/}}
{{- define "newrelic.nrStaging" -}}
{{- if .Values.global }}
  {{- if .Values.global.nrStaging }}
    {{- .Values.global.nrStaging -}}
  {{- end -}}
{{- else if .Values.nrStaging }}
  {{- .Values.nrStaging -}}
{{- end -}}
{{- end -}}

{{/*
Returns fargate
*/}}
{{- define "newrelic.fargate" -}}
{{- if .Values.global }}
  {{- if .Values.global.fargate }}
    {{- .Values.global.fargate -}}
  {{- end -}}
{{- else if .Values.fargate }}
  {{- .Values.fargate -}}
{{- end -}}
{{- end -}}

{{/*
Returns lowDataMode
*/}}
{{- define "newrelic-logging.lowDataMode" -}}
{{/* `get` will return "" (empty string) if value is not found, and the value otherwise, so we can type-assert with kindIs */}}
{{- if (get .Values "lowDataMode" | kindIs "bool") -}}
  {{- if .Values.lowDataMode -}}
    {{/*
        We want only to return when this is true, returning `false` here will template "false" (string) when doing
        an `(include "newrelic-logging.lowDataMode" .)`, which is not an "empty string" so it is `true` if it is used
        as an evaluation somewhere else.
    */}}
    {{- .Values.lowDataMode -}}
  {{- end -}}
{{- else -}}
{{/* This allows us to use `$global` as an empty dict directly in case `Values.global` does not exists */}}
{{- $global := index .Values "global" | default dict -}}
{{- if get $global "lowDataMode" | kindIs "bool" -}}
  {{- if $global.lowDataMode -}}
    {{- $global.lowDataMode -}}
  {{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Fails when the region cannot be computed (license set through a custom secret and no region provided).
nrStaging and fedramp.enabled already decide the region, so the check is skipped for them.
*/}}
{{- define "newrelic-logging.failIfRegionUnresolvable" -}}
{{- if not (or (include "newrelic.common.nrStaging" .) (include "newrelic.common.fedramp.enabled" .)) -}}
{{- include "newrelic.common.region.fail_if_unresolvable" . -}}
{{- end -}}
{{- end -}}

{{/*
Returns logsEndpoint
*/}}
{{- define "newrelic-logging.logsEndpoint" -}}
{{- if .Values.endpoint -}}
{{ .Values.endpoint -}}
{{- else -}}
{{- include "newrelic-logging.failIfRegionUnresolvable" . -}}
{{ (include "newrelic.common.log_api_endpoint" .) | default "https://log-api.newrelic.com" }}/log/v1
{{- end -}}
{{- end -}}

{{/*
Returns fluentbit config to collect and forward its metrics to New Relic
*/}}
{{- define "newrelic-logging.fluentBit.monitoring.config" -}}
{{- $fluentBitMetrics := get $.Values.fluentBit "fluentBitMetrics" | default "basic" -}}
{{- if eq $fluentBitMetrics "advanced" }}
[INPUT]
    name prometheus_scrape
    Alias fb-metrics-collector
    host 127.0.0.1
    port 2020
    tag fb_metrics
    metrics_path /api/v2/metrics/prometheus
    scrape_interval 60s

[OUTPUT]
    Name                 prometheus_remote_write
    Match                fb_metrics
    Alias                fb-metrics-forwarder
    Host                 ${METRICS_HOST}
    Port                 443
    Uri                  /prometheus/v1/write?prometheus_server=${CLUSTER_NAME}
    Header               Authorization Bearer ${LICENSE_KEY}
    Tls                  On
    Tls.verify           Off
    add_label            app fluent-bit
    add_label            source kubernetes
    add_label            pod_name ${HOSTNAME}
    add_label            node_name ${NODE_NAME}
    add_label            tier  advanced
    {{- $clusterName := (include "newrelic-logging.cluster" .) -}}
    {{- if $clusterName -}}
    {{- printf "add_label            cluster_name %s" $clusterName | nindent 4 -}}
    {{- else -}}
    {{- printf "add_label            cluster_name \"%s\"" $clusterName | nindent 4 -}}
    {{- end -}}
    {{- printf "add_label            namespace %s" .Release.Namespace | nindent 4 -}}
    {{- printf "add_label            daemonset_name %s" (include "newrelic-logging.fullname" .) | nindent 4 -}}
{{- end -}}
{{- if eq $fluentBitMetrics "basic" }}
[INPUT]
    Name   dummy
    Tag    buildInfo
    Dummy  {"message":"trigger for basic metric at every 10 minutes scrape_interval"}
    Interval_Sec 600
[FILTER]
    Name    modify
    Match   buildInfo
    Add     fluentBitVersion  ${FBVERSION}
[FILTER]
    Name    lua
    Match   buildInfo
    script  /fluent-bit/scripts/payload.lua
    call    build_payload
[OUTPUT]
    Name    http
    Match   buildInfo
    Host    ${METRICS_HOST}
    Port    443
    URI     /metric/v1
    Format  json
    tls     On
    Header  Api-Key ${LICENSE_KEY}
    Header  Content-Type application/json
    json_date_key false    
{{- end -}}
{{- end -}}

{{/*
Fluent Bit config blocks. The first five have a default in values.yaml, the others are empty by default.
The classic blocks are in fluentBit.config and the YAML blocks are in fluentBit.yamlConfig.
*/}}
{{- define "newrelic-logging.fluentBit.defaultKeys" -}}
service inputs filters lowDataModeFilters outputs
{{- end -}}

{{- define "newrelic-logging.fluentBit.extraKeys" -}}
extraInputs extraFilters extraOutputs parsers
{{- end -}}

{{/*
sha256 of each default block in values.yaml. A block with a different hash was changed by the customer.
If you change a default block in values.yaml, update its hash here. To get the new hash, render
{{ "{{ sha256sum .Values.fluentBit.config.service }}" }} (or the yamlConfig block) from a temporary template.
The unit tests fail if you forget: the defaults would be read as changes.
*/}}
{{- define "newrelic-logging.fluentBit.defaultHashes" -}}
{"classic":{"service":"acea1fc48ec29e678220f50d9882cc347783b8a2de5cb198b18cb37e03538c44","inputs":"71ccd8ebf9113ecb3ef452e13640a7e14a8e7bc68b77da42315062e533f0ef2e","filters":"b2fe8db2cb5361b3f432c244c823d9293380c7067f319274222b1dd49472bfc3","lowDataModeFilters":"85c970ca2ce5e1f531057dccd8bd57401edc1da92dea1f2d2c4895a1311f3abb","outputs":"88265deef24d36d67b499d635ffee1f591b8b3815b5f6e945ec25668265b0495"},"yaml":{"service":"66de531e32eb5fd0f5c0a8f7f1aa778eb26b0e0af587ac8638a09a4093a36474","inputs":"ace70095cf931c055d3defc2b2751721e3023d91d1bdd02b3f4d3546aaa00c42","filters":"9e3a028e2ab07bb96e703dc9c0e6b0695ce5740ce51a331865d6b56b1e28125e","lowDataModeFilters":"2ec70397024bdefd4277e1627f2e5626e674d721b1e53558df7a2d2912e5f1f8","outputs":"94e34f64fc8002b7a2f6d139a4de9b83d398fe54b4a435554cf0b7dac36b8b57"}}
{{- end -}}

{{/*
Returns the blocks the customer changed in one tree, separated by spaces.
Usage: include "newrelic-logging.fluentBit.changedKeys" (dict "root" . "tree" "classic")   ("classic" or "yaml")
*/}}
{{- define "newrelic-logging.fluentBit.changedKeys" -}}
{{- $root := .root -}}
{{- $cfg := get $root.Values.fluentBit (ternary "config" "yamlConfig" (eq .tree "classic")) | default dict -}}
{{- $hashes := get (include "newrelic-logging.fluentBit.defaultHashes" $root | fromJson) .tree -}}
{{- $changed := list -}}
{{- range $key := splitList " " (include "newrelic-logging.fluentBit.defaultKeys" $root) -}}
  {{- $value := get $cfg $key -}}
  {{- if and $value (ne (sha256sum (toString $value)) (get $hashes $key)) -}}
    {{- $changed = append $changed $key -}}
  {{- end -}}
{{- end -}}
{{- range $key := splitList " " (include "newrelic-logging.fluentBit.extraKeys" $root) -}}
  {{- if get $cfg $key -}}
    {{- $changed = append $changed $key -}}
  {{- end -}}
{{- end -}}
{{- join " " $changed -}}
{{- end -}}

{{/*
Returns a value when none of the YAML default blocks is in fluentBit.yamlConfig. This happens with
"helm upgrade --reuse-values" from an older chart: Helm reuses the old values, which have no yamlConfig.
A customer who empties one default block on purpose, for example to supply their own inputs, is not affected.
*/}}
{{- define "newrelic-logging.fluentBit.yamlDefaultsMissing" -}}
{{- $cfg := get .Values.fluentBit "yamlConfig" | default dict -}}
{{- $keys := splitList " " (include "newrelic-logging.fluentBit.defaultKeys" .) -}}
{{- $missing := list -}}
{{- range $key := $keys -}}
  {{- if not (get $cfg $key) -}}
    {{- $missing = append $missing $key -}}
  {{- end -}}
{{- end -}}
{{- if eq (len $missing) (len $keys) -}}{{ join " " $missing }}{{- end -}}
{{- end -}}

{{/*
Returns true when the given text is written in the classic Fluent Bit format.
*/}}
{{- define "newrelic-logging.fluentBit.isClassic" -}}
{{- if and (kindIs "string" .) (regexMatch "(?mi)^\\s*(\\[(SERVICE|INPUT|FILTER|OUTPUT|PARSER|MULTILINE_PARSER|CUSTOM)\\]|@INCLUDE|@SET)" .) -}}
true
{{- end -}}
{{- end -}}

{{/*
Returns the format of the Fluent Bit config: "yaml" or "classic".
What the customer changed decides, whatever fluentBit.configFormat says:
- a block changed in fluentBit.config (classic): "classic"
- a block changed in fluentBit.yamlConfig: "yaml"
- nothing changed: fluentBit.configFormat, "classic" for "conf" and "yaml" otherwise (the default).
  If the YAML defaults are missing from the values, the chart stays on classic.
*/}}
{{- define "newrelic-logging.fluentBit.format" -}}
{{- if include "newrelic-logging.fluentBit.changedKeys" (dict "root" . "tree" "classic") -}}
classic
{{- else if include "newrelic-logging.fluentBit.changedKeys" (dict "root" . "tree" "yaml") -}}
yaml
{{- else if eq (.Values.fluentBit.configFormat | default "yaml" | toString) "conf" -}}
classic
{{- else if include "newrelic-logging.fluentBit.yamlDefaultsMissing" . | trim -}}
classic
{{- else -}}
yaml
{{- end -}}
{{- end -}}

{{/*
Returns the name of the main Fluent Bit config file for the chosen format.
*/}}
{{- define "newrelic-logging.fluentBit.configFile" -}}
{{- if eq (include "newrelic-logging.fluentBit.format" .) "classic" -}}fluent-bit.conf{{- else -}}fluent-bit.yaml{{- end -}}
{{- end -}}

{{/*
Fails the render on a bad configFormat, a block that is not a string, classic text in fluentBit.yamlConfig,
or blocks changed in both fluentBit.config and fluentBit.yamlConfig (Fluent Bit cannot mix both formats in one config).
*/}}
{{- define "newrelic-logging.fluentBit.assertSingleFormat" -}}
{{- $configFormat := .Values.fluentBit.configFormat | default "yaml" | toString -}}
{{- if not (has $configFormat (list "yaml" "conf")) -}}
  {{- fail (printf "fluentBit.configFormat must be \"yaml\" or \"conf\", got %q." $configFormat) -}}
{{- end -}}
{{- range $tree := list "config" "yamlConfig" -}}
  {{- $cfg := get $.Values.fluentBit $tree | default dict -}}
  {{- range $key := splitList " " (printf "%s %s" (include "newrelic-logging.fluentBit.defaultKeys" $) (include "newrelic-logging.fluentBit.extraKeys" $)) -}}
    {{- $value := get $cfg $key -}}
    {{- if and $value (not (kindIs "string" $value)) -}}
      {{- fail (printf "fluentBit.%s.%s must be a string. Write it as a block with |, got %s." $tree $key (kindOf $value)) -}}
    {{- end -}}
    {{- if and (eq $tree "yamlConfig") (include "newrelic-logging.fluentBit.isClassic" $value) -}}
      {{- fail (printf "fluentBit.yamlConfig.%s is written in the classic format. Put classic config in fluentBit.config.%s, or write it in YAML." $key $key) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- $classicKeys := include "newrelic-logging.fluentBit.changedKeys" (dict "root" . "tree" "classic") -}}
{{- $yamlKeys := include "newrelic-logging.fluentBit.changedKeys" (dict "root" . "tree" "yaml") -}}
{{- if and (eq (include "newrelic-logging.fluentBit.format" .) "yaml") (include "newrelic-logging.fluentBit.yamlDefaultsMissing" . | trim) -}}
  {{- fail "fluentBit.yamlConfig has none of the chart defaults. They are missing from your values, which happens with helm upgrade --reuse-values from an older chart. Run helm upgrade without --reuse-values (or with --reset-then-reuse-values)." -}}
{{- end -}}
{{- if and $classicKeys $yamlKeys -}}
  {{- fail (printf "You changed fluentBit.config (%s, classic) and fluentBit.yamlConfig (%s, YAML). Fluent Bit cannot mix both formats in one config. Change only one of them." (replace " " ", " $classicKeys) (replace " " ", " $yamlKeys)) -}}
{{- end -}}
{{- end -}}

{{/*
Returns a block of the Fluent Bit config from the given tree: fluentBit.config for classic or
fluentBit.yamlConfig for YAML. The customer's change and the chart default are the same key.
Usage: include "newrelic-logging.fluentBit.block" (dict "cfg" $config "key" "inputs")
*/}}
{{- define "newrelic-logging.fluentBit.block" -}}
{{- get .cfg .key | default "" | trimAll "\n" -}}
{{- end -}}

{{/*
Returns classic Fluent Bit config that logs a one-off deprecation warning when the classic format is in use.
The record goes to New Relic Logs through the New Relic output (Match *). There is no stdout output: the
tail input would read that line back from the pod log and send the record a second time.
*/}}
{{- define "newrelic-logging.fluentBit.classicDeprecation.config" -}}
[INPUT]
    Name          dummy
    Tag           nr.config.deprecation
    Dummy         {"level":"warn","message":"WARN: Fluent Bit classic (.conf) configuration is in use in the newrelic-logging chart. Fluent Bit deprecates the classic format at the end of 2026. Move your configuration to YAML in fluentBit.yamlConfig: https://github.com/newrelic/helm-charts/tree/master/charts/newrelic-logging#fluent-bit-configuration-format"}
    Interval_Sec  1
    Samples       1
{{- end -}}

{{/*
Returns the fluentbit YAML pipeline inputs to collect its own metrics
*/}}
{{- define "newrelic-logging.fluentBit.monitoring.yaml.inputs" -}}
{{- $fluentBitMetrics := get $.Values.fluentBit "fluentBitMetrics" | default "basic" -}}
{{- if eq $fluentBitMetrics "advanced" }}
- name: prometheus_scrape
  alias: fb-metrics-collector
  host: 127.0.0.1
  port: 2020
  tag: fb_metrics
  metrics_path: /api/v2/metrics/prometheus
  scrape_interval: 60s
{{- end -}}
{{- if eq $fluentBitMetrics "basic" }}
- name: dummy
  tag: buildInfo
  dummy: '{"message":"trigger for basic metric at every 10 minutes scrape_interval"}'
  interval_sec: 600
{{- end -}}
{{- end -}}

{{/*
Returns the fluentbit YAML pipeline filters to collect its own metrics
*/}}
{{- define "newrelic-logging.fluentBit.monitoring.yaml.filters" -}}
{{- $fluentBitMetrics := get $.Values.fluentBit "fluentBitMetrics" | default "basic" -}}
{{- if eq $fluentBitMetrics "basic" }}
- name: modify
  match: buildInfo
  add: fluentBitVersion ${FBVERSION}
- name: lua
  match: buildInfo
  script: /fluent-bit/scripts/payload.lua
  call: build_payload
{{- end -}}
{{- end -}}

{{/*
Returns the fluentbit YAML pipeline outputs to forward its own metrics to New Relic
*/}}
{{- define "newrelic-logging.fluentBit.monitoring.yaml.outputs" -}}
{{- $fluentBitMetrics := get $.Values.fluentBit "fluentBitMetrics" | default "basic" -}}
{{- if eq $fluentBitMetrics "advanced" }}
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
    {{- $clusterName := (include "newrelic-logging.cluster" .) }}
    {{- if $clusterName }}
    - {{ printf "cluster_name %s" $clusterName | quote }}
    {{- else }}
    - 'cluster_name ""'
    {{- end }}
    - {{ printf "namespace %s" .Release.Namespace | quote }}
    - {{ printf "daemonset_name %s" (include "newrelic-logging.fullname" .) | quote }}
{{- end -}}
{{- if eq $fluentBitMetrics "basic" }}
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

{{/*
Returns metricsHost
*/}}
{{- define "newrelic-logging.metricsHost" -}}
{{- if .Values.metricsEndpoint -}}
{{ .Values.metricsEndpoint -}}
{{- else -}}
{{- include "newrelic-logging.failIfRegionUnresolvable" . -}}
{{- (include "newrelic.common.metric_api_endpoint" .) | default "https://metric-api.newrelic.com" | trimPrefix "https://" | trimPrefix "http://" -}}
{{- end -}}
{{- end -}}

{{/*
Returns if the template should render, it checks if the required values are set.
*/}}
{{- define "newrelic-logging.areValuesValid" -}}
{{- $licenseKey := include "newrelic-logging.licenseKey" . -}}
{{- $customSecretName := include "newrelic-logging.customSecretName" . -}}
{{- $customSecretKey := include "newrelic-logging.customSecretKey" . -}}
{{- and (or $licenseKey (and $customSecretName $customSecretKey))}}
{{- end -}}

{{/*
If additionalEnvVariables is set, renames to extraEnv. Returns extraEnv.
*/}}
{{- define "newrelic-logging.extraEnv" -}}
{{- if .Values.fluentBit }}
  {{- if .Values.fluentBit.additionalEnvVariables }}
    {{- tpl (toYaml .Values.fluentBit.additionalEnvVariables) . -}}
  {{- else if .Values.fluentBit.extraEnv }}
    {{- tpl (toYaml .Values.fluentBit.extraEnv) . -}}
  {{- end -}}
{{- end -}}
{{- end -}}


