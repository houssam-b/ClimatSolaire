# Climat et énergie solaire

Application iPhone en SwiftUI. Les onglets Climat, Solaire et Rentabilité utilisent le même lieu. Feux reste à intégrer.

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

## Rentabilité

On reprend la production annuelle de l’onglet Solaire. Le prix du kWh est le tarif réglementé « Bleu » option Base TTC pour 6 kVA, lu dans le jeu de données de la CRE [Historique des tarifs réglementés de vente d’électricité](https://www.data.gouv.fr/datasets/historique-des-tarifs-reglementes-de-vente-delectricite-pour-les-consommateurs-residentiels). Plutôt que de découper le CSV (séparateur `;`, virgules décimales), on interroge l’API tabulaire de data.gouv.fr : elle renvoie du JSON avec des nombres déjà typés, filtre la puissance (`P_SOUSCRITE__exact=6`) et trie par date (`DATE_DEBUT__sort=desc`). Le tarif en vigueur est la ligne sans `DATE_FIN`. Remarque : l’API lit les dates françaises du CSV (« 01/08/2026 ») en inversant jour et mois (« 2026-01-08 »), c’est pourquoi on ne se fie pas à `DATE_DEBUT`.

Chaque année, un kWh autoconsommé fait économiser le prix du kWh et un kWh injecté rapporte le tarif de rachat. Gain annuel = production × autoconsommation × prix + production × (1 − autoconsommation) × rachat. On cumule les gains jusqu’à dépasser le coût. Le temps de retour est interpolé à l’intérieur de l’année.

Hypothèses (fichier `Utilities/SolarCostDefaults.swift`) :

- Coût de référence (décembre 2026), interpolé linéairement : 1 kWc 3 500 €, 3 kWc 7 500 € (environ 2 500 €/kWc, valeur du sujet), 6 kWc 12 600 €, 9 kWc 17 100 €. L’utilisateur peut saisir le montant de son devis.
- Rachat du surplus : 0,011 €/kWh, tarif unique pour les installations jusqu’à 100 kWc depuis le 5 juin 2026 ([photovoltaique.info](https://www.photovoltaique.info/fr/tarifs-dachat-et-autoconsommation/tarifs-dachat/arrete-tarifaire-en-vigueur/)), gardé constant (hypothèse prudente).
- Autoconsommation par défaut : 50 % (réglable).
- Hausse du prix de l’électricité : 2 % par an par défaut (réglable de 0 à 8 %).
- Perte de production des panneaux : 0,5 % par an. Horizon : 25 ans.

## Tests et cache

Les tests unitaires utilisent des réponses JSON locales et des appels réseau simulés. Le test d’interface vérifie la navigation et la recherche. Les réponses NASA validées sont conservées en mémoire par requête et un message indique leur réutilisation.
