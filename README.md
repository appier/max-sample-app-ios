# Appier MAX Sample

A small iOS app for testing Appier ads through AppLovin MAX. Fill in one file, build an IPA, and
send the IPA to Appier. All SDKs are included; there is nothing to install.

## What you need

- A Mac with Xcode 26 (tested with Xcode 26.3). Xcode 27 also works, but the app it builds needs
  iOS 15 or later
- An Apple Developer account
- A MAX account with Appier set up as a custom network (step 1)

## 1. Check the MAX dashboard

1. In **MAX > Mediation > Manage > Networks**, add a custom network if Appier is not there yet:
   - Network type: **SDK**
   - iOS adapter class name: `AppierMediationAdapter`
2. On each ad unit you want tested, enable the Appier network and enter the **zone ID** from Appier
   as the **Placement ID**. The App ID can stay empty.
3. Give Appier a high CPM on these ad units, so that it is called before other networks.

Use ad units made for testing, not your production ones. Changes in the dashboard can take up to
an hour to apply.

## 2. Fill in `Config.xcconfig`

| Setting | Value |
| ------- | ----- |
| `MAX_SDK_KEY` | Your MAX SDK key |
| `MAX_BANNER_AD_UNIT_ID`, `MAX_MREC_AD_UNIT_ID`, `MAX_NATIVE_AD_UNIT_ID`, `MAX_INTERSTITIAL_AD_UNIT_ID` | At least one. Leave a format blank to skip it |
| `APP_BUNDLE_ID` | The bundle ID the ad units belong to in MAX |
| `APPLE_TEAM_ID` | Your 10-character Apple team ID |

If `APP_BUNDLE_ID` is the ID of an app in the App Store, this sample replaces that app on the test
device.

## 3. Build the IPA

Add the device UDIDs you received from Appier to your Apple Developer account
(**Certificates, Identifiers & Profiles > Devices**). Then run:

```bash
./scripts/build_ipa.sh
```

The result is `build/AppierMAXSample.ipa`. Send this file to Appier.

The script signs with the Apple account you are signed in to in Xcode (**Settings > Accounts**).
To build with an enterprise account, run `./scripts/build_ipa.sh enterprise`; no UDIDs are needed.
You can also open `AppierMAXSample.xcodeproj` and use **Product > Archive**.

## Optional: check it first

Run the app on your own device, open a format and tap **Load**. The log lists every network MAX
called, then the result for Appier:

| Log line | Meaning |
| -------- | ------- |
| `Appier: loaded` | Working |
| `Appier: failed (…)` | Appier was called but returned no ad. Still fine to send |
| `Appier: not called, another network filled first` | Raise Appier's CPM on the ad unit |
| `Appier: not in this ad unit's waterfall, …` | Appier is not enabled on the ad unit, or the change has not applied yet |
| `Appier: MAX returned no networks, …` | The SDK key, ad unit ID or bundle ID is wrong, or the ad unit is new and not live yet |

**Interstitial test (without MAX)** loads an Appier test interstitial directly, so it works with no MAX
key or ad unit. If it shows an ad but the Interstitial page does not, check the MAX dashboard.

## Your key and IDs

The app never shows or logs the SDK key, and shows only the last 4 characters of ad unit IDs. Both
are still stored inside the IPA, as in any app that uses MAX, so someone who unpacks the file could
read them. The Appier SDK also sends the ad unit ID with each ad request. Using ad units made
for testing keeps your production setup separate.

## Included SDKs

See [Frameworks/VERSIONS.md](Frameworks/VERSIONS.md). The app needs iOS 13 or later when
built with Xcode 26.
