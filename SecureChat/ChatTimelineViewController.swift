import UIKit

private final class TimelineBubbleCell: UITableViewCell {
    static let reuseID = "TimelineBubbleCell"

    private let bubbleView = UIView()
    private let channelLabel = UILabel()
    private let plaintextTitleLabel = UILabel()
    private let plaintextValueLabel = UILabel()
    private let ciphertextTitleLabel = UILabel()
    private let ciphertextValueLabel = UILabel()
    private let timeLabel = UILabel()

    private var leadingConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configureUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        bubbleView.translatesAutoresizingMaskIntoConstraints = false
        bubbleView.layer.cornerRadius = 14

        let stack = UIStackView(arrangedSubviews: [channelLabel, plaintextTitleLabel, plaintextValueLabel, ciphertextTitleLabel, ciphertextValueLabel, timeLabel])
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false

        channelLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        channelLabel.textColor = .secondaryLabel

        plaintextTitleLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        plaintextTitleLabel.textColor = .secondaryLabel

        plaintextValueLabel.font = .systemFont(ofSize: 16)
        plaintextValueLabel.numberOfLines = 0

        ciphertextTitleLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        ciphertextTitleLabel.textColor = .secondaryLabel

        ciphertextValueLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        ciphertextValueLabel.numberOfLines = 0
        ciphertextValueLabel.textColor = .darkGray

        timeLabel.font = .systemFont(ofSize: 11)
        timeLabel.textColor = .secondaryLabel
        timeLabel.textAlignment = .right

        contentView.addSubview(bubbleView)
        bubbleView.addSubview(stack)

        leadingConstraint = bubbleView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14)
        trailingConstraint = bubbleView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14)

        NSLayoutConstraint.activate([
            leadingConstraint,
            trailingConstraint,
            bubbleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            bubbleView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            bubbleView.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.82),

            stack.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -10),
            stack.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -10)
        ])
    }

    func configure(message: ConversationMessage, showPlaintext: Bool, localizer: AppLocalizer) {
        plaintextTitleLabel.text = localizer.text("Plaintext Layer")
        ciphertextTitleLabel.text = localizer.text("Ciphertext Layer")

        let channelText: String
        switch message.channel {
        case .wechatMacAuto:
            channelText = "Mac WeChat Auto"
        case .wechatManual:
            channelText = "WeChat Manual"
        case .clipboard:
            channelText = "Clipboard"
        }
        channelLabel.text = channelText

        plaintextValueLabel.text = showPlaintext ? message.plaintext : "••••••••"
        ciphertextValueLabel.text = message.ciphertext
        timeLabel.text = DateFormatter.localizedString(from: message.timestamp, dateStyle: .none, timeStyle: .short)

        if message.direction == .outgoing {
            leadingConstraint.constant = 72
            trailingConstraint.constant = -14
            bubbleView.backgroundColor = UIColor(red: 0.79, green: 0.96, blue: 0.79, alpha: 1.0)
        } else {
            leadingConstraint.constant = 14
            trailingConstraint.constant = -72
            bubbleView.backgroundColor = .white
        }

        bubbleView.layer.borderColor = UIColor.separator.cgColor
        bubbleView.layer.borderWidth = 1
    }
}

final class ChatTimelineViewController: UIViewController {
    private let context: SecureChatAppContext

    private var messages: [ConversationMessage] = []
    private var showPlaintext = true

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let composerCard = UIView()
    private let statusLabel = UILabel()
    private let sessionLabel = UILabel()
    private let wechatBindingLabel = UILabel()
    private let noteLabel = UILabel()

    private let plaintextInput = UITextView()
    private let ciphertextInput = UITextView()

    private let selectSessionButton = UIButton(type: .system)
    private let encryptButton = UIButton(type: .system)
    private let copyCipherButton = UIButton(type: .system)
    private let sendToWeChatButton = UIButton(type: .system)
    private let bindWeChatButton = UIButton(type: .system)
    private let readClipboardButton = UIButton(type: .system)
    private let decryptInputButton = UIButton(type: .system)
    private let readWeChatButton = UIButton(type: .system)

