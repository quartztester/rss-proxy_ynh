RSS-Proxy transforme n'importe quel site statique en flux RSS, Atom ou JSON.
On indique une page, on sélectionne titre, lien et contenu avec des sélecteurs CSS,
et l'application émet un flux qui se met à jour avec la page.

Elle peut aussi filtrer des flux existants.

Note : le moteur (feedless-core) n'est distribué par son auteur que sous forme de
couches de conteneur ; ce paquet télécharge le jar verrouillé et vérifié, et le fait
tourner nativement sur une machine Java du système. Aucune base de données : les
flux générés sont sans état.
