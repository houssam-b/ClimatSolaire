# Climat et énergie solaire

Projet iPhone en SwiftUI et MapKit, cible iOS 17 minimum. Environnement de développement local avec Xcode 27 et Swift 6.4.

## Lancer le projet

Ouvrir le dossier dans VS Code et utiliser Cmd + Maj + B ou lancer `./run.sh` dans le terminal. Le script utilise Xcode dans /Applications et choisit un simulateur iPhone disponible. Il ne modifie pas les réglages globaux du Mac.

## Première version

Choisir un point par appui long sur la carte puis changer d’onglet pour retrouver ses coordonnées. La carte démarre à Orléans. Les quatre analyses restent à développer.

## Mac partagé

Avant chaque session, vérifier la branche avec `git branch --show-current` et l’auteur avec `git var GIT_AUTHOR_IDENT`. Le changement de branche conserve l’identité locale du dépôt. À chaque changement de personne, renseigner son nom et son adresse avec `git config --local user.name "Prénom"` et `git config --local user.email "adresse"`.
