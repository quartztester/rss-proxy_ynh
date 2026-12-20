RSS-Proxy turns any static website into an RSS, Atom or JSON feed.
You point it at a page, select the title/link/content elements with CSS selectors,
and it emits a live feed that updates whenever the page changes.

It can also pipe existing feeds through filtering rules.

Note: the backend (feedless-core) is only distributed by its author as container
layers; this package downloads the pinned, checksum-verified jar and runs it
natively on a system Java runtime. No database is used, generated feeds are stateless.
