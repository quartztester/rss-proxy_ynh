L'application est sans état : les définitions de flux vivent dans les URL, rien
n'est stocké côté serveur, il n'y a donc pas de compte applicatif à gérer. Le
contrôle d'accès est la permission YunoHost sur l'URL de l'application (visiteurs
par défaut, la génération de flux étant anonyme par conception - restreignez aux
utilisateurs connectés si vous ne voulez pas d'un proxy de scraping ouvert).

Pour ajuster l'exécution (logs, fuseau, mémoire), éditez l'unité systemd ou le
fichier d'environnement - les deux sont régénérés à chaque mise à jour :

    systemctl edit rss-proxy
    cat /etc/rss-proxy/env

La limite mémoire JVM est `MemoryMax=768M` dans l'unité.

Le frontend est verrouillé sur les couches sha256 de l'image `2.1.1` dans
`scripts/_common.sh`. Les mises à jour sont manuelles : nouvelles digests via
l'API du registre, puis mise à jour de `JAR_LAYER`/`PUBLIC_LAYER` et de la
version du manifeste, et `yunohost app upgrade`.
