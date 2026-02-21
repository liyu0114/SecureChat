import UIKit

private final class SessionRowView: UIView {
    var onSelect: (() -> Void)?
    var onToggleEnabled: ((Bool) -> Void)?

    private let titleLabel = UILabel()
    private let selectButton = UIButton(type: .system)
    private let enabledSwitch = UISwitch()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configureUI() {
        titleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        titleLabel.numberOfLines = 2

        var selectConfig = UIButton.Configuration.tinted()
        selectConfig.cornerStyle = .medium
        selectButton.configuration = selectConfig

        selectButton.addAction(UIAction(handler: { [weak self] _ in
            self?.onSelect?()
        }), for: .touchUpInside)

        enabledSwitch.addAction(UIAction(handler: { [weak self] action in
            guard let toggle = action.sender as? UISwitch else { return }
            self?.onToggleEnabled?(toggle.isOn)
        }), for: .valueChanged)

        let topRow = UIStackView(arrangedSubviews: [titleLabel, UIView(), enabledSwitch])
        topRow.axis = .horizontal
        topRow.spacing = 10

        let stack = UIStackView(arrangedSubviews: [topRow, selectButton])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        backgroundColor = .white
        layer.cornerRadius = 12
        layer.borderWidth = 1
        layer.borderColor = UIColor.separator.cgColor

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
        ])
    }

    func configure(session: ChatSession, localizer: AppLocalizer, isCurrent: Bool) {
        let state = session.isEnabled ? localizer.text("enabled") : localizer.text("paused")
        titleLabel.text = "\(session.name) [\(state)]  Key#\(session.keyIdentifier)"
        enabledSwitch.isOn = session.isEnabled

        let selectTitle = isCurrent ? "✓ \(localizer.text("Select Session"))" : localizer.text("Select Session")
        var config = selectButton.configuration
        config?.title = selectTitle
        config?.baseForegroundColor = UIColor(red: 0.11, green: 0.60, blue: 0.29, alpha: 1.0)
        config?.baseBackgroundColor = UIColor(red: 0.90, green: 0.97, blue: 0.91, alpha: 1.0)
        selectButton.configuration = config
        selectButton.setTitle(selectTitle, for: .normal)
    }
}

final class SessionManagementViewController: UIViewController {
    private let context: SecureChatAppContext

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let currentSessionLabel = UILabel()
    private let feedbackLabel = UILabel()

    private let sessionNameField = UITextField()
    private let passwordField = UITextField()
    private let createButton = UIButton(type: .system)

    private let sessionsCardTitleLabel = UILabel()
    private let inviteCardTitleLabel = UILabel()

    private let inviteOutputView = UITextView()
    private let generateInviteButton = UIButton(type: .system)
    private let copyInviteButton = UIButton(type: .system)

    private let inviteInputView = UITextView()
    private let invitePasswordField = UITextField()
    private let importInviteButton = UIButton(type: .system)

    private let sessionsListStack = UIStackView()

    init(context: SecureChatAppContext) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
        self.tabBarItem.title = context.localizer.text("Sessions")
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
        reloadState()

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
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 12

        currentSessionLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        currentSessionLabel.numberOfLines = 2

        feedbackLabel.font = .systemFont(ofSize: 12)
        feedbackLabel.textColor = .secondaryLabel
        feedbackLabel.numberOfLines = 2

        [sessionNameField, passwordField, invitePasswordField].forEach {
            $0.borderStyle = .roundedRect
            $0.autocorrectionType = .no
            $0.autocapitalizationType = .none
            $0.heightAnchor.constraint(equalToConstant: 38).isActive = true
        }
        passwordField.isSecureTextEntry = true
        invitePasswordField.isSecureTextEntry = true

        [inviteOutputView, inviteInputView].forEach {
            $0.layer.cornerRadius = 10
            $0.layer.borderWidth = 1
            $0.layer.borderColor = UIColor.separator.cgColor
            $0.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            $0.backgroundColor = .white
            $0.heightAnchor.constraint(equalToConstant: 86).isActive = true
        }
        inviteOutputView.isEditable = false

        sessionsListStack.axis = .vertical
        sessionsListStack.spacing = 8

        stylePrimaryButton(createButton)
        styleSecondaryButton(generateInviteButton)
        styleSecondaryButton(copyInviteButton)
        styleSecondaryButton(importInviteButton)

