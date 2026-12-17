#!/bin/bash
# Builds build/AppierMAXSample.ipa from the values in Config.xcconfig.
#
# Usage: ./scripts/build_ipa.sh [ad-hoc|development|enterprise]     (default: ad-hoc)
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-ad-hoc}" in
    ad-hoc) method=release-testing ;;
    development) method=debugging ;;
    enterprise) method=enterprise ;;
    *) echo "Usage: $0 [ad-hoc|development|enterprise]" >&2; exit 2 ;;
esac

setting() { sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" Config.xcconfig | tail -1 | sed 's/[[:space:]]*$//'; }

missing=0
for name in MAX_SDK_KEY APP_BUNDLE_ID APPLE_TEAM_ID; do
    if [ -z "$(setting "$name")" ]; then echo "error: $name is empty in Config.xcconfig" >&2; missing=1; fi
done
if [ -z "$(setting MAX_BANNER_AD_UNIT_ID)$(setting MAX_MREC_AD_UNIT_ID)$(setting MAX_NATIVE_AD_UNIT_ID)$(setting MAX_INTERSTITIAL_AD_UNIT_ID)" ]; then
    echo "error: no ad unit ID is set in Config.xcconfig" >&2; missing=1
fi
[ "$missing" -eq 0 ] || exit 1

rm -rf build
mkdir -p build
cat > build/ExportOptions.plist <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key><string>$method</string>
    <key>signingStyle</key><string>automatic</string>
    <key>teamID</key><string>$(setting APPLE_TEAM_ID)</string>
</dict>
</plist>
EOF

echo "Archiving..."
xcodebuild archive -quiet -project AppierMAXSample.xcodeproj -scheme AppierMAXSample \
    -destination "generic/platform=iOS" -archivePath build/AppierMAXSample.xcarchive -allowProvisioningUpdates
echo "Exporting ($method)..."
xcodebuild -exportArchive -quiet -archivePath build/AppierMAXSample.xcarchive \
    -exportOptionsPlist build/ExportOptions.plist -exportPath build -allowProvisioningUpdates

echo "Done: $(pwd)/build/AppierMAXSample.ipa"
