import UIKit

final class SettingsViewController: UIViewController {
    private let context: SecureChatAppContext

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let settingsCardTitleLabel = UILabel()

    private let feedbackLabel = UILabel()

    private let languageControl = UISegmentedControl(items: ["", ""])
    private let autoReadSwitch = UISwitch()
    private let clearOnBackgroundSwitch = UISwitch()
    private let displayModeControl = UISegmentedControl(items: ["", "", ""])
    private let timeoutStepper = UIStepper()
    private let timeoutLabel = UILabel()

    init(context: SecureChatAppContext) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
        self.tabBarItem.title = context.localizer.text("Settings")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        applyLocalizedText()
        applySettingsToControls()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleStateChanged),
            name: .secureChatStateDidChange,
            object: context
        )
    }

    private func configureUI() {
        view.backgroundColor = UIColor(red: 0.95, green: 0.96, blue: 0.95, alpha: 1.0)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 12

        feedbackLabel.font = .systemFont(ofSize: 12)
        feedbackLabel.textColor = .secondaryLabel
        feedbackLabel.numberOfLines = 2

        languageControl.addTarget(self, action: #selector(languageChanged), for: .valueChanged)
        displayModeControl.addTarget(self, action: #selector(displayModeChanged), for: .valueChanged)

        autoReadSwitch.addTarget(self, action: #selector(switchChanged), for: .valueChanged)
        clearOnBackgroundSwitch.addTarget(self, action: #selector(switchChanged), for: .valueChanged)

        timeoutStepper.minimumValue = 15
        timeoutStepper.maximumValue = 300
        timeoutStepper.stepValue = 15
        timeoutStepper.addTarget(self, action: #selector(timeoutChanged), for: .valueChanged)

        timeoutLabel.font = .systemFont(ofSize: 13)

        settingsCardTitleLabel.font = .systemFont(ofSize: 16, weight: .bold)

        let card = makeCard(
            titleLabel: settingsCardTitleLabel,
            views: [
                makeRow(title: context.localizer.text("Language"), trailing: languageControl),
                makeRow(title: context.localizer.text("Auto Read Clipboard"), trailing: autoReadSwitch),
                makeRow(title: context.localizer.text("Clear On Background"), trailing: clearOnBackgroundSwitch),
                makeCaption(context.localizer.text("Plaintext Display")),
                displayModeControl,
                makeRow(title: context.localizer.text("Timeout"), trailing: timeoutStepper),
                timeoutLabel
            ]
        )

        stack.addArrangedSubview(card)
        stack.addArrangedSubview(feedbackLabel)

        view.addSubview(scrollView)
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -24)
        ])
    }

    private func makeCard(titleLabel: UILabel, views: [UIView]) -> UIView {
        let cardStack = UIStackView(arrangedSubviews: [titleLabel] + views)
        cardStack.axis = .vertical
        cardStack.spacing = 10
        cardStack.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.backgroundColor = .white
        container.layer.cornerRadius = 14
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor.separator.cgColor
        container.addSubview(cardStack)

        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            cardStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            cardStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            cardStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12)
        ])

        return container
    }

    private func makeRow(title: String, trailing: UIView) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 16)

        let row = UIStackView(arrangedSubviews: [label, UIView(), trailing])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        return row
    }

    private func makeCaption(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 12)
        label.textColor = .secondaryLabel
        return label
    }

    private func applyLocalizedText() {
        title = context.localizer.text("Settings")
        settingsCardTitleLabel.text = context.localizer.text("Settings")

        languageControl.setTitle(context.localizer.text("中文"), forSegmentAt: 0)
        languageControl.setTitle(context.localizer.text("English"), forSegmentAt: 1)

        displayModeControl.setTitle(context.localizer.text("Always"), forSegmentAt: 0)
        displayModeControl.setTitle(context.localizer.text("Tap"), forSegmentAt: 1)
        displayModeControl.setTitle(context.localizer.text("Hold"), forSegmentAt: 2)

        timeoutLabel.text = context.localizer.format("Auto-clear timeout: %@s", "\(context.settings.clearAfterSeconds)")
    }

    private func applySettingsToControls() {
        autoReadSwitch.isOn = context.settings.autoReadClipboard
        clearOnBackgroundSwitch.isOn = context.settings.clearOnBackground
        displayModeControl.selectedSegmentIndex = context.settings.displayMode.rawValue

        let idx = AppLanguage.allCases.firstIndex(of: context.settings.language) ?? 0
        languageControl.selectedSegmentIndex = idx

        timeoutStepper.value = Double(context.settings.clearAfterSeconds)
        timeoutLabel.text = context.localizer.format("Auto-clear timeout: %@s", "\(context.settings.clearAfterSeconds)")
    }

    private func setFeedback(_ text: String, isError: Bool = false) {
        feedbackLabel.textColor = isError ? .systemRed : .secondaryLabel
        feedbackLabel.text = text
    }

    @objc private func handleStateChanged() {
        applyLocalizedText()
        applySettingsToControls()
    }

    @objc private func switchChanged() {
        context.updateSettings { settings in
            settings.autoReadClipboard = autoReadSwitch.isOn
            settings.clearOnBackground = clearOnBackgroundSwitch.isOn
        }
        setFeedback(context.localizer.text("Settings updated."))
    }

    @objc private func languageChanged() {
        let all = AppLanguage.allCases
        guard languageControl.selectedSegmentIndex >= 0, languageControl.selectedSegmentIndex < all.count else {
            return
        }

        context.updateSettings { settings in
            settings.language = all[languageControl.selectedSegmentIndex]
        }
        applyLocalizedText()
        setFeedback(context.localizer.text("Language switched."))
    }

    @objc private func displayModeChanged() {
        context.updateSettings { settings in
            settings.displayMode = PlaintextDisplayMode(rawValue: displayModeControl.selectedSegmentIndex) ?? .tapToReveal
        }
        setFeedback(context.localizer.text("Settings updated."))
    }

    @objc private func timeoutChanged() {
        context.updateSettings { settings in
            settings.clearAfterSeconds = Int(timeoutStepper.value)
        }
        timeoutLabel.text = context.localizer.format("Auto-clear timeout: %@s", "\(context.settings.clearAfterSeconds)")
        setFeedback(context.localizer.text("Settings updated."))
    }
}
