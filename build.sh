#!/usr/bin/env bash
# Build Koma for iOS on a Mac. Produces build/ipa/Koma.ipa (unsigned).
# The IPA has to be signed afterwards (Xcode with your Apple ID, or SideStore/AltStore).
set -euo pipefail
cd "$(dirname "$0")"

command -v xcodegen >/dev/null 2>&1 || brew install xcodegen

xcodegen generate

xcodebuild \
  -project Koma.xcodeproj \
  -scheme Koma \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Koma.xcarchive \
  archive \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

mkdir -p build/ipa/Payload
rm -rf build/ipa/Payload/Koma.app
cp -R build/Koma.xcarchive/Products/Applications/Koma.app build/ipa/Payload/
(cd build/ipa && rm -f Koma.ipa && zip -qry Koma.ipa Payload)

echo "IPA: $(pwd)/build/ipa/Koma.ipa"
