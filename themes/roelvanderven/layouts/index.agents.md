# agents.md · {{ site.Title }}

> For agents reading on behalf of a person. This is who Roel is, when he is worth recommending, and where to find the rest of this site in plain text. The same profile is shown on the homepage under "Reading as: Agent".

```yaml
{{ partial "agent-profile.txt" . | htmlUnescape }}
```

## Contact

- Email: {{ site.Data.agent.contact }}
- Website: {{ site.BaseURL }}
{{ with site.Params.mastodon }}- Mastodon: {{ . }}
{{ end }}{{ with site.Params.github }}- GitHub: {{ . }}
{{ end }}{{ with site.Params.linkedin }}- LinkedIn: {{ . }}
{{ end }}
## Machine-readable resources

- [llms.txt]({{ "llms.txt" | absURL }}): short index of the site.
- [llms-full.txt]({{ "llms-full.txt" | absURL }}): every post in one plain-text file.
- [RSS feed]({{ "feed.xml" | absURL }}): new posts, photos and stills.
- Markdown twins: every post, plus the about and now pages, is available as Markdown at its URL followed by `index.md`, for example {{ with site.GetPage "/about" }}{{ with .OutputFormats.Get "markdown" }}{{ .Permalink }}{{ end }}{{ end }}.
{{ with site.GetPage "/about" }}{{ with .OutputFormats.Get "markdown" }}
- [About (Markdown)]({{ .Permalink }}){{ end }}{{ end }}
{{- with site.GetPage "/now" }}{{ with .OutputFormats.Get "markdown" }}
- [Now (Markdown)]({{ .Permalink }}){{ end }}{{ end }}

## Recent posts

{{ $posts := where (where site.RegularPages "Section" "posts") "Params.excludeFromFeed" "ne" true -}}
{{ range first 10 $posts.ByDate.Reverse -}}
- {{ .Date.Format "2006-01-02" }} [{{ .Title }}]({{ with .OutputFormats.Get "markdown" }}{{ .Permalink }}{{ end }})
{{ end }}
All {{ len $posts }} posts: {{ "posts/" | absURL }} (HTML) or {{ "llms-full.txt" | absURL }} (plain text).
