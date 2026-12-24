import XCTest
@testable import AppierMAXSample

final class ConfigurationTests: XCTestCase {
    func testReadsKeyAndAdUnits() {
        let config = AppConfiguration(info: ["MAX_SDK_KEY": "key-123456", "MAX_BANNER_AD_UNIT_ID": "banner-id"])
        XCTAssertEqual(config.sdkKey, "key-123456")
        XCTAssertEqual(config.adUnitID(for: .banner), "banner-id")
    }

    func testBlankAndMissingValuesAreNotConfigured() {
        let config = AppConfiguration(info: ["MAX_SDK_KEY": "  ", "MAX_BANNER_AD_UNIT_ID": ""])
        XCTAssertNil(config.sdkKey)
        XCTAssertNil(config.adUnitID(for: .banner))
        XCTAssertNil(config.adUnitID(for: .native))
    }

    func testReadsTestInterstitialZone() {
        XCTAssertEqual(AppConfiguration(info: ["APPIER_TEST_INTERSTITIAL_ZONE_ID": "6242"]).testInterstitialZoneID, "6242")
        XCTAssertNil(AppConfiguration(info: ["APPIER_TEST_INTERSTITIAL_ZONE_ID": ""]).testInterstitialZoneID)
    }

    func testBundledConfigurationHasATestInterstitialZone() {
        // The test host is the app, so this covers Config.xcconfig and Info.plist too.
        XCTAssertNotNil(AppConfiguration.current.testInterstitialZoneID)
    }

    func testStripsQuotesAndSpacesPastedAroundAValue() {
        let config = AppConfiguration(info: ["MAX_SDK_KEY": " \"key-123456\" ", "MAX_NATIVE_AD_UNIT_ID": "\"\""])
        XCTAssertEqual(config.sdkKey, "key-123456")
        XCTAssertNil(config.adUnitID(for: .native))
    }

    func testRedactsKeyAndAdUnitIDsInText() {
        let config = AppConfiguration(info: ["MAX_SDK_KEY": "secretkey9999", "MAX_BANNER_AD_UNIT_ID": "abcdef1234"])
        let text = config.redact("unit abcdef1234 failed for key secretkey9999")
        XCTAssertEqual(text, "unit ••••1234 failed for key [SDK key]")
    }

    func testRedactingDoesNotExposeShortIDs() {
        let config = AppConfiguration(info: ["MAX_BANNER_AD_UNIT_ID": "abcd"])
        XCTAssertEqual(config.redact("unit abcd"), "unit ••••")
    }
}

final class WaterfallSummaryTests: XCTestCase {
    private func entry(_ adapter: String, _ state: WaterfallEntry.State, error: String? = nil) -> WaterfallEntry {
        WaterfallEntry(networkName: "Net", adapterClassName: adapter, state: state, latency: 0.25, error: error)
    }

    func testAppierLoaded() {
        let entries = [entry("ALAppLovin", .failed, error: "x"), entry("AppierMediationAdapter", .loaded)]
        XCTAssertEqual(WaterfallSummary.appierResult(in: entries), "Appier: loaded")
    }

    func testAppierFailureCarriesItsOwnError() {
        let entries = [entry("ALAppLovin", .loaded), entry("AppierMediationAdapter", .failed, error: "204 No Fill")]
        XCTAssertEqual(WaterfallSummary.appierResult(in: entries), "Appier: failed (204 No Fill)")
    }

    func testAppierNotAttemptedBecauseAnotherNetworkWon() {
        let entries = [entry("ALAppLovin", .loaded), entry("AppierMediationAdapter", .notAttempted)]
        XCTAssertEqual(WaterfallSummary.appierResult(in: entries), "Appier: not called, another network filled first")
    }

    func testAppierMissingFromWaterfall() {
        let expected = "Appier: not in this ad unit's waterfall, check that it is enabled in the MAX dashboard"
        XCTAssertEqual(WaterfallSummary.appierResult(in: [entry("ALAppLovin", .loaded)]), expected)
    }

    func testEmptyWaterfallPointsAtTheConfiguration() {
        XCTAssertEqual(WaterfallSummary.appierResult(in: []),
                       "Appier: MAX returned no networks, check the SDK key, ad unit ID and bundle ID")
    }
}
