import UIKit

final class KeyboardViewController: UIInputViewController {
    private let store = KeyboardSessionStore()
    private let messenger = KeyboardMessenger()
    private let localizer = KeyboardLocalizer()

    private var sessions: [KeyboardSession] = []
    private var selectedSessionID: String?
    private var lastPlaintext: String = ""
    private var isAdvancedVisible = false

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let advancedStack = UIStackView()

    private let titleLabel = UILabel()
    private let statusLabel = UILabel()
    private let sessionButton = UIButton(type: .system)
    private let passwordField = UITextField()
    private let languageControl = UISegmentedControl(items: ["", ""])

    private let plaintextView = UITextView()
    private let ciphertextView = UITextView()
    private let resultLabel = UILabel()

    private let encryptInsertButton = UIButton(type: .system)
    private let advancedToggleButton = UIButton(type: .system)
    private let decryptClipboardButton = UIButton(type: .system)
    private let decryptInputButton = UIButton(type: .system)
    private let copyPlainButton = UIButton(type: .system)
    private let nextKeyboardButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        loadState()
        configureUI()
        applyLocalizedText()
        refreshSessionStatus()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadState()
        applyLocalizedText()
        refreshSessionStatus()
    }

    private func configureUI() {
        view.backgroundColor = UIColor(red: 0.95, green: 0.96, blue: 0.95, alpha: 1.0)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 8

        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.numberOfLines = 1

        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.numberOfLines = 3
        statusLabel.textColor = .secondaryLabel

        sessionButton.addTarget(self, action: #selector(chooseSessionTapped), for: .touchUpInside)

        languageControl.addTarget(self, action: #selector(languageChanged), for: .valueChanged)

        passwordField.borderStyle = .roundedRect
        passwordField.isSecureTextEntry = true
        passwordField.font = .systemFont(ofSize: 13)
        passwordField.autocorrectionType = .no
        passwordField.autocapitalizationType = .none

        [plaintextView, ciphertextView].forEach {
            $0.font = .systemFont(ofSize: 14)
            $0.layer.borderWidth = 1
            $0.layer.borderColor = UIColor.separator.cgColor
            $0.layer.cornerRadius = 10
            $0.backgroundColor = .white
            $0.heightAnchor.constraint(greaterThanOrEqualToConstant: 68).isActive = true
        }

        resultLabel.numberOfLines = 3
        resultLabel.font = .systemFont(ofSize: 12)
        resultLabel.layer.borderWidth = 1
        resultLabel.layer.borderColor = UIColor.separator.cgColor
        resultLabel.layer.cornerRadius = 10
        resultLabel.textColor = .label
        resultLabel.backgroundColor = .secondarySystemBackground
        resultLabel.setContentCompressionResistancePriority(.required, for: .vertical)

        stylePrimaryButton(encryptInsertButton)
        styleSecondaryButton(advancedToggleButton)
        styleSecondaryButton(decryptClipboardButton)
        styleSecondaryButton(decryptInputButton)
        styleSecondaryButton(copyPlainButton)
        styleSecondaryButton(nextKeyboardButton)
        styleSecondaryButton(sessionButton)

        encryptInsertButton.addTarget(self, action: #selector(encryptInsertTapped), for: .touchUpInside)
        advancedToggleButton.addTarget(self, action: #selector(toggleAdvancedTapped), for: .touchUpInside)
        decryptClipboardButton.addTarget(self, action: #selector(decryptClipboardTapped), for: .touchUpInside)
        decryptInputButton.addTarget(self, action: #selector(decryptInputTapped), for: .touchUpInside)
        copyPlainButton.addTarget(self, action: #selector(copyPlainTapped), for: .touchUpInside)
        nextKeyboardButton.addTarget(self, action: #selector(nextKeyboardTapped), for: .touchUpInside)

        let headerRow = UIStackView(arrangedSubviews: [titleLabel, UIView(), nextKeyboardButton])
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center

        let topCompactRow = UIStackView(arrangedSubviews: [sessionButton, languageControl])
        topCompactRow.axis = .horizontal
        topCompactRow.spacing = 8
        topCompactRow.distribution = .fillEqually

        let advancedButtonRow = UIStackView(arrangedSubviews: [decryptClipboardButton, decryptInputButton, copyPlainButton])
        advancedButtonRow.axis = .horizontal
        advancedButtonRow.spacing = 8
        advancedButtonRow.distribution = .fillEqually

        advancedStack.axis = .vertical
        advancedStack.spacing = 8
        advancedStack.addArrangedSubview(ciphertextView)
        advancedStack.addArrangedSubview(advancedButtonRow)
        advancedStack.addArrangedSubview(resultLabel)
        advancedStack.isHidden = true

        contentStack.addArrangedSubview(headerRow)
        contentStack.addArrangedSubview(topCompactRow)
        contentStack.addArrangedSubview(passwordField)
        contentStack.addArrangedSubview(plaintextView)
        contentStack.addArrangedSubview(encryptInsertButton)
        contentStack.addArrangedSubview(advancedToggleButton)
        contentStack.addArrangedSubview(advancedStack)
        contentStack.addArrangedSubview(statusLabel)

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])

        nextKeyboardButton.isHidden = !needsInputModeSwitchKey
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

    private func setButtonTitle(_ button: UIButton, _ title: String) {
        var config = button.configuration
        config?.title = title
        button.configuration = config
        button.setTitle(title, for: .normal)
    }

    private func applyLocalizedText() {
        titleLabel.text = localizer.text("SecureChat Keyboard")
        passwordField.placeholder = localizer.text("Password")

        setButtonTitle(sessionButton, localizer.text("Choose Session"))
        setButtonTitle(encryptInsertButton, localizer.text("Encrypt & Insert"))
        setButtonTitle(advancedToggleButton, isAdvancedVisible ? localizer.text("Hide Advanced") : localizer.text("Show Advanced"))
        setButtonTitle(decryptClipboardButton, localizer.text("Decrypt Clipboard"))
        setButtonTitle(decryptInputButton, localizer.text("Decrypt Input"))
        setButtonTitle(copyPlainButton, localizer.text("Copy Plain"))
        setButtonTitle(nextKeyboardButton, localizer.text("Next Keyboard"))

        languageControl.setTitle(localizer.text("中文"), forSegmentAt: 0)
        languageControl.setTitle(localizer.text("English"), forSegmentAt: 1)
        languageControl.selectedSegmentIndex = KeyboardLanguage.allCases.firstIndex(of: localizer.language) ?? 0
    }

    private func loadState() {
        sessions = store.loadSessions().filter { $0.isEnabled }
        selectedSessionID = store.loadSelectedSessionID()

        if let language = KeyboardLanguage(rawValue: store.loadLanguage().rawValue) {
            localizer.setLanguage(language)
        } else {
            localizer.setLanguage(.zhHans)
        }

        if selectedSession == nil {
            selectedSessionID = sessions.first?.id
        }

        store.saveSelectedSessionID(selectedSessionID)
    }

    private var selectedSession: KeyboardSession? {
        guard let selectedSessionID else {
            return nil
        }
        return sessions.first(where: { $0.id == selectedSessionID })
    }

    private func refreshSessionStatus() {
        guard let session = selectedSession else {
            statusLabel.text = localizer.text("No shared sessions found. Please create one in app first.")
            return
        }

        let stateLabel = session.isEnabled ? localizer.text("on") : localizer.text("off")
        statusLabel.text = localizer.format("Selected %@ [%@]", session.name, stateLabel)
    }

    private func handleCryptoError(_ error: KeyboardCryptoError) {
        switch error {
        case .sessionPaused:
            statusLabel.text = localizer.text("Session paused.")
        case .messageEmpty:
            statusLabel.text = localizer.text("Message is empty.")
        case .invalidPrefix, .invalidPayload, .invalidSalt, .invalidNonce, .invalidEncoding, .unsupportedVersion:
            statusLabel.text = localizer.text("Unsupported ciphertext format.")
        case .authenticationFailed:
            statusLabel.text = localizer.text("Authentication failed.")
        case .missingPassword:
            statusLabel.text = localizer.text("Password required.")
        case .keyDerivationFailed, .randomGenerationFailed:
            statusLabel.text = localizer.text("Unsupported ciphertext format.")
        }
    }

    @objc private func languageChanged() {
        let all = KeyboardLanguage.allCases
        guard languageControl.selectedSegmentIndex >= 0, languageControl.selectedSegmentIndex < all.count else {
            return
        }

        localizer.setLanguage(all[languageControl.selectedSegmentIndex])
        store.saveLanguage(localizer.language)
        applyLocalizedText()
        refreshSessionStatus()
    }

    @objc private func chooseSessionTapped() {
        let sheet = UIAlertController(title: localizer.text("Choose Session"), message: nil, preferredStyle: .actionSheet)

        for session in sessions {
            let marker = session.isEnabled ? localizer.text("on") : localizer.text("off")
            let title = "\(session.name) [\(marker)]"
            sheet.addAction(UIAlertAction(title: title, style: .default, handler: { [weak self] _ in
                self?.selectedSessionID = session.id
                self?.store.saveSelectedSessionID(session.id)
                self?.refreshSessionStatus()
            }))
        }

        sheet.addAction(UIAlertAction(title: localizer.text("Cancel"), style: .cancel))

        if let popover = sheet.popoverPresentationController {
            popover.sourceView = sessionButton
            popover.sourceRect = sessionButton.bounds
        }

        present(sheet, animated: true)
    }

    @objc private func toggleAdvancedTapped() {
        isAdvancedVisible.toggle()
        advancedStack.isHidden = !isAdvancedVisible
        applyLocalizedText()
    }

    @objc private func encryptInsertTapped() {
        guard let session = selectedSession else {
            statusLabel.text = localizer.text("No shared sessions found. Please create one in app first.")
            return
        }

        let plaintext = plaintextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !plaintext.isEmpty else {
            statusLabel.text = localizer.text("Plaintext required.")
            return
        }

        let password = passwordField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        do {
            let ciphertext = try messenger.encrypt(plaintext: plaintext, session: session, password: password)
            ciphertextView.text = ciphertext
            textDocumentProxy.insertText(ciphertext)
            statusLabel.text = localizer.text("Encrypted and inserted.")
        } catch let error as KeyboardCryptoError {
            handleCryptoError(error)
        } catch {
            statusLabel.text = localizer.text("Unsupported ciphertext format.")
        }
    }

    @objc private func decryptClipboardTapped() {
        guard hasFullAccess else {
            statusLabel.text = localizer.text("Need Full Access to read clipboard.")
            return
        }

        guard let clipboard = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !clipboard.isEmpty else {
            statusLabel.text = localizer.text("Clipboard empty.")
            return
        }

        guard let canonical = KeyboardMessenger.canonicalCiphertext(clipboard) else {
            statusLabel.text = localizer.text("Clipboard is not SecureChat ciphertext.")
            return
        }

        ciphertextView.text = canonical
        decryptCiphertext(canonical, fromClipboard: true)
    }

    @objc private func decryptInputTapped() {
        let message = ciphertextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            statusLabel.text = localizer.text("Ciphertext required.")
            return
        }

        guard let canonical = KeyboardMessenger.canonicalCiphertext(message) else {
            statusLabel.text = localizer.text("Unsupported ciphertext format.")
            return
        }

        decryptCiphertext(canonical, fromClipboard: false)
    }

    private func decryptCiphertext(_ message: String, fromClipboard: Bool) {
        let password = passwordField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        do {
            let output = try messenger.decrypt(message: message, password: password)
            lastPlaintext = output.plaintext
            resultLabel.text = output.plaintext
            statusLabel.text = fromClipboard ? localizer.text("Decrypted from clipboard.") : localizer.text("Decrypted from input.")
        } catch let error as KeyboardCryptoError {
            handleCryptoError(error)
        } catch {
            statusLabel.text = localizer.text("Unsupported ciphertext format.")
        }
    }

    @objc private func copyPlainTapped() {
        guard !lastPlaintext.isEmpty else {
            statusLabel.text = localizer.text("Message is empty.")
            return
        }

        guard hasFullAccess else {
            statusLabel.text = localizer.text("Need Full Access to copy plaintext.")
            return
        }

        UIPasteboard.general.string = lastPlaintext
        statusLabel.text = localizer.text("Plaintext copied.")
    }

    @objc private func nextKeyboardTapped() {
        advanceToNextInputMode()
    }
}
