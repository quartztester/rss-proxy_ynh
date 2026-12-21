RSS-Proxy is installed at https://__DOMAIN____PATH__ - open it in a browser and
paste a website URL to generate a feed.

Feed generation itself is anonymous, so you can also build feed URLs directly:
https://__DOMAIN____PATH__/api/w2f?link=PAGE_URL&linkXPath=//a&context=.&contextXPath=//SELECTOR
returns the feed for PAGE_URL without logging in anywhere.

The app has its own admin account (not YunoHost SSO): log in with the email you
chose at install; see doc/ADMIN.md to read or change its password.
