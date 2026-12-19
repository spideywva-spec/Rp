import UIKit

/// Local-only UI component. It does not inspect or modify another process.
public final class BRDiagnosticOverlayViewController: UIViewController {
    private let panel = UIStackView()
    private let statusLabel = UILabel()
    private let detailsLabel = UILabel()
    private let collapseButton = UIButton(type: .system)
    private var isCollapsed = false

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        panel.axis = .vertical
        panel.spacing = 8
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        panel.layer.cornerRadius = 12
        panel.layer.borderWidth = 1
        panel.layer.borderColor = UIColor.systemBlue.cgColor
        panel.isLayoutMarginsRelativeArrangement = true
        panel.layoutMargins = UIEdgeInsets(top: 12, left: 14, bottom: 12, right: 14)

        let heading = UILabel()
        heading.text = "BR DIAGNOSTICS"
        heading.font = .systemFont(ofSize: 13, weight: .bold)
        heading.textColor = .systemBlue

        statusLabel.text = "Overlay module loaded"
        statusLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        statusLabel.textColor = .white

        detailsLabel.text = "Mode: local UI only\nGame memory: not accessed\nNetwork: not inspected"
        detailsLabel.numberOfLines = 0
        detailsLabel.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
        detailsLabel.textColor = UIColor.white.withAlphaComponent(0.82)

        collapseButton.setTitle("Hide details", for: .normal)
        collapseButton.contentHorizontalAlignment = .leading
        collapseButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .medium)
        collapseButton.addTarget(self, action: #selector(toggleDetails), for: .touchUpInside)

        [heading, statusLabel, detailsLabel, collapseButton].forEach(panel.addArrangedSubview)
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            panel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            panel.widthAnchor.constraint(lessThanOrEqualToConstant: 260)
        ])
    }

    @objc private func toggleDetails() {
        isCollapsed.toggle()
        detailsLabel.isHidden = isCollapsed
        collapseButton.setTitle(isCollapsed ? "Show details" : "Hide details", for: .normal)
    }

    /// The host app may provide its own non-sensitive local status.
    public func setStatus(_ status: String) {
        statusLabel.text = status
    }
}
