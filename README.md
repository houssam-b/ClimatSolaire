# Climat et énergie solaire

Projet iPhone en SwiftUI et MapKit, cible iOS 17 minimum. Environnement de développement local avec Xcode 27 et Swift 6.4.

## Compiler et lancer le projet dans Xcode

1. Ouvrir `ClimatSolaire.xcodeproj` dans Xcode.
2. Sélectionner le schéma `ClimatSolaire` et un simulateur iPhone sous iOS 17 ou une version ultérieure.

## Vérification manuelle

Choisir un point par appui long sur la carte puis changer d’onglet pour retrouver ses coordonnées. La carte démarre à Orléans. Les quatre analyses restent à développer.

## Mac partagé

Avant chaque session, vérifier la branche avec `git branch --show-current` et l’auteur avec `git var GIT_AUTHOR_IDENT`. Le changement de branche conserve l’identité locale du dépôt. À chaque changement de personne, renseigner son nom et son adresse avec `git config --local user.name "Prénom"` et `git config --local user.email "adresse"`.
