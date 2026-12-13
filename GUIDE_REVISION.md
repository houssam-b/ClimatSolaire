# ClimatSolaire — Fiche de révision

## Où en est l’application ?

On peut choisir un lieu et le retrouver dans les quatre onglets **Climat, Solaire, Rentabilité et Feux**. L’onglet Climat affiche les températures de la NASA. Les trois autres analyses restent à développer.

## Exemple avec Paris

1. Tu tapes **Par**. Après une courte pause, Apple Plans propose des lieux.
2. Tu touches **Paris, France**. L’application récupère ses coordonnées et affiche **Paris**.
3. Tu passes de Climat à Solaire. Paris reste sélectionné, car les quatre onglets partagent le même lieu.

Tu peux aussi appuyer sur **Rechercher**. L’application demande alors à Nominatim une liste de résultats détaillés. Le professeur demande de ne pas interroger ce service à chaque frappe.

Sur la **carte**, maintiens le clic une demi-seconde pour choisir un point. L’application affiche ses coordonnées. Au départ, la carte montre Orléans, mais aucune ville n’est sélectionnée.

## À quoi sert chaque fichier ?

On utilise **MVVM** pour séparer les données (Model), l’affichage (View) et la gestion des actions (ViewModel).

| Fichier | Rôle |
|---|---|
| [ClimatApp.swift](ClimatSolaire/ClimatApp.swift) | Démarre l’application et crée le ViewModel partagé. |
| [Place.swift](ClimatSolaire/Models/Place.swift) | Contient le nom et les coordonnées du lieu. |
| [MainTabView.swift](ClimatSolaire/Views/MainTabView.swift) | Affiche les quatre onglets et le lieu choisi. |
| [SectionHome.swift](ClimatSolaire/Views/SectionHome.swift) | Affiche la carte bleu ciel et les boutons de choix du lieu. |
| [PlaceSearchView.swift](ClimatSolaire/Views/PlaceSearchView.swift) | Affiche la barre de recherche et les résultats. |
| [PlaceMap.swift](ClimatSolaire/Views/PlaceMap.swift) | Transforme un appui sur la carte en coordonnées. |
| [PlaceViewModel.swift](ClimatSolaire/ViewModels/PlaceViewModel.swift) | Gère la recherche, les erreurs et la sélection du lieu. |
| [PlaceSuggestions.swift](ClimatSolaire/Services/PlaceSuggestions.swift) | Demande des suggestions à Apple Plans pendant la saisie. |
| [NominatimService.swift](ClimatSolaire/Services/NominatimService.swift) | Cherche les lieux quand on valide le texte. |

## Le bloc à savoir expliquer à l’oral

Dans `PlaceViewModel.swift`, les trois façons de choisir un lieu finissent par appeler cette fonction.

```swift
func select(_ choice: Place) {
    place = choice
    showSearch = false
    showMap = false
}
```

Elle garde le lieu choisi et ferme la recherche ou la carte. Grâce à `@Observable`, SwiftUI met à jour les écrans qui utilisent ce lieu. La sélection est conservée jusqu’à la fermeture de l’application.

## À tester ensemble dans Xcode

- **⌘R** lance l’application. Choisissez Paris, changez d’onglet puis choisissez un autre lieu sur la carte.
- **⌘U** lance [le test automatique](ClimatSolaireUITests/NavigationTests.swift). Il vérifie l’ouverture et la fermeture de la recherche ainsi que les quatre onglets.

**Pour réviser à deux**, l’un fait la démonstration et l’autre explique pourquoi Paris reste sélectionné. Puis inversez les rôles.

## Climat — Ce qu’on vient d’ajouter

[SectionHome.swift](ClimatSolaire/Views/SectionHome.swift) affiche l’accueil tant qu’on n’a choisi aucun lieu. Une fois le lieu choisi, [ClimateView.swift](ClimatSolaire/Views/ClimateView.swift) demande au ViewModel de charger les températures avec `.task`.

Le `switch` choisit ce que l’on voit selon l’état du chargement. En cas d’erreur, « Réessayer » relance la demande. Quand les données arrivent, `summary` affiche l’écart entre deux périodes de dix ans et `graph` trace toutes les années. Touche ou parcours la courbe pour lire une année et sa température dans la bulle. La ligne verticale indique le point choisi. Le menu « Modifier » permet de changer de lieu.

### Exemple avec Paris

