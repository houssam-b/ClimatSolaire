# ClimatSolaire — Fiche de révision

## Où en est l’application ?

On peut choisir un lieu et le retrouver dans les quatre onglets **Climat, Solaire, Rentabilité et Feux**. Les calculs et les données de la NASA restent à ajouter.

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

## Premier essai NASA POWER — Paris

On a testé [la requête pour Paris](https://power.larc.nasa.gov/api/temporal/monthly/point?parameters=T2M&community=RE&longitude=2.3522&latitude=48.8566&start=1981&end=2025&format=JSON) en dehors de l’application. Dans le JSON, `properties.parameter.T2M` contient les températures à deux mètres du sol en °C. Pour 1981, `198101` désigne janvier et `198113` la moyenne annuelle. On garde les clés qui finissent par `13` et on vérifie que chaque année est présente et différente de la valeur manquante `-999`.

Sur les 45 années complètes de 1981 à 2025, on compare les dix premières aux dix dernières. Au point étudié, la moyenne passe de 10,03 °C à 11,63 °C, soit **+1,60 °C**. Comparer deux décennies réduit l’influence d’une année exceptionnelle.
