import AppLovinSDK

extension WaterfallSummary {
    /// One line per network MAX tried, then the Appier result. Network credentials are left out on
    /// purpose: they belong to the MAX account owner.
    static func lines(for waterfall: MAAdWaterfallInfo?) -> [String] {
        let entries = (waterfall?.networkResponses ?? []).map(WaterfallEntry.init)
        return entries.map(line) + [appierResult(in: entries)]
    }
}

extension WaterfallEntry {
    init(_ response: MANetworkResponseInfo) {
        let state: State
        switch response.adLoadState {
        case .adLoaded: state = .loaded
        case .adFailedToLoad: state = .failed
        default: state = .notAttempted
        }
        self.init(networkName: response.mediatedNetwork.name,
                  adapterClassName: response.mediatedNetwork.adapterClassName,
                  state: state,
                  latency: response.latency,
                  error: response.error.map(Self.describe))
    }

    static func describe(_ error: MAError) -> String {
        var text = "\(error.code.rawValue) \(error.message)"
        if !error.mediatedNetworkErrorMessage.isEmpty {
            text += "; network: \(error.mediatedNetworkErrorCode) \(error.mediatedNetworkErrorMessage)"
        }
        return text
    }
}