1. On a enregistré [la réponse de la NASA](ClimatSolaireTests/ParisT2M.json) pour tester le code sans Internet.
2. [ClimateData.swift](ClimatSolaire/Models/ClimateData.swift) lit les températures à deux mètres du sol (`T2M`). La clé `198101` désigne janvier 1981 et `198113` la moyenne annuelle, soit **9,75 °C**.
3. Dans `annualTemperatures(in:)`, `map` parcourt les années et ajoute le suffixe `13` à chacune pour retrouver sa moyenne. On obtient 45 températures dans l’ordre, de 1981 à 2025.

**Pourquoi vérifier les valeurs ?** Une température de −5,2 °C est possible. Dans ce fichier, −999 signifie que la donnée manque. Le code signale l’année concernée pour éviter de fausser le calcul.

### Comment vérifier dans Xcode ?

Appuie sur **⌘U** et ouvre [ClimateDataTests.swift](ClimatSolaireTests/ClimateDataTests.swift). Les quatre tests ont réussi.

| Test | Ce qu’on vérifie |
|---|---|
| Paris | Les 45 années sont dans l’ordre. On retrouve 9,75 °C en 1981 et 11,89 °C en 2025. |
| Température négative | On garde la moyenne annuelle de −5,2 °C et on ignore la valeur de janvier. |
| Année absente | Si la moyenne de 1982 manque, le code signale 1982. |
| Valeur −999 | Le code signale une donnée manquante. |

