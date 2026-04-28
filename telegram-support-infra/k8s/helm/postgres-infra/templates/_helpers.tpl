{{- define "postgres-infra.name" -}}
{{- .Values.nameOverride | default "postgres" -}}
{{- end -}}

{{- define "postgres-infra.labels" -}}
app: {{ include "postgres-infra.name" . }}
app.kubernetes.io/name: {{ include "postgres-infra.name" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
