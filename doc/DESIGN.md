# rss-proxy — packaging design

RSS-Proxy generates RSS/Atom/JSON feeds from arbitrary websites via CSS selectors. The property that shapes this package: upstream v2 ("feedless") development continues only in the maintainer fork [quartztester/feedless](https://github.com/quartztester/feedless) (original repo deleted), which publishes the release jars the package consumes; fork PRs #1–#5 exist to make `prod,selfHosted` boot on a Debian 12 JRE and serve the SPA from disk.

Anything not mentioned below is standard YunoHost boilerplate identical in most packages.

## Lifecycle
- **Install:** questions → two release tarballs via `ynh_setup_source` (jar + app-web bundle) → render config.json/env/systemd/nginx → superuser postgis setup → start with boot-log gate ([scripts/install L30-L47](../scripts/install#L30-L47)).
- **Upgrade:** same sources re-fetched; settings survive via `set_default` ([scripts/upgrade L22-L29](../scripts/upgrade#L22-L29)). Data lives in PostgreSQL, untouched.
- **Backup/restore:** `ynh_backup` of files + `ynh_psql_dump_db "$db_name" > db.sql`; restore re-creates the app-owned postgis extension BEFORE loading the dump, then `ynh_psql_db_shell "$db_name" < db.sql` ([scripts/backup L23](../scripts/backup#L23), [scripts/restore L25-L29](../scripts/restore#L25-L29)). Nothing excluded; `static/config.json` and `/etc/$app/env` regenerate from settings on restore.
- **Backup:** see Backup/restore above — DB dump in, files in, no exclusions, no regeneration surprises.
- **Services:** one systemd unit (`rss-proxy.service`); no timers or sidecars — the app's schedulerLayer runs in-process.
- **Email:** none from the package side — the `mail` profile is NOT in `prod,selfHosted`; outbound mail (magic links, reports) stays unconfigured (`APP_MAIL_SENDER` only satisfies the placeholder contract). "No mail" is the intended answer.
- **Migration:** single-version package; `upgrade` re-renders templates (settings read back via `ynh_app_setting_get` so jwt/root secrets survive), then lets Flyway migrate the existing DB in-place on next boot — no version-hop logic, no PRE/POST_UPGRADE.d hooks needed.

## Decisions
- **Source:** GitHub release assets of the fork, sha256-pinned with `autoupdate_asset` regexes for `app-*.tar.gz` / `frontend-*.tar.gz` ([manifest.toml L58-L71](../manifest.toml#L58-L71)); jar needs no node at install.
- **Runtime:** distro `default-jre-headless` = OpenJDK 17 on bookworm; fork PR #4 keeps every class ≤ major 61 outside MRJAR (Lucene 9, no Java 19 APIs) — do not bump Lucene or reintroduce `Locale.of`-style calls or the jar dies on Debian 12 ([conf/systemd.service L11](../conf/systemd.service#L11)).
- **Profiles:** `prod,selfHosted` — the selfHosted group excludes sso/analytics/order; billing beans are `order`-gated in the fork ([conf/systemd.service L11](../conf/systemd.service#L11)).
- **Storage:** PostgreSQL via `[resources.database]` ([manifest.toml L85-L86](../manifest.toml#L85-L86)); the app's connection-init-sql runs `CREATE EXTENSION IF NOT EXISTS postgis` on every pooled connection, which only stays idempotent when the app role OWNS the extension — install creates it as postgres superuser then `ALTER EXTENSION ... OWNER TO $db_user` ([scripts/install L44-L47](../scripts/install#L44-L47)); proven lab-verified that non-owner re-run errors.
- **Frontend:** app-web production build served by the jar from `$install_dir/static` (`spring.web.resources.static-locations=file:./static` + fork PR #5 security permits); `static/config.json` carries `apiUrl`/`product` ([conf/config.json](../conf/config.json), [scripts/install L33-L35](../scripts/install#L33-L35)); fork PR #3 makes that fetch relative so subpath installs work.
- **Path:** subdir SPA: nginx rewrites `<base href="/">` and serves index.html for SPA deep-link 404s; `/api/`, `/graphql`, `/actuator/` locations are excluded from the 404→SPA interception so API errors stay JSON ([conf/nginx.conf L4-L37](../conf/nginx.conf#L4-L37)).
- **Auth:** `ldap`/`sso` = `not_relevant` — the app runs its own JWT login; root account seeded from `admin_email`+`root_secret_key` settings ([manifest.toml L25-L26](../manifest.toml#L25-L26), [scripts/install L17](../scripts/install#L17)); anonymous `/api/w2f` kept public deliberately (matches upstream semantics). The three `expect_return_code = 200` probes in tests.toml are proven upstream behavior: `Security.kt` permits `/`, `/graphql` and `/api/**` anonymously (only `/actuator/info` is permitAll — hence the health probe is TCP-only in POST_INSTALL), and Actuator exposes `/api/health` returning 200 when DB+mail senders are UP (verified live in lab and in the CI functional output).
- **Ports/firewall:** loopback only; no `--needs_exposed_ports`.
- **Scheduler:** none (app's own schedulerLayer runs in-process).
- **Sandboxing:** full example-unit hardening, `-Xms256m -Xmx768m` heap with `MemoryMax=1100M` headroom above it ([conf/systemd.service L11-L17](../conf/systemd.service#L11-L17)); a `-XX:MaxRAMPercentage` sizing against the cgroup cap OOM-kills the JVM mid-Hibernate on a 768M cap (lab-proven, status=9/KILL crash-loop).
- **Admin-surface:** no config panel; app registered as a YunoHost service with log tail; credential handling documented in doc/ADMIN.md.

## Don't break
- The postgis `ALTER EXTENSION ... OWNER TO $db_user` step is load-bearing: without it, every pool connection fails on `CREATE EXTENSION` as a non-owner ([scripts/install L44-L47](../scripts/install#L44-L47), verified on lab PG15).
- `change_url` must rerender nginx AND `static/config.json` (both embed domain/path); `ynh_config_change_url_nginx` alone leaves a stale `apiUrl` and stale base href ([scripts/change_url L26-L41](../scripts/change_url#L26-L41)).
- `/etc/$app/env` is `600 root:root`: systemd reads `EnvironmentFile` before dropping privileges ([scripts/install L54-L56](../scripts/install#L54-L56)). The template must also carry EVERY no-default `${APP_*}` placeholder the RELEASED jar's embedded `application*.yaml` resolves (prod demands MAIL_SENDER/DEFAULT_DATE_FORMAT/DEFAULT_TIME_FORMAT; code adds GIT_COMMIT + BUILD_TIMESTAMP) — enumerate from the jar (`python3 -c "import zipfile,re; ..."`), not the source repo, or a version bump crash-loops the app on `PlaceholderResolutionException`.
- Boot gate string is `Started FeedlessApplicationKt` (renamed upstream from RichRssApplicationKt); timeout must stay ≥300s — first boot runs 96 Flyway migrations ([scripts/install L82](../scripts/install#L82)).
- `wait_until` on every start path (install/upgrade/restore/change_url) or CI races the migrations.
- Archive layouts are load-bearing, not incidental: the MAIN tarball holds `app.jar` at the archive ROOT → `in_subdir = false` in the manifest (default strip-components=1 makes tar SILENTLY drop it → `Unable to access jarfile`); the frontend tarball is `./`-prefixed → default `in_subdir = true` strips the `./` and extracts flat into `static/` ([manifest.toml L58-L71](../manifest.toml#L58-L71), [scripts/install L31](../scripts/install#L31)).
- `state = "working"` in apps.toml stays off until upstream damoeb acknowledges the fork.
