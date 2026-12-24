import UIKit

final class HomeViewController: UITableViewController {
    private struct Page {
        let title: String
        /// What to fill in when the page cannot be used, or nil when it can.
        let missing: String?
        let make: () -> UIViewController
    }

    private let pages = [
        Page(title: "Banner & MREC", missing: HomeViewController.missingAdUnit([.banner, .mrec]), make: { BannerViewController(title: "Banner & MREC") }),
        Page(title: "Native", missing: HomeViewController.missingAdUnit([.native]), make: { NativeViewController(title: "Native") }),
        Page(title: "Interstitial", missing: HomeViewController.missingAdUnit([.interstitial]), make: { InterstitialViewController(title: "Interstitial") }),
        Page(title: "Interstitial test (without MAX)",
             missing: AppConfiguration.current.testInterstitialZoneID == nil ? "No test zone ID in Config.xcconfig" : nil,
             make: { InterstitialTestViewController(title: "Interstitial test") })
    ]
    private var status: [(name: String, value: String)] = []

    init() { super.init(style: .insetGrouped) }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Appier MAX Sample"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Share log", style: .plain, target: self,
                                                            action: #selector(shareLog))
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: MAXService.didChange, object: nil)
        refresh()
    }

    @objc private func refresh() {
        status = [
            ("MAX", MAXService.shared.state.rawValue),
            ("AppLovin SDK", AppLovinVersion.current),
            ("Appier adapter", MAXService.adapterVersion ?? "Not linked"),
            ("Appier Ads SDK", MAXService.appierSDKVersion ?? "Not linked"),
            ("Bundle ID", Bundle.main.bundleIdentifier ?? "-"),
            ("IDFA", MAXService.advertisingIdentifier ?? "Not available")
        ]
        tableView.reloadData()
    }

    @objc private func shareLog() {
        let header = status.map { "\($0.name): \($0.value)" }.joined(separator: "\n")
        let device = "Device: \(UIDevice.current.model), iOS \(UIDevice.current.systemVersion)"
        let sheet = UIActivityViewController(activityItems: ["\(header)\n\(device)\n\n\(EventLog.shared.fullText)"],
                                             applicationActivities: nil)
        sheet.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(sheet, animated: true)
    }

    // MARK: - Table

    override func numberOfSections(in tableView: UITableView) -> Int { 2 }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "Ad formats" : "Status"
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? pages.count : status.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        if indexPath.section == 0 {
            let page = pages[indexPath.row]
            let isConfigured = page.missing == nil
            cell.textLabel?.text = page.title
            cell.detailTextLabel?.text = page.missing
            cell.textLabel?.textColor = isConfigured ? .label : .secondaryLabel
            cell.accessoryType = isConfigured ? .disclosureIndicator : .none
            cell.selectionStyle = isConfigured ? .default : .none
        } else {
            let row = status[indexPath.row]
            cell.textLabel?.text = row.name
            cell.detailTextLabel?.text = row.value
            cell.detailTextLabel?.numberOfLines = 0
            cell.detailTextLabel?.textColor = .secondaryLabel
            cell.selectionStyle = .none
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section == 0, pages[indexPath.row].missing == nil else { return }
        navigationController?.pushViewController(pages[indexPath.row].make(), animated: true)
    }

    private static func missingAdUnit(_ slots: [AdSlot]) -> String? {
        slots.contains { AppConfiguration.current.adUnitID(for: $0) != nil } ? nil : "No ad unit ID in Config.xcconfig"
    }

    // Long press a status row to copy it, e.g. the IDFA.
    override func tableView(_ tableView: UITableView, contextMenuConfigurationForRowAt indexPath: IndexPath,
                            point: CGPoint) -> UIContextMenuConfiguration? {
        guard indexPath.section == 1 else { return nil }
        let value = status[indexPath.row].value
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in
            UIMenu(children: [UIAction(title: "Copy", image: UIImage(systemName: "doc.on.doc")) { _ in
                UIPasteboard.general.string = value
            }])
        }
    }
}