        createButton.addTarget(self, action: #selector(createSessionTapped), for: .touchUpInside)
        generateInviteButton.addTarget(self, action: #selector(generateInviteTapped), for: .touchUpInside)
        copyInviteButton.addTarget(self, action: #selector(copyInviteTapped), for: .touchUpInside)
        importInviteButton.addTarget(self, action: #selector(importInviteTapped), for: .touchUpInside)

        let inviteButtonRow = UIStackView(arrangedSubviews: [generateInviteButton, copyInviteButton])
        inviteButtonRow.axis = .horizontal
        inviteButtonRow.spacing = 8
        inviteButtonRow.distribution = .fillEqually

        sessionsCardTitleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        inviteCardTitleLabel.font = .systemFont(ofSize: 16, weight: .bold)

        let sessionCard = makeCard(
            titleLabel: sessionsCardTitleLabel,
            views: [
                currentSessionLabel,
                sessionNameField,
                passwordField,
                createButton,
                sessionsListStack
            ]
        )

        let inviteCard = makeCard(
            titleLabel: inviteCardTitleLabel,
            views: [
                inviteOutputView,
                inviteButtonRow,
                inviteInputView,
                invitePasswordField,
                importInviteButton
            ]
        )

        contentStack.addArrangedSubview(sessionCard)
        contentStack.addArrangedSubview(inviteCard)
        contentStack.addArrangedSubview(feedbackLabel)

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 12),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -12),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -20),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -24)
        ])
    }

    private func makeCard(titleLabel: UILabel, views: [UIView]) -> UIView {
        let stack = UIStackView(arrangedSubviews: [titleLabel] + views)
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.backgroundColor = .white
        container.layer.cornerRadius = 14
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor.separator.cgColor
        container.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12)
        ])

        return container
    }

    private func stylePrimaryButton(_ button: UIButton) {
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .medium
        config.baseBackgroundColor = UIColor(red: 0.17, green: 0.72, blue: 0.37, alpha: 1.0)
        config.baseForegroundColor = .white
        button.configuration = config
    }

    private func styleSecondaryButton(_ button: UIButton) {
        var config = UIButton.Configuration.tinted()
        config.cornerStyle = .medium
        config.baseForegroundColor = UIColor(red: 0.11, green: 0.60, blue: 0.29, alpha: 1.0)
        config.baseBackgroundColor = UIColor(red: 0.90, green: 0.97, blue: 0.91, alpha: 1.0)
        button.configuration = config
    }

    private func setButtonTitle(_ button: UIButton, _ title: String) {
        var config = button.configuration
        config?.title = title
        button.configuration = config
        button.setTitle(title, for: .normal)
    }

    private func applyLocalizedText() {
        title = context.localizer.text("Sessions")
        sessionsCardTitleLabel.text = context.localizer.text("Sessions")
        inviteCardTitleLabel.text = context.localizer.text("Invite code")

        sessionNameField.placeholder = context.localizer.text("Session name")
        passwordField.placeholder = context.localizer.text("Shared password")
        invitePasswordField.placeholder = context.localizer.text("Shared password")
        inviteInputView.text = inviteInputView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : inviteInputView.text

        setButtonTitle(createButton, context.localizer.text("Create / Update Session"))
        setButtonTitle(generateInviteButton, context.localizer.text("Generate Invite"))
        setButtonTitle(copyInviteButton, context.localizer.text("Copy Invite"))
        setButtonTitle(importInviteButton, context.localizer.text("Import Invite"))
    }

    private func reloadState() {
        applyLocalizedText()

        if let session = context.selectedSession {
            let state = session.isEnabled ? context.localizer.text("enabled") : context.localizer.text("paused")
            currentSessionLabel.text = "\(context.localizer.text("Current Session")): \(session.name) [\(state)]"
            sessionNameField.text = session.name
        } else {
            currentSessionLabel.text = context.localizer.text("No active session")
            sessionNameField.text = ""
        }

        rebuildSessionRows()
    }

    private func rebuildSessionRows() {
        sessionsListStack.arrangedSubviews.forEach {
            sessionsListStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        for session in context.sessions {
            let row = SessionRowView()
            row.configure(session: session, localizer: context.localizer, isCurrent: session.id == context.selectedSessionID)
            row.onSelect = { [weak self] in
                self?.context.setSelectedSession(id: session.id)
                self?.reloadState()
            }
            row.onToggleEnabled = { [weak self] isOn in
                self?.context.setSessionEnabled(sessionID: session.id, enabled: isOn)
            }
            sessionsListStack.addArrangedSubview(row)
        }
    }

    private func setFeedback(_ text: String, isError: Bool) {
        feedbackLabel.textColor = isError ? .systemRed : .secondaryLabel
        feedbackLabel.text = text
    }

    @objc private func handleStateChanged() {
        reloadState()
    }

    @objc private func createSessionTapped() {
        do {
            let session = try context.createOrUpdateSession(
                name: sessionNameField.text ?? "",
                password: passwordField.text ?? ""
            )
            passwordField.text = ""
            setFeedback(context.localizer.format("Session %@ saved.", session.name), isError: false)
            reloadState()
        } catch {
            setFeedback(context.localizedError(error), isError: true)
        }
    }

    @objc private func generateInviteTapped() {
        do {
            let code = try context.exportInvite()
            inviteOutputView.text = code
            setFeedback(context.localizer.text("Invite generated."), isError: false)
        } catch {
            setFeedback(context.localizedError(error), isError: true)
        }
    }

    @objc private func copyInviteTapped() {
        let code = inviteOutputView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else {
            setFeedback(context.localizer.text("No invite to copy."), isError: true)
            return
        }

        UIPasteboard.general.string = code
        setFeedback(context.localizer.text("Invite copied."), isError: false)
    }

    @objc private func importInviteTapped() {
        do {
            let session = try context.importInvite(
                inviteInputView.text,
                password: invitePasswordField.text ?? ""
            )
            invitePasswordField.text = ""
            setFeedback(context.localizer.format("Invite imported for session %@.", session.name), isError: false)
            reloadState()
        } catch {
            setFeedback(context.localizedError(error), isError: true)
        }
    }
}
