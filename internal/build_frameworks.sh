#!/bin/bash
# Appier internal: rebuilds everything in Frameworks/. Not shipped to customers (.gitattributes).
#
# Sources are exported with `git archive`, so the source checkouts are never touched.
# Override any *_REPO / *_REF / *_VERSION below through the environment.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ADS_ROOT="$(dirname "$ROOT")"
ADS_REPO="${ADS_REPO:-$ADS_ROOT/appier-ads-ios}"
ADS_REF="${ADS_REF:-c264363}"                 # Johnson/MT-9862-banner-standalone: public banner and interstitial API
ADAPTER_REPO="${ADAPTER_REPO:-$ADS_ROOT/appier-ads-ios-applovin-mediation}"
ADAPTER_REF="${ADAPTER_REF:-be41301}"         # Johnson/MT-10092-applovin-13-7-1
AISTRA_REPO="${AISTRA_REPO:-$ADS_ROOT/ads-aistra-ios}"
AISTRA_REF="${AISTRA_REF:-2.1.1}"             # the exact version appier-ads-ios pins
APPLOVIN_VERSION="${APPLOVIN_VERSION:-13.7.1}"
APPLOVIN_SHA256="${APPLOVIN_SHA256:-ab8487cd0506da4d9b48c8f38b8e1186937a1308377973eb252f0f4d6bab30c8}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
OUT="$WORK/out"
mkdir -p "$OUT"

export_source() { # repo ref destination
    mkdir -p "$3"
    git -C "$1" archive "$2" | tar -x -C "$3"
}

archive_xcframework() { # project scheme
    local sdk args=()
    for sdk in iphoneos iphonesimulator; do
        xcodebuild archive -quiet -project "$1" -scheme "$2" -configuration Release \
            -sdk "$sdk" -destination "generic/platform=$([ $sdk = iphoneos ] && echo iOS || echo 'iOS Simulator')" \
            -archivePath "$WORK/$2-$sdk" -derivedDataPath "$WORK/dd-$2" \
            SKIP_INSTALL=NO CODE_SIGNING_ALLOWED=NO
        args+=(-framework "$WORK/$2-$sdk.xcarchive/Products/Library/Frameworks/$2.framework")
        mkdir -p "$ROOT/internal/dSYMs/$sdk"
        rsync -a --delete "$WORK/$2-$sdk.xcarchive/dSYMs/$2.framework.dSYM" "$ROOT/internal/dSYMs/$sdk/"
    done
    xcodebuild -create-xcframework "${args[@]}" -output "$OUT/$2.xcframework"
}

echo "== AppLovinSDK $APPLOVIN_VERSION (AppLovin's official download)"
curl -fsSL -o "$WORK/applovin.zip" \
    "https://artifacts.applovin.com/ios/com/applovin/applovin-sdk/AppLovinSDK-$APPLOVIN_VERSION.xcframework.zip"
echo "$APPLOVIN_SHA256  $WORK/applovin.zip" | shasum -a 256 -c -
unzip -q "$WORK/applovin.zip" -d "$WORK/applovin"
cp -R "$(find "$WORK/applovin" -name AppLovinSDK.xcframework -type d | head -1)" "$OUT/"

echo "== Aistra $AISTRA_REF (public release)"
export_source "$AISTRA_REPO" "$AISTRA_REF" "$WORK/aistra"
cp -R "$WORK/aistra/Aistra.xcframework" "$OUT/"

echo "== AppierAds $ADS_REF"
export_source "$ADS_REPO" "$ADS_REF" "$WORK/ads"
(cd "$WORK/ads" && cp Dependencies/spm.yml Dependencies/active.yml && xcodegen generate --quiet --spec project.yml)
archive_xcframework "$WORK/ads/AppierAdsSdk.xcodeproj" AppierAds

echo "== AppierAdsApplovinMediation $ADAPTER_REF"
export_source "$ADAPTER_REPO" "$ADAPTER_REF" "$WORK/adapter-src"
mkdir -p "$WORK/adapter/Deps"
cp -R "$WORK/adapter-src/AppierAdsApplovinMediation/Classes" "$WORK/adapter/Classes"
cp -R "$OUT"/*.xcframework "$WORK/adapter/Deps/"
cp "$ROOT/internal/adapter-project.yml" "$WORK/adapter/project.yml"
echo '#import <AppierAdsApplovinMediation/AppierMediationAdapter.h>' > "$WORK/adapter/AppierAdsApplovinMediation.h"
ADAPTER_VERSION="$(sed -n 's/#define ADAPTER_VERSION @"\(.*\)"/\1/p' "$WORK/adapter/Classes/AppierMediationAdapter.m")"
export ADAPTER_VERSION
(cd "$WORK/adapter" && xcodegen generate --quiet)
# The shared scheme XcodeGen would need is the auto-created one, named after the target.
archive_xcframework "$WORK/adapter/AppierAdsApplovinMediation.xcodeproj" AppierAdsApplovinMediation

mkdir -p "$ROOT/Frameworks"
for name in AppLovinSDK Aistra AppierAds AppierAdsApplovinMediation; do
    rsync -a --delete "$OUT/$name.xcframework" "$ROOT/Frameworks/"
done

ads_version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$OUT/AppierAds.xcframework/ios-arm64/AppierAds.framework/Info.plist")"
cat > "$ROOT/Frameworks/VERSIONS.md" <<EOF
# Bundled frameworks

| Framework | Version | Build |
| --------- | ------- | ----- |
| AppLovinSDK | $APPLOVIN_VERSION | AppLovin's official release |
| Aistra | $AISTRA_REF | public release |
| AppierAds | $ads_version | pre-release, $(git -C "$ADS_REPO" rev-parse --short "$ADS_REF") |
| AppierAdsApplovinMediation | $ADAPTER_VERSION | pre-release, $(git -C "$ADAPTER_REPO" rev-parse --short "$ADAPTER_REF") |
EOF
cat "$ROOT/Frameworks/VERSIONS.md"
