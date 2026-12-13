# Climat et énergie solaire

Projet du module Développement Nomade Natif, Master 2, Université d’Orléans (2026-2027).

- **Binôme :** Houssam Eddine BAHHOUS et Wail DEMNATI
- **Framework :** SwiftUI (iOS, iPhone)

Pour n’importe quel lieu, l’application répond à quatre questions, une par onglet :

1. **Climat** : de combien ce lieu s’est-il réchauffé depuis 1981 ?
2. **Solaire** : combien d’énergie produiraient des panneaux sur un toit ?
3. **Rentabilité** : en combien d’années l’installation serait-elle amortie ?
4. **Feux** : combien de feux les satellites ont-ils détectés sur une période ?

Le lieu choisi est partagé par les quatre onglets.

## Compiler et lancer

1. Ouvrir `ClimatSolaire.xcodeproj` avec **Xcode 27** (Swift 6.4, mode de langage Swift 5).
2. Choisir le schéma `ClimatSolaire` et un simulateur iPhone sous **iOS 17 ou plus** (cible minimale : iOS 17.0).
3. **⌘R** lance l’application, **⌘U** lance les tests.

Une connexion Internet est nécessaire pour la recherche de lieux et le chargement des données.

### Clé NASA FIRMS

L’onglet Feux demande une clé gratuite (MAP_KEY), à obtenir par e-mail sur https://firms.modaps.eosdis.nasa.gov/api/map_key/. Elle n’est **pas** dans le dépôt Git : au premier passage dans l’onglet Feux, on la colle dans le champ prévu et l’application la range dans le trousseau (Keychain) de l’appareil. Le bouton « Changer de clé FIRMS » permet de la remplacer. Les autres onglets ne demandent aucune clé.

## Architecture

L’application suit une architecture MVVM :

| Dossier | Rôle |
|---|---|
| `Views/` | Écrans SwiftUI. Ils n’appellent pas le réseau et ne font pas de calcul : ils observent les view models. |
| `ViewModels/` | Classes `@Observable` qui exposent l’état de chaque écran (chargement, erreur, résultat). |
| `Services/` | Accès aux API, un service par source, qui renvoie des objets typés (`Codable`). Le réseau est injecté pour les tests. |
| `Models/` | Structures de données et lecture des réponses (JSON, CSV). |
| `Utilities/` | Calculs en fonctions pures (moyennes, production, rentabilité, rectangle de recherche) et constantes de référence. |

Les appels réseau sont asynchrones (`async/await`, `TaskGroup` pour les feux) et ne bloquent jamais l’interface. Chaque écran affiche un indicateur de chargement, un message d’erreur avec un bouton « Réessayer », et une invitation à choisir un lieu tant qu’aucun n’est choisi. Le contenu est limité à une largeur de lecture confortable et centré, pour s’adapter aux écrans larges. Les sources des données sont citées en bas de chaque écran.

## API et bibliothèques

Aucune bibliothèque externe : uniquement les frameworks d’Apple.

| Besoin | Outil |
|---|---|
| Interface | SwiftUI (`@Observable`, `TabView`, `NavigationStack`) |
| Graphiques | Swift Charts |
| Cartes et suggestions de lieux | MapKit (`Map`, `MapReader`, `MapCircle`, `MKLocalSearchCompleter`) |
| Position de l’appareil | Core Location (`CLLocationManager`) |
| Réseau | `URLSession` avec `async/await` |
| Lecture des réponses | `Codable` / `JSONDecoder` ; CSV de FIRMS découpé à la main |
| Persistance | `UserDefaults` (favoris), trousseau Keychain (clé FIRMS) |
| Tests | XCTest |

