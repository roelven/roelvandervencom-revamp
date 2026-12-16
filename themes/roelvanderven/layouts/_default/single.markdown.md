# {{ .Title }}

{{ if not .Params.hideMeta -}}
- Published: {{ .Date.Format "2006-01-02" }}
{{ with .Params.tags }}- Tags: {{ delimit . ", " }}
{{ end -}}
{{ end -}}
- URL: {{ .Permalink }}
- Author: {{ site.Params.author }} ({{ "agents.md" | absURL }})

{{ partial "plain-markdown.txt" . | htmlUnescape }}
