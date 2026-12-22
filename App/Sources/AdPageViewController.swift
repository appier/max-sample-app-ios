import AppLovinSDK
import UIKit

enum AppLovinVersion {
    static var current: String { ALSdk.version() }
}

/// Shared layout for the ad pages: the ad and its buttons, then the log of MAX callbacks.
class AdPageViewController: UIViewController {
    private let stack = UIStackView()
    private let logLabel = UILabel()
    private var loadButtons: [UIButton] = []

    init(title: String) {
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never

        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -32),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])

        buildContent()

        logLabel.numberOfLines = 0
        logLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        logLabel.textColor = .secondaryLabel
        logLabel.accessibilityIdentifier = "log"
        stack.addArrangedSubview(logLabel)
        logLabel.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -32).isActive = true

        NotificationCenter.default.addObserver(self, selector: #selector(updateLog), name: EventLog.didChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(updateReadiness),
                                               name: MAXService.didChange, object: nil)
        updateLog()
        updateReadiness()
    }

    /// Adds the page's ads and buttons above the log.
    func buildContent() {}

    func addContent(_ view: UIView) { stack.addArrangedSubview(view) }

    func addHeading(_ text: String) {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .headline)
        addContent(label)
    }

    @discardableResult
    func addButton(_ title: String, action: @escaping () -> Void) -> UIButton {
        let button = ActionButton(title: title, action: action)
        button.accessibilityIdentifier = title
        addContent(button)
        return button
    }

    /// A button that stays disabled until the AppLovin SDK is initialized.
    func addLoadButton(_ title: String, action: @escaping () -> Void) {
        loadButtons.append(addButton(title, action: action))
    }

    @objc private func updateReadiness() {
        loadButtons.forEach { $0.isEnabled = MAXService.shared.state == .ready }
    }

    // MARK: - Log

    func log(_ message: String) { EventLog.shared.add(message, source: title ?? "") }

    func logLoaded(_ ad: MAAd) {
        log("\(ad.format.label) loaded from \(ad.networkName), creative \(ad.creativeIdentifier ?? "-")")
        WaterfallSummary.lines(for: ad.waterfall).forEach { log("  \($0)") }
    }

    func logLoadFailure(_ name: String, _ error: MAError) {
        log("\(name) failed to load: \(WaterfallEntry.describe(error))")
        WaterfallSummary.lines(for: error.waterfall).forEach { log("  \($0)") }
    }

    @objc private func updateLog() { logLabel.text = EventLog.shared.text(source: title ?? "") }
}

/// A filled button that works from iOS 13; `UIButton.Configuration` needs iOS 15.
private final class ActionButton: UIButton {
    private let action: () -> Void

    init(title: String, action: @escaping () -> Void) {
        self.action = action
        super.init(frame: .zero)
        setTitle(title, for: .normal)
        titleLabel?.font = .preferredFont(forTextStyle: .body)
        titleLabel?.adjustsFontForContentSizeCategory = true
        backgroundColor = .systemBlue
        layer.cornerRadius = 8
        heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + 32, height: size.height)
    }

    override var isEnabled: Bool { didSet { alpha = isEnabled ? 1 : 0.4 } }
    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.7 : (isEnabled ? 1 : 0.4) } }

    @objc private func tapped() { action() }
}

extension AdPageViewController: MAAdRevenueDelegate {
    /// MAX pays revenue when it counts the impression.
    func didPayRevenue(for ad: MAAd) { log("\(ad.format.label) impression counted by MAX, from \(ad.networkName)") }
}
