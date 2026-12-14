{{- define "bitwarden.coreVersionDefault" -}}
{{- "2026.11.3" -}}
{{- end -}}
{{- define "bitwarden.webVersionDefault" -}}
{{- "2026.11.3" -}}
{{- end -}}

{{/*
Expand the name of the chart.
*/}}
{{- define "bitwarden.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "bitwarden.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "bitwarden.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
The name of the service account to use
*/}}
{{- define "bitwarden.serviceAccountName" -}}
{{- default (include "bitwarden.fullname" .) .Values.serviceAccount.name -}}
{{- end -}}

{{/*
Generate basic labels
*/}}
{{- define "bitwarden.labels" -}}
app.kubernetes.io/name: {{ template "bitwarden.name" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/instance: {{ .Release.Name }}
helm.sh/chart: {{ template "bitwarden.chart" . }}
{{- if .Values.general.labels }}
{{ toYaml .Values.general.labels }}
{{- end -}}
{{- end -}}

{{/*
Generate common pod labels
*/}}
{{- define "bitwarden.podLabels" -}}
{{ include "bitwarden.labels" . }}
{{- if .Values.general.podLabels }}
{{ toYaml .Values.general.podLabels }}
{{- end -}}
{{- end -}}

{{/*
Generate basic annotations
*/}}
{{- define "bitwarden.annotations" -}}
{{- if .Values.general.annotations }}
{{ toYaml .Values.general.annotations }}
{{- end -}}
{{- end -}}

{{/*
Generate common pod annotations
*/}}
{{- define "bitwarden.podAnnotations" -}}
{{ include "bitwarden.annotations" . }}
{{- if .Values.general.podAnnotations }}
{{ toYaml .Values.general.podAnnotations }}
{{- end -}}
{{- end -}}

{{/*
Generate basic labels
*/}}
{{- define "bitwarden.rawPostInstallAnnotations" -}}
"helm.sh/hook": post-install,post-upgrade
"helm.sh/hook-weight": "9"
{{- end -}}

{{/*
Generate basic labels
*/}}
{{- define "bitwarden.rawPreInstallAnnotations" -}}
"helm.sh/hook": pre-install,pre-upgrade
"helm.sh/hook-weight": "0"
{{- end -}}


{{/*
Name of Web components
*/}}
{{- define "bitwarden.web" -}}
{{ template "bitwarden.fullname" . }}-web
{{- end -}}

{{/*
Name of Admin components
*/}}
{{- define "bitwarden.admin" -}}
{{ template "bitwarden.fullname" . }}-admin
{{- end -}}

{{/*
Name of API components
*/}}
{{- define "bitwarden.api" -}}
{{ template "bitwarden.fullname" . }}-api
{{- end -}}

{{/*
Name of Attachments components
*/}}
{{- define "bitwarden.attachments" -}}
{{ template "bitwarden.fullname" . }}-attachments
{{- end -}}

{{/*
Name of Events components
*/}}
{{- define "bitwarden.events" -}}
{{ template "bitwarden.fullname" . }}-events
{{- end -}}

{{/*
Name of Icons components
*/}}
{{- define "bitwarden.icons" -}}
{{ template "bitwarden.fullname" . }}-icons
{{- end -}}

{{/*
Name of Identity components
*/}}
{{- define "bitwarden.identity" -}}
{{ template "bitwarden.fullname" . }}-identity
{{- end -}}


{{/*
Name of Notifications components
*/}}
{{- define "bitwarden.notifications" -}}
{{ template "bitwarden.fullname" . }}-notifications
{{- end -}}

{{/*
Name of SSO components
*/}}
{{- define "bitwarden.sso" -}}
{{ template "bitwarden.fullname" . }}-sso
{{- end -}}


{{/*
Name of Webhook components
*/}}
{{- define "bitwarden.webhook" -}}
{{ template "bitwarden.fullname" . }}-webhook
{{- end -}}


{{/*
Name of MSSQL components
*/}}
{{- define "bitwarden.mssql" -}}
{{ template "bitwarden.fullname" . }}-mssql
{{- end -}}


{{/*
Name of Dataprotection volume
*/}}
{{- define "bitwarden.dataprotection" -}}
{{ template "bitwarden.fullname" . }}-dataprotection
{{- end -}}

{{/*
Name of Licenses volume
*/}}
{{- define "bitwarden.licenses" -}}
{{ template "bitwarden.fullname" . }}-licenses
{{- end -}}

{{/*
Name of Logs volume
*/}}
{{- define "bitwarden.applogs" -}}
{{ template "bitwarden.fullname" . }}-applogs
{{- end -}}


{{/*
Name of MSSQL Backups volume
*/}}
{{- define "bitwarden.mssqlBackups" -}}
{{ template "bitwarden.fullname" . }}-mssqlbackups
{{- end -}}

{{/*
Name of MSSQL Data volume
*/}}
{{- define "bitwarden.mssqlData" -}}
{{ template "bitwarden.fullname" . }}-mssqldata
{{- end -}}

{{/*
Name of MSSQL Log volume
*/}}
{{- define "bitwarden.mssqlLog" -}}
{{ template "bitwarden.fullname" . }}-mssqllog
{{- end -}}

{{/*
Name of the Secret Provider Class
*/}}
{{- define "bitwarden.secretProviderClass" -}}
{{ template "bitwarden.fullname" . }}-secretproviderclass
{{- end -}}

{{/*
Name of Ingress components
*/}}
{{- define "bitwarden.ingress" -}}
{{ template "bitwarden.fullname" . }}-ingress
{{- end -}}

{{/*
Name of HTTPRoute components
*/}}
{{- define "bitwarden.httproute" -}}
{{ template "bitwarden.fullname" . }}-httproute
{{- end -}}

{{/*
Name of Feature Flag configMap
*/}}
{{- define "bitwarden.featureflags" -}}
{{ template "bitwarden.fullname" . }}-featureflags
{{- end -}}

{{/*
Name of SCIM components
*/}}
{{- define "bitwarden.scim" -}}
{{ template "bitwarden.fullname" . }}-scim
{{- end -}}

{{/*
Name of the keys secret
*/}}
{{- define "bitwarden.keyssecret" -}}
{{ template "bitwarden.fullname" . }}-secretkeys
{{- end -}}

{{/*
Name of the keys secret (generated or provided by the user)
*/}}
{{- define "bitwarden.keyssecretName" -}}
{{- if .Values.secrets.secretKeys.generate -}}
{{ template "bitwarden.keyssecret" . }}
{{- else -}}
{{ .Values.secrets.secretName }}
{{- end -}}
{{- end -}}

{{/*
Name of the secret holding the Redis distributed cache connection string.
Defaults to secrets.secretName when general.distributedCache.redis.secretName is empty.
*/}}
{{- define "bitwarden.distributedCacheSecretName" -}}
{{- default .Values.secrets.secretName .Values.general.distributedCache.redis.secretName -}}
{{- end -}}

{{/*
Fail render when a backend component is configured with replicas > 1
while general.distributedCache.redis.enabled is false. Multiple replicas
of api/identity/admin/sso/events/scim require Redis for session, token,
and rate-limit coordination.

Args (dict): name, replicas, redisEnabled
*/}}
{{- define "bitwarden.requireRedisForReplicas" -}}
{{- if and (gt (int .replicas) 1) (not .redisEnabled) -}}
{{- fail (printf "component.%s.replicas is %v but general.distributedCache.redis.enabled is false. Running more than one replica of api/identity/admin/sso/events/scim requires Redis distributed cache for session, token, and rate-limit coordination. Set general.distributedCache.redis.enabled=true and provide a connection string secret." .name .replicas) -}}
{{- end -}}
{{- end -}}

{{/*
Name of the identity cert secret (for volume mount and password)
*/}}
{{- define "bitwarden.identityCertSecretName" -}}
{{- if .Values.secrets.identityCertificate.generate -}}
{{ .Release.Name }}-identity-cert
{{- else -}}
{{ required "secrets.identityCertificate.secretName is required when generate is false. This secret should contain both identity.pfx and the certificate password." .Values.secrets.identityCertificate.secretName }}
{{- end -}}
{{- end -}}

{{/*
Name of RabbitMQ components
*/}}
{{- define "bitwarden.rabbitmq" -}}
{{ template "bitwarden.fullname" . }}-rabbitmq
{{- end -}}

{{/*
Name of the RabbitMQ data PVC
*/}}
{{- define "bitwarden.rabbitmqData" -}}
{{ template "bitwarden.fullname" . }}-rabbitmqdata
{{- end -}}

{{/*
Name of the secret holding the RabbitMQ credentials (supplied by the user, like SA_PASSWORD).
Defaults to secrets.secretName.
*/}}
{{- define "bitwarden.rabbitmqSecretName" -}}
{{- default .Values.secrets.secretName .Values.rabbitmq.credentials.secretName -}}
{{- end -}}

{{/*
RabbitMQ connection settings for a component container
*/}}
{{- define "bitwarden.rabbitmqEnv" -}}
{{- if .Values.rabbitmq.enabled }}
- name: globalSettings__eventLogging__rabbitMq__hostName
  value: {{ include "bitwarden.rabbitmq" . | quote }}
- name: globalSettings__eventLogging__rabbitMq__username
  valueFrom:
    secretKeyRef:
      name: {{ include "bitwarden.rabbitmqSecretName" . }}
      key: {{ .Values.rabbitmq.credentials.usernameKey | quote }}
- name: globalSettings__eventLogging__rabbitMq__password
  valueFrom:
    secretKeyRef:
      name: {{ include "bitwarden.rabbitmqSecretName" . }}
      key: {{ .Values.rabbitmq.credentials.passwordKey | quote }}
- name: globalSettings__eventLogging__rabbitMq__eventExchangeName
  value: "bitwarden-events"
- name: globalSettings__eventLogging__rabbitMq__integrationExchangeName
  value: "bitwarden-integrations"
{{- with .Values.rabbitmq.deadLetterTimeToLive }}
- name: globalSettings__eventLogging__rabbitMq__deadLetterTimeToLive
  value: {{ . | quote }}
{{- end }}
{{- end }}
{{- end -}}

{{/*
Init container that waits for RabbitMQ to accept connections

Args (dict): root, securityContext
*/}}
{{- define "bitwarden.rabbitmqWaitInitContainer" -}}
{{- if .root.Values.rabbitmq.enabled }}
- name: wait-for-rabbitmq
  image: "{{ .root.Values.supportComponents.kubectl.image.repository }}:{{ .root.Values.supportComponents.kubectl.image.tag }}"
  command:
    - "/bin/sh"
    - "-c"
  args:
    - 'until nc -z -w 2 {{ include "bitwarden.rabbitmq" .root }} 5672; do echo "Waiting for RabbitMQ"; sleep 2; done'
  {{- with .securityContext }}
  securityContext:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- end }}
{{- end -}}
