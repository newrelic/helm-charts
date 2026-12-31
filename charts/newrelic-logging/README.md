# newrelic-logging


## Chart Details
New Relic offers a [Fluent Bit](https://fluentbit.io/) output [plugin](https://github.com/newrelic/newrelic-fluent-bit-output) to easily forward your logs to [New Relic Logs](https://docs.newrelic.com/docs/logs/new-relic-logs/get-started/introduction-new-relic-logs). This plugin is also provided in a standalone Docker image that can be installed in a [Kubernetes](https://kubernetes.io/) cluster in the form of a [DaemonSet](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/), which we refer as the Kubernetes plugin.

This document explains how to install it in your cluster using our [Helm](https://helm.sh/) chart.


## Install / Upgrade / Uninstall instructions
Despite the `newrelic-logging` chart being able to work standalone, we recommend installing it as part of the [`nri-bundle`](https://github.com/newrelic/helm-charts/tree/master/charts/nri-bundle) chart. The best way of doing so is through the guided installation process documented [here](https://docs.newrelic.com//docs/kubernetes-pixie/kubernetes-integration/installation/kubernetes-integration-install-configure/). This guided install can generate the Helm 3 commands required to install it (select "Helm 3" in Step 3 from the previous documentation link). You can also opt to install it manually using Helm by following [these steps](https://docs.newrelic.com//docs/kubernetes-pixie/kubernetes-integration/installation/install-kubernetes-integration-using-helm/#install-k8-helm). To uninstall it, refer to the steps outlined in [this page](https://docs.newrelic.com/docs/kubernetes-pixie/kubernetes-integration/uninstall-kubernetes/).

### Installing or updating the helm New Relic repository

To install the repo you can run:
```
helm repo add newrelic https://helm-charts.newrelic.com
```

To update the repo you can run:
```
helm repo update newrelic
```

## Configuration

### How to configure the chart
The `newrelic-logging` chart can be installed either alone or as part of the [`nri-bundle`](https://github.com/newrelic/helm-charts/tree/master/charts/nri-bundle) chart (recommended). The chart default settings should be suitable for most users. Nevertheless, you may be interested in overriding the defaults, either by passing them through a `values-newrelic.yaml` file or via the command line when installing the chart. Depending on how you installed it, you'll need to specify the `newrelic-logging`-specific configuration values using the chart name (`newrelic-logging`) as a prefix. In the table below, you can find a quick reference of how to configure the chart in these scenarios. The example depicts how you'd specify the mandatory `licenseKey` and `cluster` settings and how you'd override the `fluentBit.retryLimit` setting to `10`.

<table>
    <tr>
        <td><b>Installation method</b></td>
        <td><b>Configuration via <i>values.yaml</i></b></td>
        <td><b>Configuration via command line</b></td>
    </tr>
    <tr>
        <td>Standalone <i>newrelic-logging</i></td>
        <td>


```
# values-newrelic.yaml configuration contents

licenseKey: _YOUR_NEW_RELIC_LICENSE_KEY_
cluster: _K8S_CLUSTER_NAME_

fluentBit:
  retryLimit: 10
```

```
# Install / upgrade command

helm upgrade --install newrelic-logging newrelic/newrelic-logging \
--namespace newrelic \
--create-namespace \
-f values-newrelic.yaml
```
</td>
        <td>

```
# Install / upgrade command

helm upgrade --install newrelic-logging newrelic/newrelic-logging \
--namespace=newrelic \
--set licenseKey=_YOUR_NEW_RELIC_LICENSE_KEY_ \
--set cluster=_K8S_CLUSTER_NAME_ \
--set fluentBit.retryLimit=10
```
</td>
    </tr>
    <tr>
        <td>As part of <i>nri-bundle</i></td>
        <td>

```
# values-newrelic.yaml configuration contents

# General settings that apply to all the child charts
global:
  licenseKey: _YOUR_NEW_RELIC_LICENSE_KEY_
  cluster: _K8S_CLUSTER_NAME_

# Specific configuration for the newrelic-logging child chart
newrelic-logging:
  fluentBit:
    retryLimit: 10
```

```
# Install / upgrade command

helm upgrade --install newrelic-bundle newrelic/nri-bundle \
  --namespace newrelic \
  --create-namespace \
  -f values-newrelic.yaml \
```
</td>
        <td>

```
# Install / upgrade command

helm upgrade --install newrelic-bundle newrelic/nri-bundle \
--namespace=newrelic \
--set global.licenseKey=_YOUR_NEW_RELIC_LICENSE_KEY_ \
--set global.cluster=_K8S_CLUSTER_NAME_ \
--set newrelic-logging.fluentBit.retryLimit=10
```
</td>
    </tr>
</table>


### Supported configuration parameters
See [values.yaml](values.yaml) for the default values

| Parameter                                                    | Description                                                                                                                                                                                                                                                                                                                                                                          | Default                                                                         |
|--------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------|
| `global.cluster` - `cluster`                                 | The cluster name for the Kubernetes cluster.                                                                                                                                                                                                                                                                                                                                         |                                                                                 |
| `global.licenseKey` - `licenseKey`                           | The [license key](https://docs.newrelic.com/docs/accounts/install-new-relic/account-setup/license-key) for your New Relic Account. This will be the preferred configuration option if both `licenseKey` and `customSecret*` values are specified.                                                                                                                                    |                                                                                 |
| `global.customSecretName` - `customSecretName`               | Name of the Secret object where the license key is stored                                                                                                                                                                                                                                                                                                                            |                                                                                 |
| `global.customSecretLicenseKey` - `customSecretLicenseKey`   | Key in the Secret object where the license key is stored.                                                                                                                                                                                                                                                                                                                            |                                                                                 |
| `global.region` - `region`                                   | New Relic region of your account: `US`, `EU`, `JP`, `STG` or `GOV`. Detected automatically from the license key prefix when the key is set with `licenseKey`. **Required when the license key is provided through `customSecretName`/`customSecretLicenseKey`**, because the region cannot be inferred from a secret; otherwise the chart fails to render. Not needed with `nrStaging` or `fedramp.enabled`, which select their own endpoints. | detected from `licenseKey` |
| `endpoint`                                                   | Overrides the New Relic Logs API endpoint (for example `https://log-api.eu.newrelic.com/log/v1`). Advanced override; most users should set `region` instead. When the license is in a custom secret, `endpoint` and `metricsEndpoint` must both be set, otherwise the chart fails to render. | derived from the region |
| `metricsEndpoint`                                            | Overrides the New Relic Metrics API host, without scheme (for example `metric-api.eu.newrelic.com`). Advanced override; most users should set `region` instead. When the license is in a custom secret, `endpoint` and `metricsEndpoint` must both be set, otherwise the chart fails to render. | derived from the region |
| `global.fargate`                                             | Must be set to `true` when deploying in an EKS Fargate environment. Prevents DaemonSet pods from being scheduled in Fargate nodes.                                                                                                                                                                                                                                                   |                                                                                 |
| `global.lowDataMode` - `lowDataMode`                         | If `true`, send minimal attributes on Kubernetes logs. Labels and annotations are not sent when lowDataMode is enabled.                                                                                                                                                                                                                                                              | `false`                                                                         |
| `global.fedramp.enabled` - `fedramp.enabled`                 | If `true`, sends logs and metrics to New Relic's [FedRAMP-compliant endpoints](https://docs.newrelic.com/docs/security/security-privacy/compliance/fedramp-compliant-endpoints/) (`gov-log-api.newrelic.com` and `gov-metric-api.newrelic.com`). Requires a FedRAMP-authorized New Relic account. See [Enable FedRAMP-compliant endpoints](https://docs.newrelic.com/docs/kubernetes-pixie/kubernetes-integration/advanced-configuration/enable-fedramp-endpoints/).                                            | `false`                                                                         |
| `rbac.create`                                                | Enable Role-based authentication                                                                                                                                                                                                                                                                                                                                                     | `true`                                                                          |
| `rbac.pspEnabled`                                            | Enable pod security policy support                                                                                                                                                                                                                                                                                                                                                   | `false`                                                                         |
| `image.repository`                                           | The container to pull.                                                                                                                                                                                                                                                                                                                                                               | `newrelic/newrelic-fluentbit-output`                                            |
| `image.pullPolicy`                                           | The pull policy.                                                                                                                                                                                                                                                                                                                                                                     | `IfNotPresent`                                                                  |
| `image.pullSecrets`                                          | Image pull secrets.                                                                                                                                                                                                                                                                                                                                                                  | `nil`                                                                           |
| `image.tag`                                                  | The version of the container to pull.                                                                                                                                                                                                                                                                                                                                                | See value in [values.yaml]`                                                     |
| `exposedPorts`                                               | Any ports you wish to expose from the pod.  Ex. 2020 for metrics                                                                                                                                                                                                                                                                                                                     | `[]`                                                                            |
| `resources`                                                  | Any resources you wish to assign to the pod.                                                                                                                                                                                                                                                                                                                                         | See Resources below                                                             |
| `priorityClassName`                                          | Scheduling priority of the pod                                                                                                                                                                                                                                                                                                                                                       | `nil`                                                                           |
| `nodeSelector`                                               | Node label to use for scheduling on Linux nodes                                                                                                                                                                                                                                                                                                                                      | `{ kubernetes.io/os: linux }`                                                   |
| `windowsNodeSelector`                                        | Node label to use for scheduling on Windows nodes                                                                                                                                                                                                                                                                                                                                    | `{ kubernetes.io/os: windows, node.kubernetes.io/windows-build: BUILD_NUMBER }` |
| `tolerations`                                                | List of node taints to tolerate (requires Kubernetes >= 1.6)                                                                                                                                                                                                                                                                                                                         | See Tolerations below                                                           |
| `updateStrategy`                                             | Strategy for DaemonSet updates (requires Kubernetes >= 1.6)                                                                                                                                                                                                                                                                                                                          | `RollingUpdate`                                                                 |
| `extraVolumeMounts`                                          | Additional DaemonSet volume mounts                                                                                                                                                                                                                                                                                                                                                   | `[]`                                                                            |
| `extraVolumes`                                               | Additional DaemonSet volumes                                                                                                                                                                                                                                                                                                                                                         | `[]`                                                                            |
| `initContainers`                                             | [Init containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/) that will be executed before the actual container in charge of shipping logs to New Relic is initialized. Use this if you are using a custom Fluent Bit configuration that requires downloading certain files inside the volumes being accessed by the log-shipping pod.                      | `[]`                                                                            |
| `windows.initContainers`                                     | [Init containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/) that will be executed before the actual container in charge of shipping logs to New Relic is initialized. Use this if you are using a custom Fluent Bit configuration that requires downloading certain files inside the volumes being accessed by the log-shipping pod.                      | `[]`                                                                            |
| `serviceAccount.create`                                      | If true, a service account would be created and assigned to the deployment                                                                                                                                                                                                                                                                                                           | `true`                                                                          |
| `serviceAccount.name`                                        | The service account to assign to the deployment. If `serviceAccount.create` is true then this name will be used when creating the service account                                                                                                                                                                                                                                    |                                                                                 |
| `serviceAccount.annotations`                                 | The annotations to add to the service account if `serviceAccount.create` is set to true.                                                                                                                                                                                                                                                                                             |                                                                                 |
| `global.nrStaging` - `nrStaging`                             | If `true`, send data to staging (requires a staging license key). Unset means staging is disabled, unless `global.nrStaging: true` is set. Prefer leaving `nrStaging` unset over `false`, because an explicit `nrStaging: false` overrides `global.nrStaging`.                                                                                                                         | unset (staging disabled)                                                        |
| `fluentBit.path`                                             | Node path logs are forwarded from. Patterns are supported, as well as specifying multiple paths/patterns separated by commas.                                                                                                                                                                                                                                                        | `/var/log/containers/*.log`                                                     |
| `fluentBit.linuxMountPath`                                   | The path mounted on linux Fluent-Bit pods to read logs from. Defaults to /var because some engines write the logs to /var/log and others to /var/lib (symlinked to /var/log) so Fluent-Bit need access to both in those cases                                                                                                                                                        | `/var`                                                                          |
| `fluentBit.db`                                               | Node path used by Fluent Bit to store a database file to keep track of monitored files and offsets.                                                                                                                                                                                                                                                                                  | `/var/log/containers/*.log`                                                     |
| `fluentBit.k8sBufferSize`                                    | Set the buffer size for HTTP client when reading responses from Kubernetes API server. A value of 0 results in no limit and the buffer will expand as needed.                                                                                                                                                                                                                        | `32k`                                                                           |
| `fluentBit.k8sLoggingExclude`                                | Set to "true" to allow excluding pods by adding the annotation `fluentbit.io/exclude: "true"` to pods you wish to exclude.                                                                                                                                                                                                                                                           | `false`                                                                         |
| `fluentBit.additionalEnvVariables`                           | Additional environmental variables for fluentbit pods (they can be Helm-templatized)                                                                                                                                                                                                                                                                                                 | `[]]`                                                                           |
| `fluentBit.persistence.mode`                                 | The [persistence mode](#Fluent-Bit-persistence-modes) you want to use, options are "hostPath", "none" or "persistentVolume" (this last one available only for linux)                                                                                                                                                                                                                 |
| `fluentBit.persistence.initContainer.image.repository`       | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), the container to pull for the init container that cleans up stale db files.                                                                                                                                                                                                                                | `busybox`                                                                       |
| `fluentBit.persistence.initContainer.image.registry`         | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), the registry to pull the cleanup init container image from.                                                                                                                                                                                                                                                 | `nil`                                                                           |
| `fluentBit.persistence.initContainer.image.tag`               | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), the version of the cleanup init container image to pull.                                                                                                                                                                                                                                                   | `1.36`                                                                          |
| `fluentBit.persistence.initContainer.image.pullPolicy`        | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), the pull policy for the cleanup init container image.                                                                                                                                                                                                                                                       | `IfNotPresent`                                                                  |
| `fluentBit.persistence.persistentVolume.storageClass`        | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), indicates the storage class that will be used for create the PersistentVolume and PersistentVolumeClaim.                                                                                                                                                                                                    |                                                                                 |
| `fluentBit.persistence.persistentVolume.size`                | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), indicates the capacity for the PersistentVolume and PersistentVolumeClaim                                                                                                                                                                                                                                   | 10Gi                                                                            |
| `fluentBit.persistence.persistentVolume.dynamicProvisioning` | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), indicates if  the storage class used provide dynamic provisioning. If it does, only the PersistentVolumeClaim will be created.                                                                                                                                                                              | true                                                                            |
| `fluentBit.persistence.persistentVolume.existingVolume`      | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), indicates and existing volume in case you want to reuse one, bear in mind that it should allow ReadWriteMany access mode. A PersistentVolumeClaim will be created using it.                                                                                                                                 |                                                                                 |
| `fluentBit.persistence.persistentVolume.existingVolumeClaim` | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), indicates and existing volume claim that will be used on the daemonset. It should allow ReadWriteMany access mode.                                                                                                                                                                                          |                                                                                 |
| `fluentBit.persistence.persistentVolume.annotations.volume`  | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), allows to add annotations to the PersistentVolume (if created).                                                                                                                                                                                                                                             |                                                                                 |
| `fluentBit.persistence.persistentVolume.annotations.claim`   | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), allows to add annotations to the PersistentVolumeClaim (if created).                                                                                                                                                                                                                                        |                                                                                 |
| `fluentBit.persistence.persistentVolume.extra.volume`        | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), allows to add extra properties to the PersistentVolume (if created).                                                                                                                                                                                                                                        |                                                                                 |
| `fluentBit.persistence.persistentVolume.extra.claim`         | On "persistentVolume" [persistence mode](#Fluent-Bit-persistence-modes), allows to add extra properties to the PersistentVolumeClaim (if created).                                                                                                                                                                                                                                   |                                                                                 |
| `daemonSet.annotations`                                      | The annotations to add to the `DaemonSet`.                                                                                                                                                                                                                                                                                                                                           |                                                                                 |
| `podAnnotations`                                             | The annotations to add to the `DaemonSet` created `Pod`s.                                                                                                                                                                                                                                                                                                                            |                                                                                 |
| `hostNetwork`                                                | Set the hostNetwork property for fluentbit pods.                                                                                                                                                                                                                                                                                                                                     |                                                                                 |
| `enableLinux`                                                | Enable log collection from Linux containers. This is the default behavior. In case you are only interested of collecting logs from Windows containers, set this to `false`.                                                                                                                                                                                                          | `true`                                                                          |
| `enableWindows`                                              | Enable log collection from Windows containers. Please refer to the [Windows support](#windows-support) section for more details.                                                                                                                                                                                                                                                     | `false`                                                                         |
| `fluentBit.config.format`                                    | Config format: `legacy` (classic `.conf`) or `native` (Fluent Bit YAML). See [Native (YAML) configuration](#native-yaml-configuration) | `legacy` |
| `fluentBit.config.native.service`                            | Native `service:` section. Keys can be overridden one by one | see `values.yaml` |
| `fluentBit.config.native.inputs` / `extraInputs`             | Native pipeline inputs, and extra inputs appended to them. Lists replace, they are not merged | see `values.yaml` |
| `fluentBit.config.native.filters` / `extraFilters`           | Native pipeline filters, and extra filters appended to them | see `values.yaml` |
| `fluentBit.config.native.lowDataModeFilters`                 | Native filters used instead of `filters` when lowDataMode is on | see `values.yaml` |
| `fluentBit.config.native.outputs` / `extraOutputs`           | Native pipeline outputs (the New Relic output by default), and extra outputs | see `values.yaml` |
| `fluentBit.config.native.parsers` / `multilineParsers`       | Native `parsers:` and `multiline_parsers:` sections | `[]` |
| `fluentBit.config.service`                                   | Contains fluent-bit.conf Service config                                                                                                                                                                                                                                                                                                                                              |                                                                                 |
| `fluentBit.config.inputs`                                    | Contains fluent-bit.conf Inputs config                                                                                                                                                                                                                                                                                                                                               |                                                                                 |
| `fluentBit.config.extraInputs`                               | Contains extra fluent-bit.conf Inputs config                                                                                                                                                                                                                                                                                                                                         |                                                                                 |
| `fluentBit.config.filters`                                   | Contains fluent-bit.conf Filters config                                                                                                                                                                                                                                                                                                                                              |                                                                                 |
| `fluentBit.config.extraFilters`                              | Contains extra fluent-bit.conf Filters config                                                                                                                                                                                                                                                                                                                                        |                                                                                 |
| `fluentBit.config.lowDataModeFilters`                        | Contains fluent-bit.conf Filters config for lowDataMode                                                                                                                                                                                                                                                                                                                              |                                                                                 |
| `fluentBit.config.outputs`                                   | Contains fluent-bit.conf Outputs config                                                                                                                                                                                                                                                                                                                                              |                                                                                 |
| `fluentBit.config.extraOutputs`                              | Contains extra fluent-bit.conf Outputs config                                                                                                                                                                                                                                                                                                                                        |                                                                                 |
| `fluentBit.config.parsers`                                   | Contains parsers.conf Parsers config                                                                                                                                                                                                                                                                                                                                                 |                                                                                 |
| `fluentBit.retryLimit`                                       | Amount of times to retry sending a given batch of logs to New Relic. This prevents data loss if there is a temporary network disruption, if a request to the Logs API is lost or when receiving a recoverable HTTP response. Set it to "False" for unlimited retries.                                                                                                                | 5                                                                               |
| `fluentBit.sendMetrics`                                      | Enable the collection of newrelic-fluent-bit-output internal plugin metrics. See [this documentation page](https://docs.newrelic.com/docs/logs/forward-logs/kubernetes-plugin-log-forwarding/#troubleshoot-installation) for more details.                                                                                                                                           | `false`                                                                         |
| `fluentBit.fluentBitMetrics`                                 | Controls sending Fluent Bit metrics to New Relic. Allowed values: `none`, `basic`, `advanced`. `none`: No metrics sent. `basic`: Only build info metric sent. `advanced`: All metrics sent at 1 minute intervals. Default is `basic`.                                                                                                                                                | `basic`                                                                         |
| `dnsConfig`                                                  | [DNS configuration](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/#pod-dns-config) that will be added to the pods. Can be configured also with `global.dnsConfig`.                                                                                                                                                                                         | `{}`                                                                            |
| `livenessProbe.enabled`                                      | Enable or disable the liveness probe for the Fluent Bit pods.                                                                                                                                                                                                                                                                                                                        | `true`                                                                          |
| `livenessProbe.initialDelaySeconds`                          | Number of seconds after the container has started before liveness probes are initiated.                                                                                                                                                                                                                                                                                              | `10`                                                                            |
| `livenessProbe.periodSeconds`                                | How often (in seconds) to perform the liveness probe.                                                                                                                                                                                                                                                                                                                                | `30`                                                                            |
| `livenessProbe.timeoutSeconds`                               | Number of seconds after which the liveness probe times out.                                                                                                                                                                                                                                                                                                                          | `5`                                                                             |
| `livenessProbe.failureThreshold`                             | When a liveness probe fails, Kubernetes will try `failureThreshold` times before giving up.                                                                                                                                                                                                                                                                                          | `3`                                                                             |
| `fluentBit.criEnabled`                                       | We assume that `kubelet`directly communicates with the container engine using the [CRI](https://kubernetes.io/docs/concepts/overview/components/#container-runtime) specification. Set this to `false` if your K8s installation uses [dockershim](https://kubernetes.io/docs/tasks/administer-cluster/migrating-from-dockershim/) instead, in order to get the logs properly parsed. | `true`                                                                          |

### Native (YAML) configuration

Fluent Bit plans to deprecate the classic configuration format at the end of 2026. The chart can generate a Fluent Bit YAML configuration instead. It is opt-in, and `legacy` stays the default, so upgrades change nothing.

```yaml
fluentBit:
  config:
    format: native
    native:
      extraFilters:
        - name: grep
          match: "*"
          exclude: log lvl=debug*
```

`format` picks which set of keys the chart uses. `legacy` reads `fluentBit.config.service`, `inputs`, `filters`, `outputs` and the `extra*` keys. `native` reads the same sections under `fluentBit.config.native`, written as Fluent Bit YAML, and renders them into `fluent-bit.yaml`. The defaults are the same pipeline as legacy: the `tail` input, the `kubernetes` and `record_modifier` filters (or the lowDataMode set), the New Relic output, and the Fluent Bit metrics.

- Needs the `newrelic-fluentbit-output` image `>= 2.2.0` (Fluent Bit 3.2). The chart fails to render with an older tag. A tag that is not a version, such as `latest`, is not checked.
- The sets are separate. In native mode the classic keys are not used, and setting the classic `extraInputs`, `extraFilters`, `extraOutputs` or `parsers` fails the render. In legacy mode, setting a native `extra*` key, `parsers` or `multilineParsers` fails the render. Both would be dropped silently otherwise.
- Helm replaces lists instead of merging them. To change one filter, repeat the others you want to keep, or use `extraFilters` to add one.
- The options of the `newrelic` output must be lowercase in YAML (`licensekey`, `lowdatamode`, `sendmetrics`). The camelCase spelling is not recognised.
- Not supported on Windows yet. Setting `enableWindows` with `native` fails the render.
- To roll back, set `format` back to `legacy` (or remove it) and upgrade. The classic `fluentBit.config.*` values are still there.

### Region when the license key is stored in a Secret

The chart picks the New Relic endpoints (logs and metrics) from your region. When the license key is set with `licenseKey`, the region is detected from the key prefix (for example `eu...` is EU). When the key lives in a Kubernetes Secret (`customSecretName` / `customSecretLicenseKey`), the chart cannot read it, so you must tell it where to send data.

> **Upgrade note:** before this version, a Secret with no region silently sent data to the US endpoints, which returned `403` for EU accounts. The chart now fails to render instead. If you use a Secret, set `region` before upgrading.

| Setup | What to set |
|---|---|
| Key in `licenseKey` | Nothing, the region is detected from the key |
| Key in a Secret, US / EU / JP account | `region: US`, `region: EU` or `region: JP` (also accepted as `global.region`) |
| Key in a Secret, staging account | `nrStaging: true` (no `region` needed) |
| Key in a Secret, FedRAMP account | `fedramp.enabled: true` (no `region` needed) |

Example for an EU account:

```yaml
customSecretName: my-secret
customSecretLicenseKey: license
region: EU
```

Notes:
- An explicit `region` always wins over `nrStaging`, `fedramp.enabled` and the key prefix. For a FedRAMP account, do not set `region` to anything other than `GOV`, or data goes to the commercial endpoints.
- Supported regions are `US`, `EU`, `JP`, `GOV` and `STG` (case-insensitive). Any other value fails to render.
- If both `nrStaging` and `fedramp.enabled` are set, staging wins.

### Fluent Bit persistence modes

Fluent Bit uses a database file to keep track of log lines read from files (offsets). This database file is stored in the host node by default, using a `hostPath` mount. It's specifically stored (by default) in `/var/log/flb_kube.db` to keep things simple, as we're already mounting `/var` for accessing container logs.

Sometimes the security constraints of some clusters don't allow mounting `hostPath`s in read-write mode. That's why you can chose among the following
persistence modes. Each one has their pros and cons.

- `hostPath` (default) will use a `hostPath` mount to store the DB file on the node disk. This is the easiest, cheapest an most reliable option, but prohibited by some cloud vendor security policies.
- `none` will disable the Fluent Bit DB file. This can cause log duplication or data loss in case Fluent Bit gets restarted.
- `persistentVolume` (Linux only) will use a `ReadWriteMany` persistent volume to store the DB file. This will override the `fluentBit.db` path and use `/db/${NODE_NAME}-fb.db` instead. If you use this option in a Windows cluster it will default to `none` on Windows nodes.

#### GKE Autopilot example

If you're using the `persistentVolume` persistence mode you need to provide at least the `storageClass`, and it should be `ReadWriteMany`. This is an example of the configuration for persistence in [GKE Autopilot](https://cloud.google.com/kubernetes-engine/docs/concepts/autopilot-overview).

```
fluentBit:
  persistence:
    mode: persistentVolume
    persistentVolume:
      storageClass: standard-rwx
  linuxMountPath: /var/log
```

### Proxy support

Since Fluent Bit Kubernetes plugin is using [newrelic-fluent-bit-output](https://github.com/newrelic/newrelic-fluent-bit-output) we can configure the [proxy support](https://github.com/newrelic/newrelic-fluent-bit-output#proxy-support) in order to set up the proxy configuration.

#### As environment variables

The easiest way to configure the proxy is by means of specifying the `HTTP_PROXY` or `HTTPS_PROXY` variables as follows:

```
# values-newrelic.yml

fluentBit:
   additionalEnvVariables:
     - name: HTTPS_PROXY
       value: https://your-https-proxy-hostname:3129
```


#### Custom proxy configuration (for proxies using self-signed certificates)

If you need to use a proxy using self-signed certificates, you'll need to mount a volume with the Certificate Authority 
bundle file and reference it from the Fluent Bit configuration as follows:

```
# values-newrelic.yaml
extraVolumes: []
 - name: proxyConfig
   # Example using hostPath. You can also place the caBundleFile.pem contents in a ConfigMap and reference it here instead,
   # as explained here: https://kubernetes.io/docs/concepts/storage/volumes/#configmap
   hostPath:
     path: /path/in/node/to/your/caBundleFile.pem

extraVolumeMounts: []
 - name: proxyConfig
   mountPath: /proxyConfig/caBundleFile.pem

fluentBit:
   config:
     outputs: |
       [OUTPUT]
           Name           newrelic
           Match          *
           licenseKey     ${LICENSE_KEY}
           endpoint       ${ENDPOINT}
           lowDataMode    ${LOW_DATA_MODE}
           Retry_Limit    ${RETRY_LIMIT}
           proxy          https://your-https-proxy-hostname:3129
           caBundleFile   /proxyConfig/caBundleFile.pem
```


## Windows support

Since version `1.7.0`, this Helm chart supports shipping logs from Windows containers. To this end, you need to set the `enableWindows` configuration parameter to `true`.

Windows containers have some constraints regarding Linux containers. The main one being that they can only be executed on _hosts_ using the exact same Windows version and build number. On the other hand, Kubernetes nodes only supports the Windows versions listed [here](https://kubernetes.io/docs/setup/production-environment/windows/intro-windows-in-kubernetes/#windows-os-version-support).

This Helm chart deploys one `DaemonSet` for each of the Windows versions it supports, while ensuring that only containers matching the host operating system will be deployed in each host.

This Helm chart currently supports the following Windows versions:
-  Windows Server LTSC 2019, build 10.0.17763
-  Windows Server LTSC 2022, build 10.0.20348
-  Windows Server LTSC 2025, build 10.0.26100
