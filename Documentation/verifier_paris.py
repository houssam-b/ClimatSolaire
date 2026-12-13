"""Vérification indépendante des valeurs de Paris, hors ligne, avec Python 3."""
import calendar
import json
from pathlib import Path
from statistics import mean

root = Path(__file__).resolve().parents[1]
tests = root / "ClimatSolaireTests"


def observations(file, parameter):
    data = json.loads((tests / file).read_text(encoding="utf-8"))
    values = data["properties"]["parameter"][parameter]
    return {key: value for key, value in values.items() if value != data["header"]["fill_value"]}


climate = observations("ParisT2M.json", "T2M")
annual = [climate[f"{year}13"] for year in range(1981, 2026)]
change = mean(annual[-10:]) - mean(annual[:10])
sun = observations("ParisSolar.json", "ALLSKY_SFC_SW_DWN")
monthly = [
    mean(sun[f"{year}{month:02d}"] * calendar.monthrange(year, month)[1]
         for year in range(2016, 2026))
    for month in range(1, 13)
]
production = sum(monthly) * 3 * 0.80
pvgis = json.loads((root / "Documentation/ParisPVGIS.json").read_text(encoding="utf-8"))
reference = pvgis["outputs"]["totals"]["fixed"]["E_y"]
print(f"Paris, variation entre les deux décennies = {change:+.3f} °C")
print(f"Installation de 3 kWc = {production:.2f} kWh/an")
print(f"PVGIS = {reference:.2f} kWh/an, écart = {(production/reference - 1)*100:+.2f} %")
assert round(change, 3) == 1.603
assert round(production, 2) == 2979.95
assert round(reference, 2) == 2850.15
