The app keeps its own user accounts (JWT login in the web UI), independent of
YunoHost SSO. The admin account was created at install time from the
`admin_email` question; its password is the `admin_password` answer, or a
random one if you left the optional question empty. Read it with:

    sudo yunohost app setting rss-proxy root_secret_key

To reset it, change `root_secret_key` there, then `systemctl restart rss-proxy`
and log in with that value: at boot the app registers it as an additional
valid secret for the root account (the previous one keeps working until you
delete it from the `user_secret` table).

Feed generation is anonymous by design. Anyone who can reach the app URL can
make it fetch web pages, so restrict the visitor permission on the app URL if
you do not want your instance used as an open scraping proxy.

Runtime settings live in /etc/rss-proxy/env (DB credentials, JWT secret,
profiles); it is regenerated from templates on every upgrade or URL change:

    cat /etc/rss-proxy/env
    systemctl edit rss-proxy        # unit overrides (MemoryMax=768M)

Feeds and users live in the PostgreSQL database `rss-proxy` on the standard
instance; the JDBC URL and credentials are in the env file above. `psql` as
root: `sudo -u postgres psql rss-proxy`.

Updates: jar and frontend come from GitHub releases of the maintainer fork
(https://github.com/quartztester/feedless) with `autoupdate_app_sources`; the
manifest version tracks the upstream tag.