**À retenir pour l’oral.** Pour estimer le réchauffement, on compare deux périodes de dix ans afin de limiter l’effet d’une année exceptionnelle. Notre essai hors de l’application avec [les données de Paris](https://power.larc.nasa.gov/api/temporal/monthly/point?parameters=T2M&community=RE&longitude=2.3522&latitude=48.8566&start=1981&end=2025&format=JSON) donne 11,63 °C (2016–2025) − 10,03 °C (1981–1990) = **+1,60 °C**.

## Comment récupérer les températures d’un lieu ?

[NASAPowerService.swift](ClimatSolaire/Services/NASAPowerService.swift) prépare une requête avec les coordonnées du lieu et les années de 1981 à la dernière année complète. En 2026, il s’arrête donc à 2025. Avec `try await`, il attend la réponse sans bloquer l’écran. Si la NASA répond avec le statut HTTP 200, le service confie le JSON à `ClimateData` et renvoie les moyennes annuelles.

[Les deux tests du service](ClimatSolaireTests/NASAPowerServiceTests.swift) remplacent Internet par une réponse locale. Le premier vérifie la requête et les 45 températures de Paris. Le second simule un serveur indisponible (HTTP 503) et vérifie que le service signale une erreur.

## Calcul du réchauffement

[ClimateCalculator.swift](ClimatSolaire/Utilities/ClimateCalculator.swift) reçoit les températures dans l’ordre. Il vérifie qu’il y a au moins 20 années consécutives pour comparer deux périodes distinctes. `prefix(10)` prend les dix premières années et `suffix(10)` les dix dernières. Pour chaque groupe, `reduce` additionne les températures, puis on divise par 10.

On soustrait la moyenne ancienne de la moyenne récente. À Paris, 11,633 − 10,030 = **+1,603 °C**. Un résultat négatif indique un refroidissement. On arrondit seulement à l’affichage. [Les tests](ClimatSolaireTests/ClimateCalculatorTests.swift) vérifient aussi les séries incomplètes.

## Qui coordonne le climat ?

[ClimateViewModel.swift](ClimatSolaire/ViewModels/ClimateViewModel.swift) reçoit un lieu, demande ses températures au service NASA et les donne au calculateur. Il prépare quatre états pour l’écran : attente d’un lieu, chargement, résultats ou erreur.

Si on passe de Paris à Lyon, chaque demande a son propre identifiant. Seule la dernière peut modifier le résultat. En cas d’erreur, `retry()` relance la demande pour le lieu mémorisé. [Les tests](ClimatSolaireTests/ClimateViewModelTests.swift) simulent ces situations sans Internet.

## Cache NASA et graphique interactif

Dans ClimateView, la courbe bleue relie les températures. AreaMark colore la zone dessous. Un appui ou un glissement change selectedYear. RuleMark trace la verticale, PointMark indique la mesure et annotation affiche l’année et la température. Les axes couvrent les années de la série. La carte compare les deux périodes sans arrondir les données avant le calcul.

Le service partagé NASAPowerService.shared garde jusqu’à 50 réponses en mémoire dans NSCache. La clé est l’URL complète, donc Paris et Lyon, deux périodes ou deux paramètres restent distincts. La fonction monthly vérifie le statut HTTP et décode la réponse avant de la stocker. Si la même URL revient, elle réutilise le JSON et renvoie fromCache à true. Le ViewModel transmet ce témoin à CacheNotice qui indique le cache pendant 1,5 seconde. Le système peut vider cette mémoire. Elle disparaît à la fermeture du processus.

Pour réviser, suivre les quatre appels de PowerCacheTests. Le deuxième réutilise le premier. Les deux autres changent le lieu ou le paramètre, soit trois appels réseau simulés pour quatre demandes.

## Solaire — des données au calcul

1. Dans NASAPowerService.swift, solar réutilise monthly avec le paramètre ALLSKY_SFC_SW_DWN et les dix dernières années complètes. On prend une décennie pour atténuer les variations météo. La réponse de Paris (2016–2025) est conservée dans [ParisSolar.json](ClimatSolaireTests/ParisSolar.json).
2. [SolarData.swift](ClimatSolaire/Models/SolarData.swift) décode les dictionnaires. La NASA donne l’énergie reçue au sol par une surface horizontale, nuages compris, en kWh/m² par jour moyen du mois. Pour chaque clé AAAAMM, multiplier par le nombre réel de jours de ce mois, puis moyenner chaque mois sur dix ans. Février 2024 compte 29 jours. On ignore le suffixe 13 pour éviter un double comptage. Une unité inattendue ou un mois absent invalide la série.
3. [SolarCalculator.swift](ClimatSolaire/Utilities/SolarCalculator.swift) convertit une surface en puissance à 1 kW/m² de référence. Exemple : 15 m² × 20 % × 1 kW/m² = 3 kWc. Si on connaît déjà la puissance, on ne multiplie pas une seconde fois par le rendement. Chaque mois, production = irradiation × puissance crête / éclairement de référence × 0,80. Le ratio de performance de 80 % représente les pertes globales estimées (température, onduleur, câbles). Ce sont des hypothèses pédagogiques pour un toit horizontal, sans prise en compte des ombres locales.
4. [SolarTests.swift](ClimatSolaireTests/SolarTests.swift) vérifie que les deux modes donnent le même résultat et que les valeurs invalides sont rejetées.

### Vérification demandée avec PVGIS

Paris (48,8566 N, 2,3522 E), toit horizontal, 3 kWc. [NASA POWER](https://power.larc.nasa.gov/api/temporal/monthly/point?parameters=ALLSKY_SFC_SW_DWN&community=RE&longitude=2.3522&latitude=48.8566&start=2016&end=2025&format=JSON) donne 1 241,65 kWh/m²/an. Notre estimation vaut 2 979,95 kWh/an. [PVGIS](https://re.jrc.ec.europa.eu/api/v5_3/PVcalc?lat=48.8566&lon=2.3522&peakpower=3&loss=14&angle=0&aspect=0&outputformat=json) donne 2 850,15 kWh/an, notre estimation dépasse donc PVGIS de 4,6 %. Voir [la réponse enregistrée](Documentation/ParisPVGIS.json), outputs.totals.fixed.E_y. PVGIS utilise SARAH3 sur 2005–2023, 14 % de pertes système en entrée et des pertes physiques supplémentaires (21,43 % au total). Les données météo, périodes et modèles diffèrent. On vérifie l’ordre de grandeur, sans garantir une production réelle.

## Solaire — saisie et état de l’écran

[SolarViewModel.swift](ClimatSolaire/ViewModels/SolarViewModel.swift) conserve séparément la puissance et la surface pour retrouver le texte en changeant de mode. Les valeurs initiales de 3 kWc et 15 m² sont des exemples équivalents. size accepte le point et la virgule, refuse les valeurs vides, négatives ou nulles. load passe par loading, puis ready ou failed. Un UUID empêche une vieille réponse de remplacer la nouvelle. La ressource météo reste en mémoire quand on modifie la taille.

Pour Wail, production(for: place) retourne un SolarProduction avec peakKW, monthlyKWh et annualKWh. Si le lieu courant diffère des coordonnées chargées ou si la saisie est invalide, le résultat est nil. Ne jamais remplacer nil par une production nulle. Proposer alors de renseigner la partie solaire. Les tests SolarViewModelTests simulent une série de dix ans et vérifient que doubler la puissance double la production sans nouvel appel réseau.
