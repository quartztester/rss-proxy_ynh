RSS-Proxy turns any static website into an RSS, Atom or JSON feed.
You point it at a page, select the title/link/content elements with CSS selectors,
and it emits a live feed that updates whenever the page changes.

It can also pipe existing feeds through filtering rules.

Note: this package runs feedless-core (the maintained successor of rss-proxy)
natively from a checksum-verified release jar with a PostgreSQL database.
Feed generation via the /api/w2f endpoint is anonymous; the web interface has
its own app-internal login, not YunoHost SSO.
