L'application gère ses propres comptes (connexion JWT dans l'interface web),
indépendamment du SSO YunoHost. Le compte administrateur est créé à
l'installation à partir de la question `admin_email` ; son mot de passe est la
réponse à `admin_password`, ou un mot de passe aléatoire si la question
facultative a été laissée vide. Pour le lire :

    sudo yunohost app setting rss-proxy root_secret_key

Pour le réinitialiser, modifiez `root_secret_key`, puis `systemctl restart
rss-proxy` et connectez-vous avec la nouvelle valeur : au démarrage
l'application l'enregistre comme secret supplémentaire du compte root (l'ancien
reste valide tant que vous ne le supprimez pas de la table `user_secret`).

La génération de flux est anonyme par conception : toute personne atteignant
l'URL peut pousser l'instance à charger des pages web. Restreignez la
permission visiteurs si vous ne voulez pas d'un proxy de scraping ouvert.

Les réglages vivent dans /etc/rss-proxy/env (identifiants PostgreSQL, secret
JWT, profils) ; il est régénéré à chaque mise à jour ou changement d'URL :

    cat /etc/rss-proxy/env
    systemctl edit rss-proxy        # overrides de l'unité (MemoryMax=768M)

Flux et comptes vivent dans la base PostgreSQL `rss-proxy` ; l'URL JDBC et les
identifiants sont dans le fichier ci-dessus. En root :
`sudo -u postgres psql rss-proxy`.

Mises à jour : le jar et le frontend proviennent des releases GitHub du fork
de maintenance (https://github.com/quartztester/feedless) via
`autoupdate_app_sources` ; la version du manifeste suit le tag amont.
