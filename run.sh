#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
id=$(xcrun simctl list devices available | awk '/^-- iOS / {ios=$3} /iPhone/ && ios+0>=17 {if(match($0, /[A-F0-9-]{36}/)){id=substr($0,RSTART,RLENGTH); if(/Booted/ || ios=="18.5") exit}} END {print id}')
[[ -n "$id" ]] || { echo "Crée un simulateur iPhone sous iOS 17 ou plus dans Xcode."; exit 1; }
xcodebuild -quiet -project ClimatSolaire.xcodeproj -scheme ClimatSolaire -configuration Debug -destination "id=$id" -derivedDataPath build build
xcrun simctl bootstatus "$id" -b
open -a Simulator --args -CurrentDeviceUDID "$id"
xcrun simctl install "$id" build/Build/Products/Debug-iphonesimulator/ClimatSolaire.app
xcrun simctl launch --terminate-running-process "$id" fr.houssamwail.ClimatSolaire
