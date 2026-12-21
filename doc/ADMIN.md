The app is stateless: feed definitions live in the feed URLs themselves, nothing
is stored server-side, so there is no in-app account to manage. Access control is
the YunoHost permission on the app URL (visitors by default, since generating feeds
is anonymous by design - restrict it to logged-in users if you do not want your
instance used as an open scraping proxy).

To tweak runtime settings (log level, timezone, heap), edit the systemd unit or
the environment file - note both are regenerated from templates on every upgrade:

    systemctl edit rss-proxy        # for the unit
    cat /etc/rss-proxy/env          # env rendered from settings (jwt_secret, timezone)

The JVM memory cap is `MemoryMax=768M` in the unit; raise it if you see heap
dumps (`java_error_in_feedless.hprof` in the install dir).

The frontend is pinned to the upstream `2.1.1` image layers by sha256 digest in
`scripts/_common.sh`. Upstream publishes no tarball and its backend repository was
removed from GitHub, so updates are manual: pull new layer digests from the
registry API, update `JAR_LAYER`/`PUBLIC_LAYER` and the manifest version, then
`yunohost app upgrade`.

After any change to `conf/nginx.conf`, verify the subpath frontend rewrite on a
subdir install (CI curl checks do not cover it):

    curl -s https://example.tld/rss-proxy/ | grep '<base href="/rss-proxy/">'
