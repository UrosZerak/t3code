#!/usr/bin/env bash
# Usage: build.sh <where to copy the .app>  (run from apps/mobile)
set -euo pipefail
xcodebuild \
  -workspace ios/T3Code.xcworkspace \
  -scheme T3Code \
  -configuration Release \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO \
  build 2>&1 | tail -300
mkdir -p "$(dirname "$1")"
rm -rf "$1"
cp -R build/Build/Products/Release-iphonesimulator/T3Code.app "$1"
