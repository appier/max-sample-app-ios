import Foundation

struct WaterfallEntry {
    enum State { case loaded, failed, notAttempted }
    let networkName: String
    let adapterClassName: String
    let state: State
    let latency: TimeInterval
    let error: String?
}

enum WaterfallSummary {
    static let appierAdapterClassName = "AppierMediationAdapter"

    static func line(_ entry: WaterfallEntry) -> String {
        let result: String
        switch entry.state {
        case .loaded: result = "loaded"
        case .failed: result = "failed (\(entry.error ?? "no error given"))"
        case .notAttempted: return "\(entry.networkName): not called"
        }
        return "\(entry.networkName): \(result), \(Int(entry.latency * 1000)) ms"
    }

    static func appierResult(in entries: [WaterfallEntry]) -> String {
        guard !entries.isEmpty else {
            return "Appier: MAX returned no networks, check the SDK key, ad unit ID and bundle ID"
        }
        guard let appier = entries.first(where: { $0.adapterClassName == appierAdapterClassName }) else {
            return "Appier: not in this ad unit's waterfall, check that it is enabled in the MAX dashboard"
        }
        switch appier.state {
        case .loaded:
            return "Appier: loaded"
        case .failed:
            return "Appier: failed (\(appier.error ?? "no error given"))"
        case .notAttempted:
            let anotherFilled = entries.contains { $0.state == .loaded }
            return "Appier: not called" + (anotherFilled ? ", another network filled first" : "")
        }
    }
}
