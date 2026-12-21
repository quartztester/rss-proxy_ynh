RSS-Proxy transforme n'importe quel site statique en flux RSS, Atom ou JSON.
On indique une page, on sélectionne titre, lien et contenu avec des sélecteurs CSS,
et l'application émet un flux qui se met à jour avec la page.

Elle peut aussi filtrer des flux existants.

Note : ce paquet exécute feedless-core (le successeur maintenu de rss-proxy)
nativement depuis un jar de release vérifié, avec une base PostgreSQL.
La génération de flux via /api/w2f est anonyme ; l'interface web possède sa
propre connexion interne, distincte du SSO YunoHost.
