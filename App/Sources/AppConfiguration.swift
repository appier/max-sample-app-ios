import Foundation

enum AdSlot: String, CaseIterable {
    case banner = "MAX_BANNER_AD_UNIT_ID"
    case mrec = "MAX_MREC_AD_UNIT_ID"
    case native = "MAX_NATIVE_AD_UNIT_ID"
    case interstitial = "MAX_INTERSTITIAL_AD_UNIT_ID"
}

/// The values from Config.xcconfig, which reach the app through Info.plist under the same names.
struct AppConfiguration {
    static let current = AppConfiguration(info: Bundle.main.infoDictionary ?? [:])

    let sdkKey: String?
    /// Loaded without MAX by the Interstitial test page.
    let testInterstitialZoneID: String?
    private let adUnitIDs: [AdSlot: String]

    init(info: [String: Any]) {
        func value(_ key: String) -> String? {
            // Quotes are not xcconfig syntax, so a quoted value arrives with them.
            let text = (info[key] as? String ?? "").trimmingCharacters(in: CharacterSet(charactersIn: " \t\""))
            return text.isEmpty ? nil : text
        }
        sdkKey = value("MAX_SDK_KEY")
        testInterstitialZoneID = value("APPIER_TEST_INTERSTITIAL_ZONE_ID")
        adUnitIDs = Dictionary(uniqueKeysWithValues: AdSlot.allCases.compactMap { slot in
            value(slot.rawValue).map { (slot, $0) }
        })
    }

    func adUnitID(for slot: AdSlot) -> String? { adUnitIDs[slot] }

    /// Hides the SDK key entirely and every ad unit ID except its last 4 characters.
    func redact(_ text: String) -> String {
        var result = text
        if let sdkKey { result = result.replacingOccurrences(of: sdkKey, with: "[SDK key]") }
        for id in adUnitIDs.values {
            result = result.replacingOccurrences(of: id, with: "••••" + (id.count > 8 ? id.suffix(4) : ""))
        }
        return result
    }
}