| API | Utilisation | Clé |
|---|---|---|
| [NASA POWER](https://power.larc.nasa.gov/docs/services/api/) (`temporal/monthly/point`) | Températures `T2M`, ensoleillement `ALLSKY_SFC_SW_DWN` | Non |
| [Nominatim](https://nominatim.org/) (`search`, `reverse`) | Recherche de lieux, identifiant OpenStreetMap des villes | Non |
| [API tabulaire de data.gouv.fr](https://tabular-api.data.gouv.fr/) | Tarif réglementé de la CRE, option Base | Non |
| [NASA FIRMS](https://firms.modaps.eosdis.nasa.gov/api/) (`area`, `data_availability`) | Détections de feux VIIRS | Oui (MAP_KEY) |
| [photovoltaique.info](https://www.photovoltaique.info/) | Tarif de rachat du surplus, valeur reportée dans le code | — |

## Choisir un lieu

Trois façons de choisir un lieu : la barre de recherche, le bouton **Ma position** et le bouton **Carte**. Au lancement, aucun lieu n’est imposé : l’écran invite à en choisir un.

**Ma position** utilise Core Location (précision au kilomètre, une seule mesure), après autorisation de l’utilisateur. La demande est déclarée dans l’Info.plist (`NSLocationWhenInUseUsageDescription`). En cas de refus, un message explique comment l’autoriser dans Réglages, et les autres moyens restent disponibles. Dans le simulateur, la position se règle avec le menu Features → Location.

On saisit une ville, une adresse ou un pays. Pendant la frappe, des suggestions viennent de MapKit (Apple Plans) : Nominatim n’est donc pas interrogé à chaque lettre. Le bouton « Rechercher » interroge Nominatim et affiche la liste des lieux correspondants. Un appui long sur la carte permet aussi de choisir un point : ses coordonnées s’affichent d’abord, puis le nom de sa ville dès que l’API `reverse` de Nominatim l’a trouvé (voir Favoris).

### Favoris

Le bouton ☰ en haut à gauche ouvre l’écran des favoris : toucher un lieu le choisit pour les quatre onglets, glisser vers la gauche (ou « Modifier ») le supprime. L’étoile en haut à droite ajoute ou retire le lieu affiché. La liste est encodée en JSON et gardée dans `UserDefaults`, donc retrouvée au prochain lancement.

Un même lieu peut venir d’Apple, de Nominatim ou d’un appui long, avec des coordonnées et des noms légèrement différents. Pour reconnaître une même ville, chaque lieu choisi est envoyé à l’API `reverse` de Nominatim (`zoom=10`, niveau de la ville), qui renvoie l’identifiant OpenStreetMap de la ville (par exemple `relation/76469` pour Marseille). Deux favoris sont la même ville si et seulement s’ils ont le même identifiant.

## Fonctionnalité 1 : Climat

[NASA POWER](https://power.larc.nasa.gov/docs/services/api/temporal/monthly/), en temporalité **mensuelle** (plus légère qu’une requête journalière sur 45 ans), fournit la température à 2 m du sol (`T2M`). Les clés du JSON sont des dates (`"198101"`, …), décodées dans un dictionnaire `[String: Double]`. Un bouton permet de passer de l’affichage en **graphique** (Swift Charts, toucher la courbe affiche une année) à l’affichage en **cartes** (une carte par année, plusieurs par ligne selon la largeur de l’écran ; orange = plus chaud que la moyenne des dix premières années), de 1981 à la dernière année complète.

**Mesure retenue :** l’écart entre la moyenne des dix premières années et celle des dix dernières. Comparer deux moyennes sur dix ans limite le poids d’une année exceptionnelle. L’application répond en une phrase, par exemple : « Paris s’est réchauffé de 1,60 °C entre 1981–1990 et 2016–2025 ». À Paris, cet écart atteint +1,60 °C dans les données de test.

## Fonctionnalité 2 : Solaire

Le paramètre NASA POWER `ALLSKY_SFC_SW_DWN` est le rayonnement reçu au sol sur une **surface horizontale**, en **ciel réel** (nuages compris), donné en moyenne journalière (kWh/m²/jour) pour chaque mois. On le multiplie par le nombre de jours du mois, puis on moyenne chaque mois sur les dix dernières années complètes.

Hypothèses (fichier `Utilities/SolarCalculator.swift`) :

- Surface saisie en m² : rendement des modules de 20 % à l’éclairement de référence de 1 kW/m², donc 15 m² = 3 kWc. Si la puissance est saisie, elle est utilisée directement.
- Production mensuelle (kWh) = irradiation mensuelle (kWh/m²) × puissance crête (kWc) / 1 kW/m² × ratio de performance.
- Ratio de performance : 0,80, soit 20 % de pertes (température, câblage, onduleur).
- Panneaux horizontaux, sans ombres locales. La somme des douze mois donne la production annuelle.

**Vérification :** à Paris (48,8566 N, 2,3522 E), pour 3 kWc, on obtient 2 980 kWh/an contre 2 850 kWh/an avec [PVGIS](Documentation/ParisPVGIS.json), soit environ 4,6 % de plus. PVGIS utilise d’autres données (SARAH3, 2005–2023) et un autre modèle de pertes.

## Fonctionnalité 3 : Rentabilité

On reprend la production annuelle de l’onglet Solaire.

Le prix du kWh est le tarif réglementé « Bleu » **option Base TTC, 6 kVA**, en vigueur, lu dans le jeu de données de la CRE [Historique des tarifs réglementés de vente d’électricité](https://www.data.gouv.fr/datasets/historique-des-tarifs-reglementes-de-vente-delectricite-pour-les-consommateurs-residentiels). Le CSV utilise le séparateur `;`, des virgules décimales (`0,1952`) et des dates françaises. Plutôt que de le découper, on interroge l’API tabulaire de data.gouv.fr : elle renvoie du JSON avec des nombres déjà typés (`0.2001`), filtre la puissance (`P_SOUSCRITE__exact=6`) et trie par date (`DATE_DEBUT__sort=desc`). Le tarif en vigueur est la ligne **sans `DATE_FIN`**. On ne se fie pas à `DATE_DEBUT`, car l’API lit les dates du CSV (« 01/08/2026 ») en inversant jour et mois (« 2026-01-08 »).

Calcul (fonction pure `PaybackCalculator`), pour chaque année :

- gain = production × autoconsommation × prix du kWh + production × (1 − autoconsommation) × tarif de rachat ;
- la production baisse de 0,5 % par an (vieillissement des panneaux) et le prix du kWh suit la hausse annuelle choisie ;
- on cumule les gains jusqu’à dépasser le coût ; le temps de retour est interpolé à l’intérieur de l’année.

L’écran affiche le temps de retour, le gain de la première année et un graphique des gains cumulés comparés au coût. L’utilisateur peut modifier le coût de son devis, le taux d’autoconsommation et la hausse annuelle du prix de l’électricité.

Hypothèses (fichier `Utilities/SolarCostDefaults.swift`) :

- Coût de référence (décembre 2026), interpolé linéairement entre : 1 kWc 3 500 €, 3 kWc 7 500 € (environ 2 500 €/kWc, valeur donnée par le sujet), 6 kWc 12 600 €, 9 kWc 17 100 €. Remplaçable par le montant du devis.
- Tarif de rachat du surplus : 0,011 €/kWh, tarif unique jusqu’à 100 kWc pour les contrats demandés depuis le 5 juin 2026 ([photovoltaique.info](https://www.photovoltaique.info/fr/tarifs-dachat-et-autoconsommation/tarifs-dachat/arrete-tarifaire-en-vigueur/)), gardé constant (hypothèse prudente).
- Autoconsommation : 50 % par défaut (réglable de 0 à 100 %).
- Hausse du prix de l’électricité : 2 % par an par défaut (réglable de 0 à 8 %).
- Perte de production : 0,5 % par an. Horizon de calcul : 25 ans.

## Fonctionnalité 4 : Feux

L’API « area » de [NASA FIRMS](https://firms.modaps.eosdis.nasa.gov/api/area/) renvoie en CSV les détections dans un rectangle ouest,sud,est,nord.

- **Rectangle de N km :** un degré de latitude vaut environ 111,32 km partout, mais un degré de longitude vaut 111,32 × cos(latitude) km (il rétrécit vers les pôles). On choisit un rayon de 25, 50, 100 ou 200 km.
- **Période :** une requête couvre au plus 5 jours (l’API répond « Invalid day range. Expects [1..5]. » au-delà). La période choisie (3 mois au plus) est découpée en paquets de 5 jours, envoyés en parallèle avec un `TaskGroup`. Chaque jour compte comme une transaction : 3 mois restent loin du quota de 5 000 transactions par 10 minutes.
- **Dates invalides :** une date de début après la date de fin, ou une période de plus de 3 mois, est signalée sous les dates, et la recherche est désactivée.
- **Capteur et versions :** VIIRS S-NPP (pixels de 375 m). L’API `data_availability` donne le dernier jour de l’archive `VIIRS_SNPP_SP` : les jours jusqu’à cette date sont lus dans SP (archive), les suivants dans `VIIRS_SNPP_NRT` (quasi temps réel).

L’écran affiche le nombre de détections, le jour le plus actif, le feu le plus intense (puissance radiative FRP, en MW), un histogramme du nombre de détections par jour et les détections sur une carte MapKit. Un filtre par niveau de confiance VIIRS (« Toutes », « Nominale + » = nominale ou haute, « Haute ») s’applique au résultat sans nouvelle requête. Pour garder la carte fluide, les points sont dessinés avec des `MapCircle` légers (2 000 au plus). L’application précise qu’une détection est un pixel chaud et non un incendie : un même feu en produit souvent des dizaines.

## Respect des services gratuits

- **Nominatim :** une requête par seconde au plus (pour la recherche comme pour `reverse`), un en-tête `User-Agent` qui identifie l’application, et aucune requête à chaque frappe (les suggestions viennent de MapKit). L’attribution « © OpenStreetMap contributors » est affichée dans l’écran de recherche.
- **NASA POWER :** les réponses validées sont gardées en cache mémoire (`NSCache`, une entrée par lieu, paramètre et période). Quand le cache est utilisé, un message « Données NASA en cache » s’affiche une à deux secondes.
- **NASA FIRMS :** période limitée à 3 mois, soit environ 90 transactions par recherche.
- **Cartes :** vue `Map` de MapKit, sans clé, qui affiche elle-même ses mentions légales.

## Tests

Les tests unitaires (XCTest) n’appellent jamais le vrai réseau : les services reçoivent une fonction d’accès au réseau injectée, qui renvoie des réponses enregistrées (`ParisT2M.json`, `ParisSolar.json`) ou écrites dans le test. Ils couvrent :

- les calculs : réchauffement, production solaire, rentabilité, interpolation du coût, rectangle de recherche, découpage des périodes FIRMS, filtre de confiance et détections par jour ;
- la lecture des réponses : NASA POWER, tarif CRE, CSV FIRMS, `reverse` de Nominatim ;
- les erreurs : serveur indisponible, données manquantes, clé FIRMS refusée, période refusée ;
- le cache NASA POWER et la persistance des favoris.

Un test d’interface vérifie la navigation entre les onglets et la recherche d’un lieu.

## Limites connues

- Les panneaux sont supposés horizontaux : l’orientation et l’inclinaison du toit ne sont pas prises en compte.
- Le prix d’une installation et le tarif de rachat sont des valeurs de référence datées : elles doivent être mises à jour à la main.
- Application conçue pour l’iPhone.
