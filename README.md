# Climat et énergie solaire

Application iPhone en SwiftUI. Les onglets Climat et Solaire utilisent le même lieu. Rentabilité et Feux restent à intégrer.

## Lancer le projet

1. Ouvrir `ClimatSolaire.xcodeproj` dans Xcode (version utilisée 27, Swift 6.4).
2. Choisir le schéma `ClimatSolaire` et un simulateur iPhone sous iOS 17 ou plus.
3. Utiliser **⌘R** pour lancer l’application et **⌘U** pour exécuter les tests.

Les fonctionnalités actuelles ne nécessitent aucune clé API. La recherche et les premiers chargements des données nécessitent Internet.

## Choisir un lieu

Saisir une ville, une adresse ou un pays. Les suggestions utilisent MapKit. La validation manuelle interroge Nominatim (OpenStreetMap). Un appui long sur la carte permet aussi de sélectionner un point.

## Climat

[POWER, service mensuel de la NASA](https://power.larc.nasa.gov/docs/services/api/temporal/monthly/) fournit les températures à deux mètres du sol (`T2M`). Swift Charts affiche les moyennes annuelles de 1981 à la dernière année complète. Toucher la courbe pour consulter une année.

On soustrait la moyenne des dix premières années de celle des dix dernières afin de limiter le poids d’une année exceptionnelle. À Paris, entre 1981–1990 et 2016–2025, cet écart atteint +1,60 °C dans les données de test.

## Solaire

Le paramètre NASA POWER `ALLSKY_SFC_SW_DWN` mesure le rayonnement reçu au sol sur une surface horizontale, nuages compris. On multiplie chaque moyenne journalière en kWh/m²/jour par le nombre de jours du mois, puis on moyenne les cumuls de chaque mois sur les dix dernières années complètes.

Pour une surface saisie en m², on suppose un rendement de 20 % à un éclairement de référence de 1 kW/m². Ainsi, 15 m² correspondent à 3 kWc. Si la puissance est déjà connue, on l’utilise directement.

La production mensuelle estimée en kWh est le produit de l’irradiation mensuelle, de la puissance crête divisée par l’éclairement de référence et d’un ratio de performance de 0,80. Les 20 % de pertes estimées couvrent notamment la température, le câblage et l’onduleur. Le modèle suppose des panneaux horizontaux et ne tient pas compte des ombres locales. La somme des douze mois donne la production annuelle.

À Paris (48,8566 N, 2,3522 E), pour 3 kWc, notre estimation 2016–2025 donne 2 980 kWh/an contre 2 850 kWh/an dans [la référence PVGIS](Documentation/ParisPVGIS.json), soit environ 4,6 % de plus. PVGIS utilise ici SARAH3 sur 2005–2023 et un modèle de pertes différent.

## Tests et cache

Les tests unitaires utilisent des réponses JSON locales et des appels réseau simulés. Le test d’interface vérifie la navigation et la recherche. Les réponses NASA validées sont conservées en mémoire par requête et un message indique leur réutilisation.