    init(context: SecureChatAppContext) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
        self.tabBarItem.title = context.localizer.text("Chat")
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
        registerObservers()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if context.settings.autoReadClipboard {
            decryptFromClipboard(automatic: true)
        }
    }

    private func registerObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleStateChanged),
            name: .secureChatStateDidChange,
            object: context
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    private func configureUI() {
        view.backgroundColor = UIColor(red: 0.95, green: 0.96, blue: 0.95, alpha: 1.0)

        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(title: context.localizer.text("Show Plaintext"), style: .plain, target: self, action: #selector(togglePlaintextTapped)),
            UIBarButtonItem(title: context.localizer.text("Clear Messages"), style: .plain, target: self, action: #selector(clearMessagesTapped))
        ]

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(TimelineBubbleCell.self, forCellReuseIdentifier: TimelineBubbleCell.reuseID)

        composerCard.translatesAutoresizingMaskIntoConstraints = false
        composerCard.backgroundColor = .white
        composerCard.layer.cornerRadius = 14
        composerCard.layer.borderColor = UIColor.separator.cgColor
        composerCard.layer.borderWidth = 1

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        sessionLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        sessionLabel.numberOfLines = 2

        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 2

        wechatBindingLabel.font = .systemFont(ofSize: 12)
        wechatBindingLabel.textColor = .secondaryLabel
        wechatBindingLabel.numberOfLines = 2

        noteLabel.font = .systemFont(ofSize: 12)
        noteLabel.textColor = .secondaryLabel
        noteLabel.numberOfLines = 0

        [plaintextInput, ciphertextInput].forEach {
            $0.layer.cornerRadius = 10
            $0.layer.borderWidth = 1
            $0.layer.borderColor = UIColor.separator.cgColor
            $0.font = .systemFont(ofSize: 15)
            $0.backgroundColor = UIColor(red: 0.98, green: 0.99, blue: 0.98, alpha: 1.0)
            $0.heightAnchor.constraint(equalToConstant: 74).isActive = true
        }

        stylePrimaryButton(encryptButton)
        styleSecondaryButton(copyCipherButton)
        styleSecondaryButton(sendToWeChatButton)
        styleSecondaryButton(bindWeChatButton)
        styleSecondaryButton(readClipboardButton)
        styleSecondaryButton(decryptInputButton)
        styleSecondaryButton(readWeChatButton)
        styleSecondaryButton(selectSessionButton)

        selectSessionButton.addTarget(self, action: #selector(selectSessionTapped), for: .touchUpInside)
        encryptButton.addTarget(self, action: #selector(encryptTapped), for: .touchUpInside)
        copyCipherButton.addTarget(self, action: #selector(copyCipherTapped), for: .touchUpInside)
        sendToWeChatButton.addTarget(self, action: #selector(sendToWeChatTapped), for: .touchUpInside)
        bindWeChatButton.addTarget(self, action: #selector(bindWeChatTapped), for: .touchUpInside)
        readClipboardButton.addTarget(self, action: #selector(readClipboardTapped), for: .touchUpInside)
        decryptInputButton.addTarget(self, action: #selector(decryptInputTapped), for: .touchUpInside)
        readWeChatButton.addTarget(self, action: #selector(readWeChatTapped), for: .touchUpInside)

        let row1 = UIStackView(arrangedSubviews: [encryptButton, copyCipherButton])
        row1.axis = .horizontal
        row1.spacing = 8
        row1.distribution = .fillEqually

        let row2 = UIStackView(arrangedSubviews: [readClipboardButton, decryptInputButton])
        row2.axis = .horizontal
        row2.spacing = 8
        row2.distribution = .fillEqually

        let row3 = UIStackView(arrangedSubviews: [bindWeChatButton, sendToWeChatButton, readWeChatButton])
        row3.axis = .horizontal
        row3.spacing = 8
        row3.distribution = .fillEqually

        stack.addArrangedSubview(sessionLabel)
        stack.addArrangedSubview(selectSessionButton)
        stack.addArrangedSubview(plaintextInput)
        stack.addArrangedSubview(row1)
        stack.addArrangedSubview(ciphertextInput)
        stack.addArrangedSubview(row2)
        stack.addArrangedSubview(row3)
        stack.addArrangedSubview(wechatBindingLabel)
        stack.addArrangedSubview(noteLabel)
        stack.addArrangedSubview(statusLabel)

        view.addSubview(tableView)
        view.addSubview(composerCard)
        composerCard.addSubview(stack)

        NSLayoutConstraint.activate([
            composerCard.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 10),
            composerCard.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -10),
            composerCard.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),

            stack.topAnchor.constraint(equalTo: composerCard.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: composerCard.leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: composerCard.trailingAnchor, constant: -10),
            stack.bottomAnchor.constraint(equalTo: composerCard.bottomAnchor, constant: -10),

            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: composerCard.topAnchor, constant: -8)
        ])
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
        config.baseForegroundColor = UIColor(red: 0.10, green: 0.60, blue: 0.30, alpha: 1.0)
        config.baseBackgroundColor = UIColor(red: 0.90, green: 0.97, blue: 0.91, alpha: 1.0)
        button.configuration = config
    }

    private func applyLocalizedText() {
        title = context.localizer.text("Chat")
        navigationItem.rightBarButtonItems?.first?.title = showPlaintext ? context.localizer.text("Hide Plaintext") : context.localizer.text("Show Plaintext")
        navigationItem.rightBarButtonItems?.last?.title = context.localizer.text("Clear Messages")

        plaintextInput.text = plaintextInput.text.isEmpty ? "" : plaintextInput.text
        ciphertextInput.text = ciphertextInput.text.isEmpty ? "" : ciphertextInput.text

        setButtonTitle(selectSessionButton, context.localizer.text("Select Session"))
        setButtonTitle(encryptButton, context.localizer.text("Encrypt"))
        setButtonTitle(copyCipherButton, context.localizer.text("Copy Ciphertext"))
        setButtonTitle(bindWeChatButton, context.localizer.text("Bind WeChat Window"))
        setButtonTitle(sendToWeChatButton, context.localizer.text("Send to WeChat"))
        setButtonTitle(readClipboardButton, context.localizer.text("Read Clipboard"))
        setButtonTitle(decryptInputButton, context.localizer.text("Decrypt Input"))
        setButtonTitle(readWeChatButton, context.localizer.text("Read WeChat Last Sent"))
        noteLabel.text = context.localizer.text("WeChat iOS note")
    }

    private func setButtonTitle(_ button: UIButton, _ title: String) {
        var config = button.configuration
        config?.title = title
        button.configuration = config
        button.setTitle(title, for: .normal)
    }

    private func reloadState() {
        if context.settings.displayMode == .always {
            showPlaintext = true
        }
        applyLocalizedText()
        messages = context.loadMessagesForSelectedSession()
        tableView.reloadData()

        if let session = context.selectedSession {
            let state = session.isEnabled ? context.localizer.text("enabled") : context.localizer.text("paused")
            sessionLabel.text = "\(context.localizer.text("Current Session")): \(session.name) [\(state)]"
        } else {
            sessionLabel.text = context.localizer.text("No active session")
        }

        if context.weChatChannel.isAvailable {
            bindWeChatButton.isHidden = false
            sendToWeChatButton.isHidden = false
            readWeChatButton.isHidden = false
            noteLabel.isHidden = true

            if let title = context.weChatChannel.boundWindowTitle, !title.isEmpty {
                wechatBindingLabel.text = context.localizer.format("Bound WeChat window: %@", title)
            } else {
                wechatBindingLabel.text = context.localizer.text("No WeChat window bound.")
            }
        } else {
            bindWeChatButton.isHidden = true
            sendToWeChatButton.isHidden = true
            readWeChatButton.isHidden = true
            noteLabel.isHidden = false
            wechatBindingLabel.text = context.localizer.text("WeChat channel unavailable on this device.")
        }

        if !messages.isEmpty {
            let indexPath = IndexPath(row: messages.count - 1, section: 0)
            tableView.scrollToRow(at: indexPath, at: .bottom, animated: false)
        }
    }

    private func setStatus(_ text: String, isError: Bool = false) {
        statusLabel.textColor = isError ? .systemRed : .secondaryLabel
        statusLabel.text = text
    }

    private func copyToClipboard(_ text: String) -> Bool {
        UIPasteboard.general.string = text
        return UIPasteboard.general.string == text
    }

    private func canonicalCiphertextFromInput() -> String? {
        let raw = ciphertextInput.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            return nil
        }
        return SecureMessenger.canonicalCiphertext(raw)
    }

    private func decryptFromClipboard(automatic: Bool) {
        guard let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            if !automatic {
                setStatus(context.localizer.text("Clipboard is empty."), isError: true)
            }
            return
        }

        guard let canonical = SecureMessenger.canonicalCiphertext(text) else {
            if !automatic {
                setStatus(context.localizer.text("Clipboard content is not SecureChat ciphertext."), isError: true)
            }
            return
        }

        ciphertextInput.text = canonical
        do {
            _ = try context.decryptAndRecord(ciphertext: canonical, channel: .clipboard)
            setStatus(context.localizer.text("Decrypted successfully."), isError: false)
            reloadState()
        } catch {
            setStatus(context.localizedError(error), isError: true)
        }
    }

    private func handleWeChatChannelError(_ error: Error) {
        if case .permissionDenied = (error as? WeChatChannelError) {
            let message = context.localizer.text("Please enable accessibility for SecureChat in System Settings > Privacy & Security > Accessibility, then retry.")
            let alert = UIAlertController(title: context.localizer.text("Error"), message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: context.localizer.text("Open Accessibility Settings"), style: .default, handler: { _ in
#if targetEnvironment(macCatalyst)
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    UIApplication.shared.open(url)
                }
#endif
            }))
            alert.addAction(UIAlertAction(title: context.localizer.text("OK"), style: .cancel))
            present(alert, animated: true)
        }

        setStatus(context.localizer.format("WeChat channel failed: %@", context.localizedError(error)), isError: true)
    }

    @objc private func handleStateChanged() {
        reloadState()
    }

    @objc private func appDidEnterBackground() {
        guard context.settings.clearOnBackground else {
            return
        }

        plaintextInput.text = ""
        ciphertextInput.text = ""
        setStatus(context.localizer.text("Sensitive content cleared in background."), isError: false)
    }

    @objc private func appDidBecomeActive() {
        if context.settings.autoReadClipboard {
            decryptFromClipboard(automatic: true)
        }
    }

    @objc private func togglePlaintextTapped() {
        guard context.settings.displayMode != .always else {
            return
        }
        showPlaintext.toggle()
        applyLocalizedText()
        tableView.reloadData()
    }

    @objc private func clearMessagesTapped() {
        context.clearMessagesForSelectedSession()
        messages = []
        tableView.reloadData()
        setStatus(context.localizer.text("Messages cleared."), isError: false)
    }

    @objc private func selectSessionTapped() {
        let sheet = UIAlertController(title: context.localizer.text("Select Session"), message: nil, preferredStyle: .actionSheet)

        for session in context.sessions {
            let title = "\(session.name) [\(session.isEnabled ? context.localizer.text("enabled") : context.localizer.text("paused"))]"
            sheet.addAction(UIAlertAction(title: title, style: .default, handler: { [weak self] _ in
                self?.context.setSelectedSession(id: session.id)
                self?.reloadState()
            }))
        }

        sheet.addAction(UIAlertAction(title: context.localizer.text("Cancel"), style: .cancel))

        if let pop = sheet.popoverPresentationController {
            pop.sourceView = selectSessionButton
            pop.sourceRect = selectSessionButton.bounds
        }

        present(sheet, animated: true)
    }

    @objc private func encryptTapped() {
        let plaintext = plaintextInput.text.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let ciphertext = try context.encryptAndRecord(plaintext: plaintext, channel: .wechatManual)
            ciphertextInput.text = ciphertext
            plaintextInput.text = ""
            setStatus(context.localizer.text("Encrypted successfully."), isError: false)
            reloadState()
        } catch {
            setStatus(context.localizedError(error), isError: true)
        }
    }

    @objc private func copyCipherTapped() {
        guard let ciphertext = canonicalCiphertextFromInput() else {
            setStatus(context.localizer.text("No ciphertext to copy."), isError: true)
            return
        }

        if copyToClipboard(ciphertext) {
            setStatus(context.localizer.text("Ciphertext copied."), isError: false)
        } else {
            setStatus(context.localizer.text("Clipboard write failed."), isError: true)
        }
    }

    @objc private func bindWeChatTapped() {
        do {
            try context.weChatChannel.validateAccessibility()
            let title = try context.weChatChannel.captureCurrentWindowBinding()
            context.persistBoundWindowTitle()
            let text = title.isEmpty ? context.localizer.text("No WeChat window bound.") : context.localizer.format("Bound WeChat window: %@", title)
            setStatus(text, isError: false)
            reloadState()
        } catch {
            handleWeChatChannelError(error)
        }
    }

    @objc private func sendToWeChatTapped() {
        guard let ciphertext = canonicalCiphertextFromInput() else {
            setStatus(context.localizer.text("No ciphertext to copy."), isError: true)
            return
        }

        do {
            try context.weChatChannel.validateAccessibility()
            try context.weChatChannel.sendCiphertext(ciphertext)
            context.markLatestOutgoingAsMacAuto()
            setStatus(context.localizer.text("Ciphertext sent to active WeChat chat."), isError: false)
            reloadState()
        } catch {
            handleWeChatChannelError(error)
        }
    }

    @objc private func readClipboardTapped() {
        decryptFromClipboard(automatic: false)
    }

    @objc private func decryptInputTapped() {
        guard let canonical = canonicalCiphertextFromInput() else {
            setStatus(context.localizer.text("Ciphertext is empty."), isError: true)
            return
        }

        do {
            _ = try context.decryptAndRecord(ciphertext: canonical, channel: .wechatManual)
            setStatus(context.localizer.text("Decrypted successfully."), isError: false)
            reloadState()
        } catch {
            setStatus(context.localizedError(error), isError: true)
        }
    }

    @objc private func readWeChatTapped() {
        do {
            try context.weChatChannel.validateAccessibility()
            let raw = try context.weChatChannel.readLastSentMessage()
            guard let canonical = SecureMessenger.canonicalCiphertext(raw) else {
                setStatus(context.localizer.text("WeChat message is not SecureChat ciphertext."), isError: true)
                return
            }

            ciphertextInput.text = canonical
            _ = try context.decryptAndRecord(ciphertext: canonical, channel: .wechatMacAuto)

            if context.weChatChannel.lastReadUsedFallback {
                setStatus(context.localizer.text("Read fallback used local sent ciphertext."), isError: false)
            } else {
                setStatus(context.localizer.text("Read last sent WeChat message and decrypted."), isError: false)
            }
            reloadState()
        } catch {
            handleWeChatChannelError(error)
        }
    }
}

extension ChatTimelineViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: TimelineBubbleCell.reuseID, for: indexPath) as? TimelineBubbleCell else {
            return UITableViewCell()
        }
        cell.configure(message: messages[indexPath.row], showPlaintext: showPlaintext, localizer: context.localizer)
        return cell
    }
}
