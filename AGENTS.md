# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Personal website for Roel van der Ven, built with Hugo (v0.154+). Static site with a custom theme (`themes/roelvanderven/`), self-hosted on a homelab via Docker + nginx, exposed through Cloudflare Tunnel.

## Commands

```bash
hugo server              # Dev server at http://localhost:1313
hugo --minify            # Production build to public/
./publish.sh             # Build + deploy to homelab via scp
```

Hugo is installed at `~/.local/bin/hugo`. This directory may not be in PATH by default — if `hugo` is not found, run `export PATH="$HOME/.local/bin:$PATH"` first.

## Content Types

Three content sections, each with distinct frontmatter and templates:

- **Posts** (`content/posts/`) — Blog articles. Frontmatter: `title`, `date`, `draft`, `tags`, `slug`, optional `excludeFromFeed`, `mastodon_url`.
- **Stills** (`content/stills/`) — Movie/TV screenshots. Frontmatter includes `screenshot_source`, `screenshot_link`, `image`. Supports multiple images in a single post.
- **Photos** (`content/photos/`) — Two subtypes controlled by `type` field:
  - `photography` — Roel's own photos. Uses `image`, `location`, `description`.
  - `cameo` — Photos of Roel from the web. Uses `image`, `alt`, `source_url`, `source_name`. Titles always include "Roel van der Ven" for SEO.

## Architecture

- **Theme**: `themes/roelvanderven/` — all layouts, partials, and CSS live here. Single CSS file at `assets/css/main.css` (no preprocessor, no JS framework).
- **Templates**: Section-specific overrides in `layouts/photos/` and `layouts/stills/`; default templates in `layouts/_default/`. Card partials (`post-card`, `still-card`, `photo-card`, `cameo-card`) render content on listing pages.
- **Home page** (`layouts/index.html`): Mixed feed of all content types, each rendered with its own card partial.
- **Permalinks**: `/:section/:slug/` (e.g., `/posts/my-article/`).
- **RSS**: Output as `feed.xml` (not the Hugo default `index.xml`).
- **Shortcodes**: `youtube` and `vimeo` for video embeds.
- **Images**: Stored in `static/images/{photos,stills}/`.

## Deployment

The live site is served from `docker-host`. After any change that should go live, deploy it with `./publish.sh`. There is no remote build and no CI: Hugo runs locally and only the built files are copied over.

### How to deploy

```bash
./publish.sh --dry-run   # build, then list new/changed/removed files vs. the server; changes nothing
./publish.sh             # build and deploy
```

1. Commit your changes first (the script warns but still deploys an uncommitted working tree).
2. Run `./publish.sh --dry-run` and read the summary. Expect "new"/"changed" entries for the pages you touched, plus the home page, listing pages, tags, `feed.xml` and `sitemap.xml`. If it wants to remove files you didn't expect, stop and ask.
3. Run `./publish.sh`. It must end with `✅ Published`. It exits non-zero if the build fails or if the `index.html` served by the container doesn't match the local build.
4. Optionally spot-check the page you changed at https://roelvanderven.com/ (Cloudflare does not cache HTML, so changes are visible immediately).

### What the script does

- `hugo --minify --cleanDestinationDir` into `public/` (the clean flag matters: otherwise old hashed CSS and removed images pile up and get shipped).
- Streams `public/` as a tarball over `ssh docker-host` (the server has no rsync) into `/docker/volumes/roelvanderven.com/.publish-staging`.
- Copies the staging dir over `/docker/volumes/roelvanderven.com/public`, then deletes files that are no longer in the build, then removes the staging dir. The live dir is updated in place because it is a bind mount; never `mv`/replace the directory itself, or the container keeps serving the old one.
- Verifies by fetching `http://localhost:8095/` on docker-host and comparing it with the local `public/index.html`.

### Server facts

- SSH alias `docker-host` (user `ops`, key-based, configured in `~/.ssh/config`). No sudo is needed for deploys; don't use it.
- Container `roelvanderven-website` (nginx:alpine, compose project in `/docker/roelvanderven.com/`, port 8095) serves `/docker/volumes/roelvanderven.com/public` read-only. Its config is `docker/nginx.conf` in this repo (deployed copy: `/docker/roelvanderven.com/nginx.conf`).
- A content deploy never needs a container restart. Only an nginx config change does: copy `docker/nginx.conf` to `/docker/roelvanderven.com/nginx.conf` and run `docker exec roelvanderven-website nginx -t && docker exec roelvanderven-website nginx -s reload`.
- Cloudflare Tunnel routes `roelvanderven.com` to the homelab.
- The `40-roelvanderven-*` containers on the same host are a different, unrelated site (`/docker/40.roelvanderven.com`). Don't touch them.

### Rollback

There are no server-side backups of previous builds. To roll back, check out the previous good commit and redeploy:

```bash
git stash   # if needed
git checkout <good-commit> && ./publish.sh && git checkout main
```

## Performance Targets

- Lighthouse Performance: ≥95
- First Contentful Paint: <1.0s
- Page weight (excluding images): <100KB
