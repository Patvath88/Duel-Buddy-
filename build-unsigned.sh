#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v xcodegen >/dev/null || brew install xcodegen
xcodegen generate
xcodebuild -project DuelLP.xcodeproj -scheme DuelLP -configuration Release -destination 'generic/platform=iOS' -derivedDataPath build CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
APP=build/Build/Products/Release-iphoneos/DuelLP.app
test -d "$APP/PlugIns/DuelLPWidget.appex"
mkdir -p dist/Payload
cp -R "$APP" dist/Payload/
(cd dist && zip -qry DuelBuddy-unsigned.ipa Payload)
