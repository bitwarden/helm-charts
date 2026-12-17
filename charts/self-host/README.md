
# Bitwarden Helm Chart

The purpose of this chart is to enable the deployment of [Bitwarden](https://bitwarden.com/) to different Kubernetes environments. This chart is built for usage across multiple Kubernetes hosting scenarios.

> **Note:** Ingress is supported but is no longer the recommended default for this chart. New deployments should use **Gateway API** instead — see the [Gateway API](#gateway-api) section. Be aware that this chart's default ingress controller, ingress-nginx (`className: "nginx"`), was retired by the upstream Kubernetes project in March 2026 and no longer receives updates or security patches, which is another reason to prefer Gateway API or another maintained controller. As of chart 2.0.0, `general.ingress.enabled` defaults to `false`; existing users upgrading from 1.x must explicitly set it to `true` in their values to keep using Ingress. The Ingress examples in this README are preserved as a reference for users mid-migration.

## Requirements

- Kubectl
- Helm 4
- SSL cert and key or certificate provider
- SMTP server/account
- Storage Class that supports ReadWriteMany

---

## Add the repo to Helm

```shell
helm repo add bitwarden https://charts.bitwarden.com/
helm repo update
```

## Installation Steps

### Request Installation secrets

- Request an installation ID and key from: [https://bitwarden.com/host/](https://bitwarden.com/host/)

### Create config file

Create a `my-values.yaml` with only the values you override. Anything you leave out uses the chart default, including any default that changes in a later release.

To list every value and its default:

```shell
helm show values bitwarden/self-host
```

### Update the config file

Set the values required for your environment:

- general.domain
- general.email.replyToEmail
- general.email.smtpHost
- general.email.smtpPort
- general.email.smtpSsl
- sharedStorageClassName
- general.databaseProvider (set to "postgres" if using PostgreSQL, defaults to "mssql")
- database.enabled (set to "false" if using an external SQL server or PostgreSQL)

For routing, choose **one** of the following:

- **Gateway API (recommended):** Set `general.gateway.enabled: true` and configure `general.gateway.parentRefs`. See the [Gateway API](#gateway-api) section below.
- **Ingress:** Set `general.ingress.enabled: true` and configure `general.ingress.className`, `general.ingress.annotations`, `general.ingress.paths`, and `general.ingress.tls.name`. See the note below.

> **Note:** Ingress is supported but is no longer the recommended default for this chart. New deployments should use **Gateway API** — see the [Gateway API](#gateway-api) section. Note that this chart's default ingress controller, ingress-nginx (`className: "nginx"`), was retired by the upstream Kubernetes project in March 2026 and no longer receives updates or security patches. As of chart 2.0.0, `general.ingress.enabled` defaults to `false`; set it explicitly to `true` to keep using Ingress.

Default Nginx values for the Ingress are still present in `values.yaml`. Some other ingress controller examples are provided later in this document and remain as reference material for users mid-migration.

A minimal `my-values.yaml` with Gateway API:

```yaml
general:
  domain: "bitwarden.example.com"
  email:
    replyToEmail: "no-reply@example.com"
    smtpHost: "smtp.example.com"
    smtpPort: "587"
    smtpSsl: "true"
  gateway:
    enabled: true
    parentRefs:
      - name: bitwarden-gateway
        namespace: gateway-system

sharedStorageClassName: "shared-storage"
```

> **Behind a TLS-terminating reverse proxy (e.g. Traefik):** set `general.knownNetworks` to the CIDR range(s) your proxy connects from (for example `"10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"`). This populates ASP.NET's forwarded-headers trusted-networks list so the backends honor `X-Forwarded-Proto` and generate `https` links/redirects. When the proxy terminates TLS and forwards to the backends over http, leaving this empty causes components such as the admin portal to emit `http` redirects.

#### SCIM

The SCIM pod is disabled by default. To enable the SCIM pod, set `component.scim.enabled` in `my-values.yaml` to `true`.

### Create namespace

1. Create a namespace to deploy Bitwarden to. In this guide, we will be using `bitwarden` as the namespace.
    - Run `kubectl create namespace bitwarden`.

### Secrets

Create a secret to set the following values.

- globalSettings__installation__id
- globalSettings__installation__key
- globalSettings__mail__smtp__username
- globalSettings__mail__smtp__password
- globalSettings__yubico__clientId
- globalSettings__yubico__key
- globalSettings__hibpApiKey
- SA_PASSWORD (if using the Bitwarden SQL pod)
- globalSettings__sqlServer__connectionString (if using your own SQL server)
- globalSettings__postgreSql__connectionString (if using PostgreSQL database)
- globalSettings__distributedCache__redis__connectionString (if `general.distributedCache.redis.enabled` is true; required when running multiple replicas of the backend services)
- RABBITMQ_USERNAME and RABBITMQ_PASSWORD (if `rabbitmq.enabled` is true)

Here we document the process of creating the secret using the command line. However, you can also use a CSI secret provider class, which we document an example of under "Installing the Azure Key Vault CSI Driver" later in this README.

Examples of kubectl secret creation are provided below. One is for use with SQL deployed in a pod. The other is for usage with an external SQL server.

- With included SQL pod

  ```shell
  kubectl create secret generic custom-secret -n bitwarden\
      --from-literal=globalSettings__installation__id="REPLACE" \
      --from-literal=globalSettings__installation__key="REPLACE" \
      --from-literal=globalSettings__mail__smtp__username="REPLACE" \
      --from-literal=globalSettings__mail__smtp__password="REPLACE" \
      --from-literal=globalSettings__yubico__clientId="REPLACE" \
      --from-literal=globalSettings__yubico__key="REPLACE" \
      --from-literal=globalSettings__hibpApiKey="REPLACE" \
      --from-literal=SA_PASSWORD="REPLACE"
  ```

- With external SQL server

  ```shell
  kubectl create secret generic custom-secret -n bitwarden\
      --from-literal=globalSettings__installation__id="REPLACE" \
      --from-literal=globalSettings__installation__key="REPLACE" \
      --from-literal=globalSettings__mail__smtp__username="REPLACE" \
      --from-literal=globalSettings__mail__smtp__password="REPLACE" \
      --from-literal=globalSettings__sqlServer__connectionString="Data Source=tcp:<SERVERNAME>,1433;Initial Catalog=vault;Persist Security Info=False;User ID=<USER>;Password=<PASSWORD>;Multiple Active Result Sets=False;Connect Timeout=30;Encrypt=True;Trust Server Certificate=True" \
      --from-literal=globalSettings__yubico__clientId="REPLACE" \
      --from-literal=globalSettings__yubico__key="REPLACE" \
      --from-literal=globalSettings__hibpApiKey="REPLACE" \
  ```

- With external PostgreSQL database

  ```shell
  kubectl create secret generic custom-secret -n bitwarden\
      --from-literal=globalSettings__installation__id="REPLACE" \
      --from-literal=globalSettings__installation__key="REPLACE" \
      --from-literal=globalSettings__mail__smtp__username="REPLACE" \
      --from-literal=globalSettings__mail__smtp__password="REPLACE" \
      --from-literal=globalSettings__postgreSql__connectionString="Host=<HOSTNAME>;Port=5432;Database=<DATABASE>;Username=<USER>;Password=<PASSWORD>" \
      --from-literal=globalSettings__yubico__clientId="REPLACE" \
      --from-literal=globalSettings__yubico__key="REPLACE" \
      --from-literal=globalSettings__hibpApiKey="REPLACE"
  ```

__*NOTE: These commands are recorded in your shell history. To avoid this, consider setting up a CSI secret provider class.*__

Set `secrets.secretName` to the name of the secret created above.

#### Distributed Cache (Redis)

When running multiple replicas of the backend services (API, Identity, Admin, SSO, Notifications, Events, SCIM), an external Redis is required for distributed caching, rate-limit coordination, and the SignalR backplane. The chart does not deploy Redis — bring your own (e.g. AWS ElastiCache, Azure Cache for Redis, Google Memorystore, or a self-managed Redis).

To enable, set the following in `values.yaml`:

```yaml
general:
  distributedCache:
    redis:
      enabled: true
      # Optional: override which Kubernetes Secret holds the connection string.
      # Defaults to secrets.secretName when empty.
      secretName: ""
```

Then add the connection string key to the referenced Secret:

```shell
kubectl create secret generic custom-secret -n bitwarden\
    --from-literal=globalSettings__distributedCache__redis__connectionString="<redis-host>:6379,password=<password>,ssl=True,abortConnect=False" \
    ...other keys as above
```

The same key can also be supplied via your CSI secret provider class.

#### Scaling backend services

Once the distributed cache is enabled, the following backend deployments support horizontal scaling via a per-component `replicas` field:

- `component.api.replicas`
- `component.identity.replicas`
- `component.admin.replicas`
- `component.sso.replicas`
- `component.events.replicas`
- `component.scim.replicas`

Each defaults to `1`. Example:

```yaml
general:
  distributedCache:
    redis:
      enabled: true
component:
  api:
    replicas: 3
  identity:
    replicas: 3
```

The chart will fail render with a clear error if any of these is set above `1` while `general.distributedCache.redis.enabled` is `false`, since coordinated session, token, and rate-limit state would otherwise diverge across pods.

`notifications` is not yet covered by this scaling support — its SignalR backplane requires a separate Redis env var that will be wired in a follow-up. Other components (`web`, `icons`, `attachments`, `mssql`) remain single-replica via this chart.

#### Message broker (RabbitMQ)

The chart can deploy a single-node RabbitMQ broker and connect the Bitwarden services that handle organization events to it. It is off by default. Today the server uses the broker to carry organization events: with it on, the services publish events to the broker, and the `events` service writes them to the database (the Admin Console event log) and hands them to any configured event integrations.

To enable, add the broker credentials to the secret named in `secrets.secretName`, in the same way as `SA_PASSWORD`, then set the following in `values.yaml`:

```yaml
rabbitmq:
  enabled: true
```

This deploys a RabbitMQ StatefulSet (the plain `rabbitmq` Alpine image, with no management UI) and a 1Gi data volume. It adds the `globalSettings__eventLogging__rabbitMq__*` connection settings to the services that publish events (`admin`, `api`, `identity`, `scim`, `sso`) and to the `events` service that processes them. Each of these waits in an init container until the broker accepts connections, so the services start correctly when the broker is slow to start. The other components are unchanged.

__Credentials:__ the chart does not generate the broker credentials. Add `RABBITMQ_USERNAME` and `RABBITMQ_PASSWORD` to your secret, either with `kubectl` (add these lines to the `kubectl create secret` command above) or through your CSI secret provider:

```shell
    --from-literal=RABBITMQ_USERNAME="bitwarden" \
    --from-literal=RABBITMQ_PASSWORD="REPLACE"
```

To keep them in a different Secret, set `rabbitmq.credentials.secretName`. If your keys are named differently, also set `usernameKey` / `passwordKey`.

The broker applies these credentials only on first start, when its data volume is empty. To change the password later, update the Secret and run `rabbitmqctl change_password <username> <new password>` in the broker pod, then restart the Bitwarden components.

__Dead-letter retention:__ when an event integration (for example, a SIEM) keeps failing, the server moves its messages to the `integration-dead-letter-queue` on the broker. Nothing redelivers them, and they include the integration's configuration, such as its token. The chart sets `rabbitmq.deadLetterTimeToLive` (default `7.00:00:00`, seven days) so they expire instead of filling the broker's volume. The value is a .NET `TimeSpan`, and the server caps it at about 24 days. Set it to `""` to keep them indefinitely, which is the server's default and makes the server log a warning.

The retention is applied only when the queue is first created. Changing `rabbitmq.deadLetterTimeToLive` later has no effect on an existing queue (the server logs a warning and leaves the queue as it is). To change retention on an existing broker, set a RabbitMQ policy in the broker pod instead; for example, for three days:

```shell
kubectl exec -n <namespace> <release>-self-host-rabbitmq-0 -- \
  rabbitmqctl set_policy dlq-ttl "^integration-dead-letter-queue$" '{"message-ttl":259200000}' --apply-to queues
```

When both are set, RabbitMQ uses the lower of the two, so a policy can shorten the retention but not lengthen it.

__OpenShift:__ the broker runs as a fixed UID by default, which `restricted-v2` rejects. See [Exceptions](#exceptions) for the values to unset.

__Limitations:__

- The broker is reachable only inside the cluster (a `ClusterIP` Service on port 5672), and AMQP traffic between the services and the broker is not encrypted. The server does not yet support TLS or a non-default port for RabbitMQ.
- Events are only recorded for organizations created from a Teams or Enterprise license.
- Event integrations can only deliver to destinations on public addresses. The server refuses private-network destinations.
- Without the Redis distributed cache (see above), changes to an organization's event integrations may not reach the `events` service until it restarts.

The chart deploys one broker; pointing the services at an external RabbitMQ is not supported.

#### Custom Encryption Keys and Certificate

By default, the chart generates encryption keys and an identity certificate. You may also provide your own if desired.

__Generated (default):__

- Encryption keys: `globalSettings__internalIdentityKey`, `globalSettings__oidcIdentityClientKey`, `globalSettings__duo__aKey`
- Identity certificate: Self-signed certificate for the identity server

__Providing your own encryption keys and certificate:__

To provide your own encryption keys and identity certificate, you'll create __two Kubernetes secrets__:

1. Main configuration secret as shown in the previous section.
2. Certificate secret which contains the .pfx certificate along with the certificate password.

Steps to create the secrets:

Generate three random 64-character hex strings for the encryption keys:

   ```shell
   openssl rand -hex 64 # Repeat three times
   ```

1. Generate a `identity.pfx` certificate for the identity service. You can use OpenSSL or any other certificate tool to generate a self-signed certificate.

    Example using OpenSSL:

    ```shell
      openssl req -x509 -newkey rsa:4096 -sha256 -nodes -keyout identity.key -out identity.crt -subj "/CN=Bitwarden IdentityServer" -days 10950

      openssl pkcs12 -export -out ./identity/identity.pfx -inkey identity.key -in identity.crt -passout pass:<your-pfx-password>
    ```

    Replace `<your-pfx-password>` with a strong password for the .pfx file.

2. Create the main configuration secret with the encryption keys and secrets from the previous section:

   ```shell
   kubectl create secret generic custom-secret -n bitwarden \
       --from-literal=globalSettings__internalIdentityKey="<64-char-hex-key-1>" \
       --from-literal=globalSettings__oidcIdentityClientKey="<64-char-hex-key-2>" \
       --from-literal=globalSettings__duo__aKey="<64-char-hex-key-3>" \
       ... (other required fields from the Secrets section above)
   ```

3. Create the certificate secret with the .pfx file and password:

   ```shell
   kubectl create secret generic custom-certificate-secret -n bitwarden \
       --from-literal=globalSettings__identityServer__certificatePassword="<your-pfx-password>" \
       --from-file=identity.pfx=./path/to/your/identity.pfx
   ```

4. Configure `my-values.yaml` to use your custom secrets:

   ```yaml
   secrets:
     secretName: "custom-secret"
     secretKeys:
       generate: false
     identityCertificate:
       generate: false
       secretName: "custom-certificate-secret"
   ```

__*NOTE: In this example, generic Kubernetes secrets were used. You can also choose to provide these secrets with a SecretProviderClass for integration with external secret management systems. See [Installing the Azure Key Vault CSI Driver](#installing-the-azure-key-vault-csi-driver) or [Setting secrets using AWS Secrets Manager](#setting-secrets-using-aws-secrets-manager) for examples of other CSI secret provider classes.

### Rotating a vulnerable identity certificate password

Chart versions __earlier than 2.0.0__ contained a bug that generated the identity certificate password as the literal string `map[]` instead of a random value. If your deployment was originally installed with one of those versions and used the default `secrets.identityCertificate.generate: true`, your `identity.pfx` is encrypted with a publicly known password and must be rotated.

Charts that carry the detection check refuse to install or upgrade while this password is in place, and point you at this section. Rotation is done with `kubectl` and `openssl` — it does not require Helm, so the block does not prevent you from fixing the problem.

> __Important:__ the check was added after 2.2.0, so chart versions from 2.0.0 up to and including 2.2.0 do __not__ perform it. If you upgraded on one of those versions and it succeeded, that is not evidence you are unaffected — run the command below to check.

#### Check whether you are affected

```shell
kubectl get secret <release-name>-identity-cert-password -n bitwarden -o jsonpath='{.data.globalSettings__identityServer__certificatePassword}' | base64 -d; echo
```

If this prints `map[]`, rotate using the steps below. If it prints a 32-character random string, or the secret does not exist, no action is needed.

If the password secret exists but the certificate secret does not:

```shell
kubectl get secret <release-name>-identity-cert -n bitwarden
```

then the password is an orphan left behind by a previous release — there is no certificate to re-encrypt. Delete it rather than rotating, and the install or upgrade will proceed:

```shell
kubectl delete secret <release-name>-identity-cert-password -n bitwarden
```

> __Note:__ the chart reads this secret with the Helm `lookup` function, which uses __your__ kubeconfig credentials and returns nothing during `helm template` or `--dry-run`. A clean `helm template` run does not mean the deployment is clean — run the `kubectl` command above to be sure.

#### Rotate the password

These steps re-encrypt the __existing__ certificate under a new password rather than issuing a new one. Because the signing certificate is unchanged, access tokens already issued to your users remain verifiable — unlike generating a replacement certificate, which invalidates every issued token and signs everyone out.

Step 4 restarts the identity and sso pods, so expect a short interruption to sign-in and token refresh while they roll. Plan a maintenance window, and verify users can still sign in before considering the rotation complete.

1. Export the current certificate from the cluster. Note this is the `-identity-cert` secret, __not__ `-identity-cert-password` — the certificate and the password live in two different secrets:

    ```shell
    kubectl get secret <release-name>-identity-cert -n bitwarden -o jsonpath='{.data.identity\.pfx}' | base64 -d > identity.pfx
    ```

    For a release named `self-host`:

    ```shell
    kubectl get secret self-host-identity-cert -n bitwarden -o jsonpath='{.data.identity\.pfx}' | base64 -d > identity.pfx
    ```

    Check the file is not empty before continuing:

    ```shell
    wc -c < identity.pfx
    ```

    A size of `0` means the secret or the `identity.pfx` key was not found — usually a typo in the secret name. Fix that before moving on: `openssl` reports nothing at all when handed an empty file, so the next step would fail silently and step 3 would then complain about a missing `identity.pem`.

2. Generate a new password and re-encrypt the certificate with it:

    ```shell
    export NEW_PASSWORD=$(openssl rand -base64 24)
    openssl pkcs12 -in identity.pfx -out identity.pem -nodes -passin pass:'map[]'
    openssl pkcs12 -export -out identity-rotated.pfx -in identity.pem -passout env:NEW_PASSWORD
    ```

    Notes on these commands:

    - The `map[]` in `-passin` must be quoted — the brackets are shell glob characters.
    - `NEW_PASSWORD` must be exported as an environment variable, because `-passout env:NEW_PASSWORD` reads it from the environment. Using `env:` rather than `pass:` keeps the new password out of the process list, where any other user on the machine could read it.
    - Run all three in the same shell session, or `NEW_PASSWORD` will be lost before step 3.
    - Each command is a single line. If you reflow them onto multiple lines with `\`, make sure no whitespace follows the backslash — that silently breaks the continuation and `openssl` will either reject the arguments or drop into an interactive password prompt.

3. Update both secrets in place:

    ```shell
    kubectl create secret generic <release-name>-identity-cert -n bitwarden --from-file=identity.pfx=./identity-rotated.pfx --dry-run=client -o yaml | kubectl apply -f -
    kubectl create secret generic <release-name>-identity-cert-password -n bitwarden --from-literal=globalSettings__identityServer__certificatePassword="$NEW_PASSWORD" --dry-run=client -o yaml | kubectl apply -f -
    ```

    Both commands print a warning like `resource secrets/... is missing the kubectl.kubernetes.io/last-applied-configuration annotation`. This is expected and harmless — the chart's pre-install hook creates these secrets imperatively with `kubectl create secret`, so they have never carried the annotation that `kubectl apply` maintains. kubectl adds it automatically and applies the update; the warning does not appear on subsequent runs. Look for `secret/... configured` on the following line to confirm it worked.

    Confirm the password secret now holds the new value rather than `map[]`:

    ```shell
    kubectl get secret <release-name>-identity-cert-password -n bitwarden -o jsonpath='{.data.globalSettings__identityServer__certificatePassword}' | base64 -d; echo
    ```

4. Restart the components that consume the certificate:

    ```shell
    kubectl rollout restart deployment/<release-name>-identity -n bitwarden
    kubectl rollout restart deployment/<release-name>-sso -n bitwarden

    kubectl rollout status deployment/<release-name>-identity -n bitwarden
    kubectl rollout status deployment/<release-name>-sso -n bitwarden
    ```

    If either rollout does not complete, the new certificate is not loading. Check `kubectl logs deployment/<release-name>-identity -n bitwarden` for certificate errors — the previous secret values are recoverable from your `identity.pfx` export in step 1 if you need to roll back.

5. Once both rollouts have completed successfully, delete the local working files — `identity.pem` in particular contains the unencrypted private key:

    ```shell
    rm identity.pfx identity.pem identity-rotated.pfx
    ```

`helm upgrade` will now proceed as normal.

> __If step 2 fails__ because the certificate cannot be read, you can generate a replacement certificate instead using the `openssl req` command from the previous section and load it into the same two secrets. Be aware that a __new certificate invalidates every issued token__ — all users will be signed out and will need to log in again. Only do this if re-encrypting is not possible.

### Optional Values

Replace any optional values in `my-values.yaml` to best fit your cluster. This includes changing of resource limits and requests.

#### Image Configuration

__Overriding all core component versions:__

```yaml
general:
  coreVersionOverride: "2025.12.0"
  webVersionOverride: "2025.12.0"
```

When `coreVersionOverride` is set, all core components (api, admin, identity, etc.) will use this version. The `webVersionOverride` applies specifically to the Web component. If these are empty, the chart's default versions are used from appVersion in Chart.yaml.

__Using a custom registry:__

```yaml
component:
  api:
    image:
      repository: custom-registry.io/bitwarden/api
```

You can override the image repository for any component.

#### Admin Startup Probe

The Admin container has a startup probe on `/alive`, and the liveness probe starts only after it passes. With `databaseProvider: postgres`, Admin applies the database migrations at startup, so a slow database or migration needs a longer startup budget. The default budget is 600 seconds (`periodSeconds` x `failureThreshold`). Raise `failureThreshold` to extend it:

```yaml
component:
  admin:
    startupProbe:
      failureThreshold: 120
```

#### Extra Volumes

Every long-running service under `component.<name>` accepts `extraVolumeMounts` (added to the container) and `extraVolumes` (added to the pod). The pre-/post-install hook and job pods share a single `jobs.extraVolumeMounts` / `jobs.extraVolumes` pair, and the database (MSSQL) pod uses `database.extraVolumeMounts` / `database.extraVolumes`. All default to `[]`, so leaving them unset changes nothing.

This is useful for hardened deployments that set `readOnlyRootFilesystem: true`, where containers need writable scratch space (typically `/tmp`) mounted as an `emptyDir`. Supply the volume where it is needed instead of patching the chart:

```yaml
# Writable /tmp for the hardened app containers
component:
  api:
    securityContext:
      readOnlyRootFilesystem: true
    extraVolumeMounts:
      - name: tmp
        mountPath: /tmp
    extraVolumes:
      - name: tmp
        emptyDir: {}

# Writable /tmp for every pre-/post-install hook and job pod
jobs:
  securityContext:
    readOnlyRootFilesystem: true
  extraVolumeMounts:
    - name: tmp
      mountPath: /tmp
  extraVolumes:
    - name: tmp
      emptyDir: {}

# Writable scratch for the MSSQL pod
database:
  extraVolumeMounts:
    - name: mssql-secrets
      mountPath: /var/opt/mssql/secrets
  extraVolumes:
    - name: mssql-secrets
      emptyDir: {}
```

`extraVolumes` accepts any Kubernetes volume source (`emptyDir`, `configMap`, `secret`, `persistentVolumeClaim`, `csi`, etc.), and each `extraVolumeMounts` entry must reference a volume `name` defined in the corresponding `extraVolumes` list.

#### Raw Manifests Files

This chart allows you to include other Kubernetes manifest files either pre- or post-install. To do this, update the `rawManifests` section of the chart

```yaml
rawManifests:
  preInstall: []
  postInstall: []
```

> **Note:** The example below predates Gateway API support and is preserved as reference material. Ingress is supported but is no longer the recommended default for this chart; for new deployments prefer the [Gateway API](#gateway-api) section. Note that as of chart 2.0.0, `general.ingress.enabled` defaults to `false`, so the `enabled: false` step the example refers to is now the default.

The example below shows how you can use the raw manifests to install Traefik's IngressRoute instead of using the Kubernetes Ingress controller. Note that you will want to disable the ingress controller under `general.ingress.enabled` to use this.

```yaml
rawManifests:
  preInstall: []
  postInstall:
  - apiVersion: traefik.io/v1alpha1
    kind: Middleware
    metadata:
      name: "bitwarden-self-host-middleware-stripprefix"
    spec:
      stripPrefix:
        prefixes:
          - /api
          - /attachments
          - /icons
          - /notifications
          - /events
          - /scim
          ##### NOTE:  Admin, Identity, and SSO will not function correctly with path strip middleware
  - apiVersion: traefik.io/v1alpha1
    kind: IngressRoute
    metadata:
      name: "bitwarden-self-host-ingress"
    spec:
      entryPoints:
        - websecure
      routes:
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/`)
          services:
            - kind: Service
              name: bitwarden-self-host-web
              passHostHeader: true
              port: 5000
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/api/`)
          services:
            - kind: Service
              name: bitwarden-self-host-api
              port: 5000
          middlewares:
            - name: "bitwarden-self-host-middleware-stripprefix"
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/attachments/`)
          services:
            - kind: Service
              name: bitwarden-self-host-api
              port: 5000
          middlewares:
            - name: "bitwarden-self-host-middleware-stripprefix"
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/icons/`)
          services:
            - kind: Service
              name: bitwarden-self-host-icons
              port: 5000
          middlewares:
            - name: "bitwarden-self-host-middleware-stripprefix"
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/notifications/`)
          services:
            - kind: Service
              name: bitwarden-self-host-notifications
              port: 5000
          middlewares:
            - name: "bitwarden-self-host-middleware-stripprefix"
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/events/`)
          services:
            - kind: Service
              name: bitwarden-self-host-events
              port: 5000
          middlewares:
            - name: "bitwarden-self-host-middleware-stripprefix"
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/scim/`)
          services:
            - kind: Service
              name: bitwarden-self-host-scim
              port: 5000
          middlewares:
            - name: "bitwarden-self-host-middleware-stripprefix"
        ##### NOTE:  SSO will not function correctly with path strip middleware
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/sso/`)
          services:
            - kind: Service
              name: bitwarden-self-host-sso
              port: 5000
        ##### NOTE:  Identity will not function correctly with path strip middleware
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/identity/`)
          services:
            - kind: Service
              name: bitwarden-self-host-identity
              port: 5000
        ##### NOTE:  Admin will not function correctly with path strip middleware
        - kind: Rule
          match: Host(`REPLACEME.COM`) && PathPrefix(`/admin`)
          services:
            - kind: Service
              name: bitwarden-self-host-admin
              port: 5000
      tls:
        certResolver: letsencrypt
```

Note that the certResolver is deployed with the Traefik ingress configuration.

### Install Helm Chart

1. Run `helm upgrade bitwarden bitwarden/self-host --install --namespace bitwarden --values my-values.yaml`.
    - This installs/upgrades a release named `bitwarden`, in the namespace `bitwarden`, using values from `my-values.yaml`.
    - This may take over a minute to fully come up (some of the services might register as failed in the meantime)
    - You can see help information for the `helm install` command by running `helm install --help`.
    - You can see help information for the `helm upgrade` command by running `helm upgrade --help`.

> The current Bitwarden release is architected in a way which requires the sharing of persistent data between containers and therefore requires storage which supports the access mode ReadWriteMany.

Edit values.yaml and update to suit your configuration.

Minimal required to get a running installation:

#### Argo CD support

> **Upgrading from chart 1.x to 2.0.0 with Argo CD:** Chart 2.0.0 flips the default of `general.ingress.enabled` from `true` to `false`. On the next sync after the upgrade, Argo CD will see the Ingress resource as `OutOfSync` and — if auto-prune is enabled — delete it, leaving Bitwarden unreachable. Either set `general.ingress.enabled: true` explicitly in your values before bumping the chart version, or complete the migration to Gateway API first (see the [Gateway API](#gateway-api) section). The same risk applies to Flux `HelmRelease` reconciles.

To deploy the chart using Argo CD, you must use Argo CD sync phases and hooks to deploy resources in order. You can do this by setting the Argo CD annotations on the jobs and database resources in `my-values.yaml` and disabling the cleanup job.

> Refer to the [Argo CD documentation](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-waves/) for details about sync phases and hooks.

Example configuration:

```yaml
# Set the Argo CD annotations on the Kubernetes jobs
jobs:
  db:
    preInstallMigrator:
      annotations:
        argocd.argoproj.io/hook: Sync
  setup:
    annotations:
      argocd.argoproj.io/hook: PreSync
  secret:
    annotations:
      argocd.argoproj.io/hook: PreSync
  cleanup:
    enabled: false

# Set the Argo CD annotations on the database resources
database:
  annotations:
    argocd.argoproj.io/sync-wave: "-1"
  volume:
    backups:
      annotations:
        argocd.argoproj.io/sync-wave: "-1"
    data:
      annotations:
        argocd.argoproj.io/sync-wave: "-1"
    log:
      annotations:
        argocd.argoproj.io/sync-wave: "-1"
```

## Gateway API

Gateway API (`gateway.networking.k8s.io/v1`) is recommended to use, opposed to the Ingress API. This chart renders an `HTTPRoute` when `general.gateway.enabled` is set to `true`. The `Gateway` resource itself is **not** managed by this chart — you (or your platform team) create and own it, and the chart's `HTTPRoute` attaches to it via `parentRefs`. TLS terminates on the Gateway, not on the HTTPRoute.

### Prerequisites

- Gateway API CRDs v1.4.0 or later installed in the cluster.
- A Gateway API controller installed in the cluster (e.g. Istio, Envoy Gateway, Contour, NGINX Gateway Fabric).
- A `Gateway` resource you manage that listens for traffic on your Bitwarden domain.

### Minimal values

```yaml
general:
  domain: "vault.example.com"
  ingress:
    # Ingress is not the default; explicitly off (this is also the default as of chart 2.0.0)
    enabled: false
  gateway:
    enabled: true
    parentRefs:
      - name: my-gateway
        namespace: gateway-system
        sectionName: https
```

See `general.gateway.*` in `values.yaml` for the full configuration surface, including per-service path overrides, annotations, and labels.

### Migration from Ingress

1. Stand up a `Gateway` resource and verify it accepts traffic for your Bitwarden domain.
2. Add `general.gateway.enabled: true` and `general.gateway.parentRefs` to your `my-values.yaml`. Leave `general.ingress.enabled: true` for now so traffic is not interrupted.
3. Run `helm upgrade`. The chart will render both an `Ingress` and an `HTTPRoute` in parallel during cutover.
4. Repoint DNS (or your external load balancer) from the Ingress address to the Gateway address.
5. Once traffic is flowing through the Gateway, set `general.ingress.enabled: false` (or remove the override entirely) and run `helm upgrade` again. The Ingress resource will be removed.

---

## Example Deployment on AKS

Below is an example of deploying this chart on AKS using various ingress controllers and cert-manager to provision the certificate from LetsEncrypt.

### Create namespace in AKS

```shell
kubectl create ns bitwarden
```

### Deploy the ingress controller

#### Nginx

> **Note:** Ingress is supported but is no longer the recommended default for this chart. The ingress-nginx controller used in this example was **retired by the upstream Kubernetes project in March 2026** and no longer receives updates or security patches — new deployments should use **Gateway API** (see the [Gateway API](#gateway-api) section) or another maintained controller. The example below is preserved as a reference for users mid-migration. As of chart 2.0.0, `general.ingress.enabled` defaults to `false`; set it explicitly to `true` to keep using Ingress.

This is the simplest ingress to setup and has been provided as the default. You will need the ingress controller installed if you have not already done so. Follow the basic configuration found at ["Create an unmanaged ingress controller"](https://learn.microsoft.com/en-us/azure/aks/ingress-basic?tabs=azure-cli#basic-configuration).

Then update the my-values.yaml file:

```yaml
general:
  # Domain name for the service
  domain: "REPLACE"
  ingress:
    # Set to false if using a custom ingress
    enabled: true
    # Current supported values for ingress type include: nginx
    className: "nginx"
     ## - Annotations to add to the Ingress resource
    annotations:
      nginx.ingress.kubernetes.io/force-ssl-redirect: "true"
      nginx.ingress.kubernetes.io/use-regex: "true"
      nginx.ingress.kubernetes.io/rewrite-target: /$1
```

These annotations can be used as-is.

#### Azure Application Gateway

> **Note:** Ingress is supported but is no longer the recommended default for this chart. New deployments should use **Gateway API** — see the [Gateway API](#gateway-api) section. The example below is preserved as a reference for users mid-migration. As of chart 2.0.0, `general.ingress.enabled` defaults to `false`; set it explicitly to `true` to keep using Ingress.

Azure customers might want to use an Azure Application Gateway as the ingress controller for their AKS cluster. You will want to [enable the Application Gateway ingress controller for your cluster](https://learn.microsoft.com/en-us/azure/application-gateway/tutorial-ingress-controller-add-on-existing) before making these configuration changes.

Update the my-values.yaml file. Tweak the annotations as necessary for your environment.

```yaml
general:
  domain: "replaceme.com"
  ingress:
    enabled: true
    className: "azure-application-gateway" # This value might be different depending on how you created your ingress controller. Use "kubectl get ingressclasses -A" to find the name if unsure
     ## - Annotations to add to the Ingress resource
    annotations:
      appgw.ingress.kubernetes.io/ssl-redirect: "true"
      appgw.ingress.kubernetes.io/use-private-ip: "false" # This might be true depending on your setup
      appgw.ingress.kubernetes.io/rewrite-rule-set: "bitwarden-ingress" # Make note of whatever you set this value to. It will be used later.
      appgw.ingress.kubernetes.io/connection-draining: "true" # Update as necessary
      appgw.ingress.kubernetes.io/connection-draining-timeout: "30" # Update as necessary
    ## - Labels to add to the Ingress resource
    labels: {}
    # Certificate options
    tls:
      # TLS certificate secret name
      name: tls-secret
      # Cluster cert issuer (ex. Let's Encrypt) name if one exists
      clusterIssuer: letsencrypt-staging
    paths:
      web:
        path: /*
        pathType: ImplementationSpecific
      attachments:
        path: /attachments/*
        pathType: ImplementationSpecific
      api:
        path: /api/*
        pathType: ImplementationSpecific
      icons:
        path: /icons/*
        pathType: ImplementationSpecific
      notifications:
        path: /notifications/*
        pathType: ImplementationSpecific
      events:
        path: /events/*
        pathType: ImplementationSpecific
      scim:
        path: /scim/*
        pathType: ImplementationSpecific
      sso:
        path: /sso/*
        pathType: ImplementationSpecific
      identity:
        path: /identity/*
        pathType: ImplementationSpecific
      admin:
        path: /admin*
        pathType: ImplementationSpecific
```

__*NOTE: Make sure to update the paths to what you see here.*__

Further settings will need to be set after the deployment on the Application Gateway itself.

### Let's Encrypt

If you have not done so, first install cert-manager on the cluster.

```shell
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.11.0/cert-manager.yaml
```

> It is recommended to use the staging configuration of Let's Encrypt until your DNS records have been pointed correctly.

Use one of the following certificate issuers depending on if you are in a production or a pre-production environment:

#### Staging

```shell
cat <<EOF | kubectl apply -n bitwarden -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-staging
spec:
  acme:
    server: https://acme-staging-v02.api.letsencrypt.org/directory
    email: me@example.com
    privateKeySecretRef:
      name: tls-secret
    solvers:
      - http01:
          ingress:
            class: nginx #use "azure/application-gateway" for Application Gateway ingress
EOF
```

#### Production

```shell
cat <<EOF | kubectl apply -n bitwarden -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-production
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: me@example.com
    privateKeySecretRef:
      name: tls-secret
    solvers:
      - http01:
          ingress:
            class: nginx #use "azure/application-gateway" for Application Gateway ingress
EOF
```

Alternatively, you can create the cluster issuer via the `rawManifets.preInstall` section of `my-values.yaml`.

Finally, set the ingress TLS information in `my-values.yaml`:

```yaml
  ingress:

    ...

    # Certificate options
    tls:
      # TLS certificate secret name
      name: tls-secret
      # Cluster cert issuer (ex. Let's Encrypt) name if one exists
      clusterIssuer: letsencrypt-staging
```

### Create a storage class

We will use the Azure File storage class for persistent storage:

```shell
cat <<EOF | kubectl apply -n bitwarden -f -
kind: StorageClass
apiVersion: storage.k8s.io/v1
metadata:
  name: azure-file
  namespace: bitwaren
provisioner: file.csi.azure.com
allowVolumeExpansion: true
mountOptions:
  - dir_mode=0777
  - file_mode=0777
  - uid=0
  - gid=0
  - mfsymlinks
  - cache=strict
  - actimeo=30
parameters:
  skuName: Standard_LRS
EOF
```

Alternatively, you can create the storage class via the `rawManifets.preInstall` section of `my-values.yaml`.

Set the `sharedStorageClassName` value in `my-values.yaml` to match the name provided.

```yaml
sharedStorageClassName: "azure-file"
```

### Configure remaining values

See the configuration sections above for required values. Secrets can be configured using the standard CLI method already provided. However, you can also use Azure Key Vault as the source for your secrets. This is optional but recommended.

#### Installing the Azure Key Vault CSI Driver

The following will add the Azure Key Vault CSI driver to an existing cluster. More information can be found in this article: [Use the Azure Key Vault Provider for Secrets Store CSI Driver in an Azure Kubernetes Service (AKS) cluster](https://learn.microsoft.com/en-us/azure/aks/csi-secrets-store-driver)

```shell
az aks enable-addons --addons azure-keyvault-secrets-provider --name REPLACE --resource-group REPLACE
```

You will also want to configure identity access for your cluster to the Key Vault. This article provides a couple of different options: [Provide an identity to access the Azure Key Vault Provider for Secrets Store CSI Driver in Azure Kubernetes Service (AKS)](https://learn.microsoft.com/en-us/azure/aks/csi-secrets-store-identity-access)

Once the cluster identity has been granted access to the Key Vault, you will need to create a SecretProviderClass. An example is provided below.

```shell
cat <<EOF | kubectl apply -n bitwarden -f -
apiVersion: secrets-store.csi.x-k8s.io/v1
kind: SecretProviderClass
metadata:
  name: bitwarden-azure-keyvault-csi
  labels:
    app.kubernetes.io/component: secrets
  annotations:
spec:
  provider: azure
  parameters:
    useVMManagedIdentity: "true" # Set to false for workload identity
    userAssignedIdentityID: "<REPLACE>" # Set the clientID of the user-assigned managed identity to use
    # clientID: "<REPLACE>" # Setting this to use workload identity
    keyvaultName: "<REPLACE>"
    cloudName: "AzurePublicCloud"
    objects: |
      array:
        - |
          objectName: installationid
          objectAlias: installationid
          objectType: secret
          objectVersion: ""
        - |
          objectName: installationkey
          objectAlias: installationkey
          objectType: secret
          objectVersion: ""
        - |
          objectName: smtpusername
          objectAlias: smtpusername
          objectType: secret
          objectVersion: ""
        - |
          objectName: smtppassword
          objectAlias: smtppassword
          objectType: secret
          objectVersion: ""
        - |
          objectName: yubicoclientid
          objectAlias: yubicoclientid
          objectType: secret
          objectVersion: ""
        - |
          objectName: yubicokey
          objectAlias: yubicokey
          objectType: secret
          objectVersion: ""
        - |
          objectName: hibpapikey
          objectAlias: hibpapikey
          objectType: secret
          objectVersion: ""
        - |
          objectName: sapassowrd #-OR- dbconnectionstring if external SQL
          objectAlias: sapassowrd #-OR- dbconnectionstring if external SQL
          objectType: secret
          objectVersion: ""
    tenantId: "<REPLACE>"
  secretObjects:
  - secretName: "bitwarden-secret"
    type: Opaque
    data:
    - objectName: installationid
      key: globalSettings__installation__id
    - objectName: installationkey
      key: globalSettings__installation__key
      key: globalSettings__mail__smtp__username
    - objectName: smtppassword
      key: globalSettings__mail__smtp__password
    - objectName: yubicoclientid
      key: globalSettings__yubico__clientId
    - objectName: yubicokey
      key: globalSettings__yubico__key
    - objectName: hibpapikey
      key: globalSettings__hibpApiKey
    - objectName: sapassowrd #-OR- dbconnectionstring if external SQL
      key: SA_PASSWORD #-OR- globalSettings__sqlServer__connectionString if external SQL
EOF
```

Alternatively, you can create the secrets provider via the `rawManifets.preInstall` section of `my-values.yaml`.

Note the spots in the definition that say `"<REPLACE>"`. These will need to be updated for your environment. Also note that you will again have the choice between using the SQL Server Pod and an external SQL Server. Those spots that will need to change have been marked with a comment. Finally, you can name the secrets in Azure Key Vault based on your own naming convention. If you do so, you must make certain that to update the objectName properties under `spec.parameters.objects.array` to match the secrets created in Key Vault.

The following commands would create these secrets in a Key Vault:

```shell
kvname="kv-aks-bw-helm-cus-01"
az keyvault secret set --name installationid --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name installationkey --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name smtpusername --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name smtppassword --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name yubicoclientid --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name yubicokey --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name hibpapikey --vault-name $kvname --value <REPLACEME>
az keyvault secret set --name sapassword --vault-name $kvname --value '"<REPLACEME>"'
# - OR -
# az keyvault secret set --name dbconnectionstring --vault-name $kvname --value '"<REPLACEME>"'
```

__*NOTE:  These values will be stored in your shell history. There are many other ways to set Key Vault secrets that are outside of the scope of this document. This provides you with one option.*__

Now, edit `my-values.yaml` to use this secret provider class we created.

```yaml
secrets:
  secretName: bitwarden-secret # spec.secretObjects.secretName in example
  secretProviderClass: bitwarden-azure-keyvault-csi #metadata.name in example
```

### Create Empty Azure Application Gateway Rewrite Set

Application Gateway ingress deployments have a few more required steps for Bitwarden to function correctly. If you are using another ingress controller, you may skip to the next section.

We will need to create a rewrite set on the Application Gateway. There are various ways of doing this, but we will discuss using the Azure Portal. For now we are creating an empty set for the Helm deployment to work. We will add the rewrite rule after deploying Helm.

  1. Navigate to the Application Gateway in the Azure Portal
  2. Once in the Application Gateway, find the "Rewrites" blade in the left-hand navigation menu.
  3. Click the "+ Rewrite set" button at the top of the main page section to add a new rewrite set
  4. On the "Update rewrite set" page in the "Name and Association" tab set the `Name` field to the same value specified in the `appgw.ingress.kubernetes.io/rewrite-rule-set` ingress annotation
  5. Click Next
  6. Click Create

### Helm

```shell
helm upgrade bitwarden bitwarden/self-host --install --namespace bitwarden --values my-values.yaml
```

### Update Azure Application Gateway Rewrite Set

Application Gateway ingress deployments have one more required step for Bitwarden to function correctly. If you are using another ingress controller, you may skip to the next section.

We will need to finish the rewrite set on the Application Gateway we created earlier.

  1. Reopen the rewrite set you created earlier.
  2. On the "Update rewrite set" page in the "Name and Association" tab, select all routing paths that begin with pr-bitwarden-self-host-ingress... , deselect any that do not begin with that prefix, and then select Next.
  3. On the "Rewrite rule configuration" tab, click the "Add rewrite rule" button.
  4. Enter a name for the rule. This can be anything that helps you with organization. Something similar to "bitwarden-rewrite" will work.
  5. The rule sequence value does not matter for this purpose.
  6. Add a condition and set the following values:
     - Type of variable to check: Server variable
     - Server variable: uri_path
     - Case-sensitive: No
     - Operator: equal (=)
     - Pattern to match: `^/(api|attachments|icons|notifications|events)/(.*)$`
     - Click OK

     > **Note**: This pattern matches paths for services that need the first path segment removed before routing to the backend. It explicitly targets `/api/*`, `/attachments/*`, `/icons/*`, `/notifications/*`, and `/events/*` paths, which are rewritten to remove the first segment (e.g., `/api/accounts` → `/accounts`). Admin, Identity, and SSO paths are not matched and will pass through unchanged.
  7. Add an action and set the following values:
     - Rewrite type: URL
     - Action type: Set
     - Components: URL path
     - URL path value: `/{var_uri_path_2}`
     - Re-evalueate path map: Unchecked
     - Click OK
  8. Click "Update" at the bottom of the screen.

### Pointing your DNS

#### Nginx Deployments

You can find the public IP to point your DNS record at by running:

```shell
kubectl get ingress -n bitwarden

```

#### Application Gateway Deployments

The public IP will be found on the Overview tab of the Application Gateway service in the Azure Portal.

#### AWS ALB Deployments

Find the ALB address to point your DNS record at by running:

```shell
kubectl get ingress -n bitwarden
```

Create a CNAME record for your domain pointing at the `ADDRESS` shown (the ALB DNS name).
Once DNS resolves, browse to `https://REPLACEME.com` — HTTP requests are redirected to HTTPS automatically.

## Example Deployment on OpenShift

This section will walk through an example of hosting Bitwarden on OpenShift. Note that there are many different permutations of how you can host Bitwarden on this platform. We will provide some basic pointers.

### Create project in OpenShift

Run the following shell commands to create a project in OpenShift.

```shell
oc new-project bitwarden
oc project bitwarden
```

### Setup ingress

> **Note:** Ingress is supported but is no longer the recommended default for this chart. This OpenShift example uses Routes (not Ingress), so it is unaffected; the explicit `general.ingress.enabled: false` step below is now the default as of chart 2.0.0. For an alternative based on Gateway API, see the [Gateway API](#gateway-api) section.

We will use OpenShift Routes for our ingress in this example. Alternatively, ingress operators could be used.

#### Disable default ingress

In your `my-values.yaml`, disable the default ingress. As of chart 2.0.0 this is the default, but the explicit setting is shown for clarity.

```yaml
general:
  domain: "replaceme.com"
  ingress:
    enabled: false
```

You can ignore the rest of the ingress section.

#### Add raw manifests for routes

Update the `rawManifests` section in `my-values.yaml` to include OpenShift Route manifests.

```yaml
rawManifests:
  preInstall: []
  postInstall:
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-web
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/"
      to:
        kind: Service
        name: bitwarden-self-host-web
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-api
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/api/"
      to:
        kind: Service
        name: bitwarden-self-host-api
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-attachments
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/attachments/"
      to:
        kind: Service
        name: bitwarden-self-host-attachments
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-icons
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/icons/"
      to:
        kind: Service
        name: bitwarden-self-host-icons
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-notifications
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/notifications/"
      to:
        kind: Service
        name: bitwarden-self-host-notifications
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-events
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/events/"
      to:
        kind: Service
        name: bitwarden-self-host-events
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-scim
      namespace: bitwarden
      annotations:
        haproxy.router.openshift.io/rewrite-target: /
    spec:
      host: bitwarden.apps-crc.testing
      path: "/scim/"
      to:
        kind: Service
        name: bitwarden-self-host-scim
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-sso
      namespace: bitwarden
      annotations:
        # Rewrite will not work with sso
    spec:
      host: bitwarden.apps-crc.testing
      path: "/sso/"
      to:
        kind: Service
        name: bitwarden-self-host-sso
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-identity
      namespace: bitwarden
      annotations:
        # Rewrite will not work with identity
    spec:
      host: bitwarden.apps-crc.testing
      path: "/identity/"
      to:
        kind: Service
        name: bitwarden-self-host-identity
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
  - kind: Route
    apiVersion: route.openshift.io/v1
    metadata:
      name: bitwarden-self-host-admin
      namespace: bitwarden
      annotations:
        # Rewrite will not work with admin
    spec:
      host: bitwarden.apps-crc.testing
      path: "/admin"
      to:
        kind: Service
        name: bitwarden-self-host-admin
        weight: 100
      port:
        targetPort: 5000
      tls:
        termination: edge
        insecureEdgeTerminationPolicy: Redirect
        destinationCACertificate: ''
```

Note that in this example we are setting `destinationCACertificate` to an empty string. This will use the default certificate setup in OpenShift. Alternatively, specify a certificate name here, or you can use Let's Encrypt by following this guide: [Secure Red Had OpenShift routs with Let's Encrypt](https://developer.ibm.com/tutorials/secure-red-hat-openshift-routes-with-lets-encrypt/). If you do so, you will need to add `kubernetes.io/tls-acme: "true"` to the annotations for each route.

### Setup storage class

A shared storage class will be required. As stated earlier in the document, a ReadWriteMany-capable Storage Class will need to be set up. There are several options for this in OpenShift. One viable option is to use the [NFS Subdir External Provisioner](https://github.com/kubernetes-sigs/nfs-subdir-external-provisioner/blob/master/charts/nfs-subdir-external-provisioner/README.md).

### Setting secrets

Using a secrets provider [HashiCorp Vault](https://developer.hashicorp.com/vault/docs/platform/k8s/csi/installation#installation-on-openshift) is valid, but we will focus on using the `oc` command to deploy our secrets. The process is similar to using `kubectl` detailed earlier.

```shell
oc create secret generic custom-secret -n bitwarden \
    --from-literal=globalSettings__installation__id="REPLACE" \
    --from-literal=globalSettings__installation__key="REPLACE" \
    --from-literal=globalSettings__mail__smtp__username="REPLACE" \
    --from-literal=globalSettings__mail__smtp__password="REPLACE" \
    --from-literal=globalSettings__yubico__clientId="REPLACE" \
    --from-literal=globalSettings__yubico__key="REPLACE" \
    --from-literal=globalSettings__hibpApiKey="REPLACE" \
    --from-literal=SA_PASSWORD="REPLACE" # If using SQL pod
    # --from-literal=globalSettings__sqlServer__connectionString="REPLACE" # If using your own SQL server
```

### Set a security context

Bitwarden's containers can run under OpenShift's default `restricted-v2` SCC once you set a `securityContext` that drops all Linux capabilities and disables privilege escalation.

```yaml
component:
  # The Admin component
  admin:
    securityContext:
      runAsNonRoot: true
      allowPrivilegeEscalation: false
      capabilities:
        drop: ["ALL"]
      seccompProfile:
        type: RuntimeDefault
```

Apply the same block under each `component.<name>`, and under `jobs.securityContext` for the pre- and post-install hook jobs. `jobs.podSecurityContext` is pod-level and only takes `runAsNonRoot` and `seccompProfile` from it; `capabilities` and `allowPrivilegeEscalation` are container-only fields. Don't apply it to `database`: the bundled MSSQL pod can't start under a restricted context (see [Exceptions](#exceptions) below).

Set `runAsUser` depending on the platform:

- **OpenShift:** leave it unset. `restricted-v2` needs a UID from the project's allocated range (annotation `openshift.io/sa.scc.uid-range` in `oc get project <project> -o yaml`), and OpenShift assigns one automatically. A hardcoded UID outside that range needs the `nonroot-v2` SCC. It isn't granted to any user or service account by default, so the pod is rejected (`ALLOWED BY: <none>`); only `cluster-admin` can create it.
- **Kubernetes:** set it (for example `65534`) next to `runAsNonRoot` when the cluster enforces the `restricted` Pod Security Standard.

If you choose to set `readOnlyRootFilesystem: true`, the .NET containers need a writable `/tmp`. Mount it as an `emptyDir` following the [Extra Volumes](#extra-volumes) section.

#### Exceptions

The bundled MSSQL image crashloops under a restricted context with `sqlservr: Operation not permitted`. For a fully rootless install, set `database.enabled: false` and bring your own database (see [Connect to an External MSSQL Database](https://bitwarden.com/help/external-db/)).

The bundled RabbitMQ broker (`rabbitmq.enabled`) is the one component that ships a security context by default. It runs as UID and GID 999 with a matching `fsGroup`, drops all capabilities, and disables privilege escalation. On OpenShift, that fixed UID is rejected under `restricted-v2` (see above). Remove the three IDs so that OpenShift assigns them from the project's range, and keep the rest:

```yaml
rabbitmq:
  podSecurityContext:
    runAsUser: null
    runAsGroup: null
    fsGroup: null
```

#### Custom SCC

For clusters that enforce their own SCC requirements, assign a dedicated service account to any component instead of relying on the default `restricted-v2` SCC:

```shell
oc create sa bitwarden-sa
oc adm policy add-scc-to-user <your-scc> -z bitwarden-sa
```

Then set the matching `podServiceAccount` key(s) to the name of that service account:

- component.admin.podServiceAccount
- component.api.podServiceAccount
- component.attachments.podServiceAccount
- component.events.podServiceAccount
- component.icons.podServiceAccount
- component.identity.podServiceAccount
- component.notifications.podServiceAccount
- component.scim.podServiceAccount
- component.sso.podServiceAccount
- component.web.podServiceAccount
- database.podServiceAccount
- rabbitmq.podServiceAccount (if `rabbitmq.enabled` is true)

__*NOTE: You can create your own SCC to fine-tune the security of these pods. [Managing SCCs in OpenShift](https://cloud.redhat.com/blog/managing-sccs-in-openshift) describes the out-of-the-box SCCs and how to create your own if desired.*__

### Update other settings

Update the other settings in `my-values.yaml` based on your environment. Follow the instructions earlier in this document for required settings to update.

### Deploy via Helm

```shell
helm upgrade bitwarden bitwarden/self-host --install --namespace bitwarden --values my-values.yaml
```

## Example Deployment on AWS EKS

This section will walk through an example of hosting Bitwarden on AWS EKS. This is just one possible way to deploy the chart as there are many ways of handling persistent storage, secrets, and ingress.

### Create the namespace

Follow the instructions above for creating the namespace.

### Setup Nginx ingress

This example uses Nginx, but Traefik could also be used here. 
AWS Load Balancer Controller v2.14+ is supported using rewrites with the `alb.ingress.kubernetes.io/transforms.<serviceName>` annotation, see [Setup AWS ALB ingress](#setup-aws-alb-ingress) below.

#### Install the Nginx Ingress Controller

The ingress controller will set up an AWS Network Load Balancer. Below, we define certain annotations that you should consider setting on the ingress controller service. The specific settings will be dependent on your environment. In this example, we are setting the SSL certificate on the load balancer instead of using Let's Encrypt. These annotations specify the certificate provided by AWS Certificate Manager using the certificate's ARN in the `aws-load-balancer-ssl-cert` annotation.

- service.beta.kubernetes.io/aws-load-balancer-backend-protocol: "ssl"
- service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled: "true"
- service.beta.kubernetes.io/aws-load-balancer-type: "external"
- service.beta.kubernetes.io/aws-load-balancer-nlb-target-type: "instance"
- service.beta.kubernetes.io/aws-load-balancer-scheme: "internet-facing"
- service.beta.kubernetes.io/aws-load-balancer-ssl-cert: "arn:aws:acm:REPLACEME:REPLACEME:certificate/REPLACEME" # ARN for the certificate
- service.beta.kubernetes.io/aws-load-balancer-ssl-ports: "443"

You will also want to set the `spec.externalTrafficPolicy` property to "Local" on the service. The following script will install the controller with these settings:

```shell
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
helm upgrade -i ingress-nginx ingress-nginx/ingress-nginx \
  --namespace kube-system \
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-backend-protocol'="ssl" \
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-cross-zone-load-balancing-enabled'="true" \
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-type'="external" \
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-nlb-target-type'="instance" \
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-scheme'="internet-facing" \
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-ssl-cert'="arn:aws:acm:REPLACEME:REPLACEME:certificate/REPLACEME" \ #Replace with the ARN for your certificate
  --set-string controller.service.annotations.'service\.beta\.kubernetes\.io/aws-load-balancer-ssl-ports'="443" \
  --set controller.service.externalTrafficPolicy=Local
```

#### Update the ingress section in my-values.yaml

> **Note:** Ingress is supported but is no longer the recommended default for this chart. The ingress-nginx controller used in this example was **retired by the upstream Kubernetes project in March 2026** and no longer receives updates or security patches — new deployments should use **Gateway API** (see the [Gateway API](#gateway-api) section) or another maintained controller. The example below is preserved as a reference for users mid-migration. As of chart 2.0.0, `general.ingress.enabled` defaults to `false`; set it explicitly to `true` to keep using Ingress.

The following settings will create an Nginx ingress. These settings are specific to the Nginx ingress controller annotations we detailed earlier.

```yaml
general:
  domain: "REPLACEME.com"
  ingress:
    enabled: true
    className: "nginx"
     ## - Annotations to add to the Ingress resource
    annotations:
      nginx.ingress.kubernetes.io/ssl-redirect: "true"
      nginx.ingress.kubernetes.io/use-regex: "true"
      nginx.ingress.kubernetes.io/rewrite-target: /$1
    ## - Labels to add to the Ingress resource
    labels: {}
    # Certificate options
    tls:
      # TLS certificate secret name
      name: # Handled via the NLB defined in the ingress controller
      # Cluster cert issuer (ex. Let's Encrypt) name if one exists
      clusterIssuer:
    paths:
      web:
        path: /(.*)
        pathType: ImplementationSpecific
      attachments:
        path: /attachments/(.*)
        pathType: ImplementationSpecific
      api:
        path: /api/(.*)
        pathType: ImplementationSpecific
      icons:
        path: /icons/(.*)
        pathType: ImplementationSpecific
      notifications:
        path: /notifications/(.*)
        pathType: ImplementationSpecific
      events:
        path: /events/(.*)
        pathType: ImplementationSpecific
      scim:
        path: /scim/(.*)
        pathType: ImplementationSpecific
      sso:
        path: /(sso/.*)
        pathType: ImplementationSpecific
      identity:
        path: /(identity/.*)
        pathType: ImplementationSpecific
      admin:
        path: /(admin/?.*)
        pathType: ImplementationSpecific
```

### Setup AWS ALB ingress

#### Install the AWS Load Balancer Controller

Follow the [AWS Load Balancer Controller installation guide](https://kubernetes-sigs.github.io/aws-load-balancer-controller/latest/deploy/installation/).
A few requirements specific to this setup:

- Use controller **v2.14 or newer** — the `transforms` (URL rewrite) annotation is ignored by
  older versions, so prefix-stripped routes such as `/api` would return `404`.
- Tag the public subnets the internet-facing ALB should use with
  `kubernetes.io/role/elb=1` (see
  [subnet discovery](https://kubernetes-sigs.github.io/aws-load-balancer-controller/latest/deploy/subnet_discovery/)).
- Create (or import) an **AWS Certificate Manager certificate** for your domain in the ALB's
  region. It must be `ISSUED`; you will reference its ARN below. Bitwarden requires HTTPS, so
  this is not optional.

#### Update the ingress section in my-values.yaml

The following settings create an internet-facing ALB that terminates TLS with your ACM
certificate, redirects HTTP to HTTPS, and uses `transforms` to strip path prefixes for the
services that serve from root. Replace `REPLACEME.com` and the `certificate-arn` value.

```yaml
general:
  domain: "REPLACEME.com"

  ingress:
    enabled: true
    # Route through the AWS Load Balancer Controller.
    className: "alb"

    annotations:
      # Public ALB, routing straight to pod IPs (no NodePort needed).
      alb.ingress.kubernetes.io/scheme: "internet-facing"
      alb.ingress.kubernetes.io/target-type: "ip"
      # HTTPS is required by Bitwarden (the server advertises https:// service URLs and the
      # web vault needs a secure context for Web Crypto). HTTP:80 is kept only to redirect to 443.
      alb.ingress.kubernetes.io/listen-ports: '[{"HTTP": 80}, {"HTTPS": 443}]'
      alb.ingress.kubernetes.io/ssl-redirect: "443"
      # ARN of your ACM certificate (must be ISSUED, in the ALB's region).
      alb.ingress.kubernetes.io/certificate-arn: "arn:aws:acm:REPLACEME:REPLACEME:certificate/REPLACEME"

      # Health checks: all Bitwarden .NET services expose /alive on port 5000 (returns 200);
      # the web (static) service does not, so accept 404 too. traffic-port (5000) is the default.
      alb.ingress.kubernetes.io/healthcheck-path: "/alive"
      alb.ingress.kubernetes.io/success-codes: "200-404"

      # URL rewrites — strip the path prefix before forwarding, for services whose backend
      # serves from root (this replaces the Nginx rewrite-target). The annotation suffix must
      # equal the backend serviceName (release name + "self-host" + component). Services that
      # keep their prefix (sso, identity, admin, web) get NO transform.
      alb.ingress.kubernetes.io/transforms.bitwarden-self-host-api: >
        [{"type":"url-rewrite","urlRewriteConfig":{"rewrites":[{"regex":"^/api/(.+)$","replace":"/$1"}]}}]
      alb.ingress.kubernetes.io/transforms.bitwarden-self-host-icons: >
        [{"type":"url-rewrite","urlRewriteConfig":{"rewrites":[{"regex":"^/icons/(.+)$","replace":"/$1"}]}}]
      alb.ingress.kubernetes.io/transforms.bitwarden-self-host-notifications: >
        [{"type":"url-rewrite","urlRewriteConfig":{"rewrites":[{"regex":"^/notifications/(.+)$","replace":"/$1"}]}}]
      alb.ingress.kubernetes.io/transforms.bitwarden-self-host-events: >
        [{"type":"url-rewrite","urlRewriteConfig":{"rewrites":[{"regex":"^/events/(.+)$","replace":"/$1"}]}}]
      alb.ingress.kubernetes.io/transforms.bitwarden-self-host-attachments: >
        [{"type":"url-rewrite","urlRewriteConfig":{"rewrites":[{"regex":"^/attachments/(.+)$","replace":"/$1"}]}}]

    tls:
      # TLS is terminated at the ALB via the certificate-arn above, so no in-cluster
      # secret / cluster issuer is needed.
      name: ""
      clusterIssuer: ""

    # Override the chart's Nginx-style regex paths with ALB-compatible prefix paths.
    # ALB path patterns are NOT regex (only `*`/`?` wildcards); `pathType: Prefix` lets the
    # controller generate `/x` + `/x/*` patterns and order them longest-prefix-first, so the
    # `/` (web) catch-all is evaluated last even though it is listed first.
    paths:
      web:
        path: /
        pathType: Prefix
      attachments:
        path: /attachments
        pathType: Prefix
      api:
        path: /api
        pathType: Prefix
      icons:
        path: /icons
        pathType: Prefix
      notifications:
        path: /notifications
        pathType: Prefix
      events:
        path: /events
        pathType: Prefix
      sso:
        path: /sso
        pathType: Prefix
      identity:
        path: /identity
        pathType: Prefix
      admin:
        path: /admin
        pathType: Prefix
```

> The `transforms.<serviceName>` suffix and the `backend.service.name` are formed from your
> Helm release name. The examples above assume a release named `bitwarden` (services
> `bitwarden-self-host-api`, etc.). If you install under a different release name, adjust the
> suffixes to match. If you enable SCIM (`component.scim.enabled: true`), add a `scim` path
> (`path: /scim`, `pathType: Prefix`) and a matching `transforms.<release>-self-host-scim`
> rewrite.

If you are migrating from the Nginx example above, the settings map across as follows:

| Nginx | AWS ALB |
|---|---|
| `nginx.ingress.kubernetes.io/ssl-redirect: "true"` | `alb.ingress.kubernetes.io/ssl-redirect: "443"` + HTTPS in `listen-ports` |
| `nginx.ingress.kubernetes.io/use-regex: "true"` | Not needed — use `pathType: Prefix` (ALB patterns are wildcard `*`/`?`, not regex) |
| `nginx.ingress.kubernetes.io/rewrite-target: /$1` | Per-service `alb.ingress.kubernetes.io/transforms.<serviceName>` URL rewrite |
| TLS via the NLB / `tls.clusterIssuer` (Let's Encrypt) | ACM certificate on the ALB via `alb.ingress.kubernetes.io/certificate-arn` |
| Paths `/(.*)`, `/api/(.*)`, … with `pathType: ImplementationSpecific` | Plain prefixes `/`, `/api`, … with `pathType: Prefix` |
| Controller creates an AWS **NLB** | Controller creates an AWS **ALB** |

A few things worth keeping in mind:

- **Only the sub-path services that serve from root get a rewrite** — `api`, `icons`,
  `notifications`, `events`, and `attachments`. `sso`, `identity`, `admin`, and `web` keep
  their prefix, so they get no `transforms` annotation.
- **Use `pathType: Prefix`** rather than the chart's default regex paths. The controller
  orders rules longest-prefix-first, so the `/` (web) catch-all is evaluated last and does
  not shadow the more specific routes.
- **HTTPS is required.** The Bitwarden server advertises `https://` service URLs, and the web
  vault's Web Crypto API only works in a secure context. An HTTP-only ALB will leave the UI
  spinning — always configure the HTTPS listener with an ACM certificate.

You can confirm the rendered ingress before deploying:

```shell
helm template bitwarden bitwarden/self-host -f my-values.yaml \
  | sed -n '/kind: Ingress/,/^---/p'
```

Expect `ingressClassName: alb`, the plain prefix paths, and `transforms.*` annotations whose
suffixes match the rendered `backend.service.name` values.

### Setup EFS storage class

To use EFS persistent storage, you will need to set up the Amazon EFS CSI driver. To do so, please follow the [Amazon EFS CSI driver](https://docs.aws.amazon.com/eks/latest/userguide/efs-csi.html) documentation. After the driver has been set up, you will need to create a storage class. The exact settings on the storage class will be different for every cluster, but an example is provided below.

```shell
file_system_id="REPLACE ME"

cat << EOF | kubectl apply -n bitwarden -f -
kind: StorageClass
apiVersion: storage.k8s.io/v1
metadata:
  name: shared-storage
provisioner: efs.csi.aws.com
parameters:
  provisioningMode: efs-ap
  fileSystemId: $file_system_id
  directoryPerms: "777" # Change for your use case
  uid: "2000" # Change for your use case
  gid: "2000" # Change for your use case
  basePath: "/dyn1"
  subPathPattern: "\${.PVC.name}"
  ensureUniqueDirectory: "false"
  reuseAccessPoint: "false"
mountOptions:
  - iam
  - tls
EOF
```

Alternatively, you can create the storage provider via the `rawManifets.preInstall` section of `my-values.yaml`.

Review the [CSI Driver for Amazon EFS GitHub](https://github.com/kubernetes-sigs/aws-efs-csi-driver) page for further information on these settings. After the storage class has been created, set the storage class name in `my-values.yaml`:

```yaml
sharedStorageClassName: shared-storage
```

### Setting secrets using AWS Secrets Manager

We have detailed several secret provider options. For this example, we will use AWS Secrets Manager.

First, create a secret in AWS Secrets Manager. You will want to create a secret with keys similar to those below. If you use different key names, make sure to update those in the secret provider class we create later.

- installationid
- installationkey
- smtpusername
- smtppassword
- yubicoclientid
- yubicokey
- sapassowrd __*OR*__ dbconnectionstring if using external SQL

Follow [Use AWS Secrets Manager secrets in Amazon Elastic Kubernetes Services](https://docs.aws.amazon.com/secretsmanager/latest/userguide/integrating_csi_driver.html) to set up the driver and permissions. When creating the IAM permissions policy, one similar to the one below will suffice. Replace the "Resource" value with the ARN of your secret in Resource manager.

```json
{
   "Version": "2012-10-17",
   "Statement": {
     "Effect": "Allow",
     "Action": [
       "secretsmanager:DescribeSecret",
       "secretsmanager:GetSecretValue"
     ],
     "Resource": "arn:aws:secretsmanager:REPLACEME:REPLACEME:secret:REPLACEME"
   }
}
```

Create a service account, and give it access to your secret using the policy you created:

```shell
CLUSTER_NAME=replace_me
ACCOUNT_ID=111111111111 # replace with your AWS account ID
ROLE_NAME=replaceme # name of the role that will be created in IAM
POLICY_NAME=replaceme # the name of the policy you created earlier
eksctl create iamserviceaccount \
  --cluster=$CLUSTER_NAME \
  --namespace=bitwarden \
  --name=bitwarden-sa \
  --role-name $ROLE_NAME \
  --attach-policy-arn=arn:aws:iam::$ACCOUNT_ID:policy/$POLICY_NAME \
  --approve
```

Next, create the secret provider class. The example below demonstrates how to do so. Make sure to update the `region` and `objectName` before deploying. If you used different keys when creating the secret in Secrets Manager, you will want to update the paths for the secrets as well.

```shell
cat <<EOF | kubectl apply -n bitwarden -f -
apiVersion: secrets-store.csi.x-k8s.io/v1
kind: SecretProviderClass
metadata:
  name: bitwarden-secrets-manager-csi
  labels:
    app.kubernetes.io/component: secrets
  annotations:
spec:
  provider: aws
  parameters:
    region: REPLACEME
    objects: |
      - objectName: "REPLACEME"
        objectType: "secretsmanager"
        objectVersionLabel: "AWSCURRENT"
        jmesPath:
          - path: installationid
            objectAlias: installationid
          - path: installationkey
            objectAlias: installationkey
          - path: smtpusername
            objectAlias: smtpusername
          - path: smtppassword
            objectAlias: smtppassword
          - path: yubicoclientid
            objectAlias: yubicoclientid
          - path: yubicokey
            objectAlias: yubicokey
          - path: hibpapikey
            objectAlias: hibpapikey
          - path: sapassword #-OR- dbconnectionstring if external SQL
            objectAlias: sapassword #-OR- dbconnectionstring if external SQL
  secretObjects:
  - secretName: "bitwarden-secret"
    type: Opaque
    data:
    - objectName: installationid
      key: globalSettings__installation__id
    - objectName: installationkey
      key: globalSettings__installation__key
    - objectName: smtpusername
      key: globalSettings__mail__smtp__username
    - objectName: smtppassword
      key: globalSettings__mail__smtp__password
    - objectName: yubicoclientid
      key: globalSettings__yubico__clientId
    - objectName: yubicokey
      key: globalSettings__yubico__key
    - objectName: hibpapikey
      key: globalSettings__hibpApiKey
    - objectName: sapassword #-OR- dbconnectionstring if external SQL
      key: SA_PASSWORD #-OR- globalSettings__sqlServer__connectionString if external SQL
EOF
```

Alternatively, you can create the secrets provider via the `rawManifets.preInstall` section of `my-values.yaml`.

We now need to tell all of our pods to use the service account we created so that they can access the secrets. Update the `serviceAccount` section in `my-values.yaml`, and set the name of the service account created via `eksctl`. Note that we set `deployRolesOnly` to `true` since we created the service account outside of our chart. The roles referenced grant the service account the ability to create secrets and get pod information inside the `bitwarden` namespace. We used `eksctl` to create the account instead of the Helm chart since we needed to grant IAM permissions for Secrets Manager access to the service account prior to deployment. The settings below tell the chart to create and assign the roles to that service account we already created.

```yaml
#
# Configure service account for pre-install and post-install hooks
#
serviceAccount:
  name: bitwarden-sa
  # Certain instances will prequire the creation of a pre-deployed service account. For instance, AWS IAM enabled service accounts need to be created outside
  # of the chart to allow for setting of permissions on other AWS services like Secrets Manager
  deployRolesOnly: true
```

As the commented code above states, this only assigns the service account for the pre-install and post-install hooks. Our running pods will also need access to secrets. Update `my-values.yaml` to use this same service account. Set the following keys to the name of the service account created:

- component.admin.podServiceAccount
- component.api.podServiceAccount
- component.attachments.podServiceAccount
- component.events.podServiceAccount
- component.icons.podServiceAccount
- component.identity.podServiceAccount
- component.notifications.podServiceAccount
- component.scim.podServiceAccount
- component.sso.podServiceAccount
- component.web.podServiceAccount
- database.podServiceAccount
- rabbitmq.podServiceAccount (if `rabbitmq.enabled` is true)

See the example below:

```yaml
component:
  # The Admin component
  admin:
    # Additional deployment labels
    labels: {}
    # Image repository, tag, and pull policy
    image:
      repository: ghcr.io/bitwarden/admin
      tag: ""
    resources:
      requests:
        memory: "64Mi"
        cpu: "50m"
      limits:
        memory: "128Mi"
        cpu: "100m"
    securityContext:
    podSecurityContext:
    podServiceAccount: bitwarden-sa
```

Note that you could use a separate service account created via `eksctl` for the running pods. However, it will need the same IAM access policy assigned to it to access our secret in Secrets Manager. We have kept it simple and set the pods' and hooks' service accounts to the same account.

Finally, set the secrets section in `my-values.yaml` with the information from our secret provider class we created.

```yaml
secrets:
  secretName: bitwarden-secret
  secretProviderClass: bitwarden-secrets-manager-csi
```

### Update other AWS settings

Update the other settings in `my-values.yaml` based on your environment. Follow the instructions earlier in this document for required settings to update.

### Deploy to AWS via Helm

```shell
helm upgrade bitwarden bitwarden/self-host --install --namespace bitwarden --values my-values.yaml
```

## Database Pod Backup and Restore

Please see the ["examples" README](../../examples/README.md) for information on how you might setup database backups for the provided SQL pod.
