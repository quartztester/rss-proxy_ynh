# rss-proxy — packaging design

RSS-Proxy generates RSS/Atom/JSON feeds from arbitrary websites via CSS selectors. The property that shapes this package: upstream v2 ("feedless") ships only as Docker image layers — the backend source repo was deleted upstream — so the package consumes digest-pinned image layers and runs the jar natively.

Anything not mentioned below is standard YunoHost boilerplate identical in most packages.

## Lifecycle
- **Install:** questions → fetch digest-pinned jar + frontend layers from Docker registry, checksum-verify, extract ([scripts/_common.sh L11-L36](../scripts/_common.sh#L11-L36)) → render env/systemd/nginx → start with boot-log gate → web surface.
- **Upgrade:** identical to install; layers re-fetched only when the pinned digest differs from `fetched_jar_layer` ([scripts/_common.sh L25](../scripts/_common.sh#L25)); jwt secret and settings survive (`set_default`, [scripts/upgrade L22-L25](../scripts/upgrade#L22-L25)).
- **Backup/restore:** install dir, /etc, nginx, systemd, logrotate, logs archived; nothing regenerated on restore — jar travels inside the archive ([scripts/backup L17-L36](../scripts/backup#L17-L36)).

## Decisions
- **Source:** no tarball exists upstream ([scripts/_common.sh L7](../scripts/_common.sh#L7)); two Docker layer digests pinned in `_common.sh` ([scripts/_common.sh L8-L9](../scripts/_common.sh#L8-L9)), fetched live from registry-1.docker.io with an anonymous pull token and sha256-verified before use ([scripts/_common.sh L13-L18](../scripts/_common.sh#L13-L18)); manifest carries no `[sources]` block, so autoupdate_app_sources cannot bump this app — updates are manual via the registry API (see doc/ADMIN.md).
- **Runtime:** distro `default-jre-headless` via apt ([manifest.toml L54-L55](../manifest.toml#L54-L55)); jar run natively, no container runtime.
- **Services:** single systemd unit only; upstream's docker-compose `rich-puppeteer` sidecar is not needed — the app's own HTTP fetcher does the scraping.
- **Storage:** no database; the `legacy,cache,static` Spring profiles run stateless ([conf/systemd.service L11](../conf/systemd.service#L11)); feeds are generated per request.
- **Auth:** `ldap`/`sso` = `not_relevant` ([manifest.toml L25-L26](../manifest.toml#L25-L26)) — the app's own JWT/root auth stays inside; app surface is public to `visitors` ([manifest.toml L40-L42](../manifest.toml#L40-L42)).
- **Email:** no mail.
- **Path:** subdir-capable despite a hardcoded `<base href="/">` in the Angular frontend: nginx rewrites it to `$base_href` on the exact-match location ([conf/nginx.conf L4-L11](../conf/nginx.conf#L4-L11)); `APP_HOST_URL`/`APP_API_GATEWAY_URL` track domain+path ([conf/env L4-L5](../conf/env#L4-L5)).
- **Ports/firewall:** loopback only; no `--needs_exposed_ports`.
- **Scheduler:** none.
- **Migration:** no version hops yet; `jwt_secret` generated once and preserved across re-renders via `set_default` ([scripts/install L14-L17](../scripts/install#L14-L17)); `fetched_jar_layer` setting gates layer re-download ([scripts/_common.sh L23-L25](../scripts/_common.sh#L23-L25)).
- **Sandboxing:** full example-unit hardening, no relaxations ([conf/systemd.service L18-L45](../conf/systemd.service#L18-L45)); `MemoryMax=768M` with `-XX:MaxRAMPercentage` so the JVM sizes itself under the cgroup cap ([conf/systemd.service L11-L13](../conf/systemd.service#L11-L13)).
- **Backup:** everything on-disk in/out ([scripts/backup L17-L36](../scripts/backup#L17-L36)); `/var/cache/$app` intentionally not archived — layers are re-fetchable and checksum-pinned.
- **Admin-surface:** no config panel; app registered as a YunoHost service with log tail ([scripts/install L51](../scripts/install#L51)); layer-bump procedure in doc/ADMIN.md.

## Don't break
- The exact-match `location = __PATH__/` proxies `/index.html`, not `/`: backend answers `/` as `text/plain`, and nginx `sub_filter` skips non-`text/html` — merging the two locations breaks the subpath base-href rewrite ([conf/nginx.conf L3-L11](../conf/nginx.conf#L3-L11)).
- `change_url` must rerender the nginx template (`ynh_config_add_nginx`), not `ynh_config_change_url_nginx` — the sed-based helper cannot update the `sub_filter` base href ([scripts/change_url L26-L28](../scripts/change_url#L26-L28)).
- `/api/legacy/settings` answering 200 unauthenticated is upstream behavior (public settings endpoint), proven live; do not "harden" it behind main permission ([tests.toml L12-L14](../tests.toml#L12-L14)).
- `/etc/$app/env` is `600 root:root`: systemd (PID 1) reads `EnvironmentFile` before dropping privileges; relaxing ownership is unnecessary ([scripts/install L33-L35](../scripts/install#L33-L35)).
- No `[sources]` in the manifest is deliberate — a decoy src URL would let autoupdate bump a version the layer digests don't match ([manifest.toml L44-L55](../manifest.toml#L44-L55)).
- Layer digests pin `damoeb/rss-proxy` image content; the manifest version cannot be validated against upstream source. Never mark `state = "working"` in apps.toml.
