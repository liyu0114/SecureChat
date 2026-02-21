import UIKit

final class KeyboardViewController: UIInputViewController {
    private let store = KeyboardSessionStore()
    private let messenger = KeyboardMessenger()
    private let localizer = KeyboardLocalizer()

    private var sessions: [KeyboardSession] = []
    private var selectedSessionID: String?
    private var lastPlaintext: String = ""

    private lazy var rootStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private lazy var topRow: UIStackView = {
        let row = UIStackView(arrangedSubviews: [titleLabel, UIView(), nextKeyboardButton])
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        return row
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.numberOfLines = 1
        return label
    }()

    private lazy var statusLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12)
        label.numberOfLines = 2
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var sessionButton: UIButton = {
        let button = UIButton(type: .system)
        button.addTarget(self, action: #selector(chooseSessionTapped), for: .touchUpInside)
        return button
    }()

    private lazy var languageControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["", ""])
        control.addTarget(self, action: #selector(languageChanged), for: .valueChanged)
        return control
    }()

    private lazy var passwordField: UITextField = {
        let field = UITextField()
        field.borderStyle = .roundedRect
        field.isSecureTextEntry = true
        field.font = .systemFont(ofSize: 13)
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        return field
    }()

    private lazy var plaintextView = makeTextView()
    private lazy var ciphertextView = makeTextView()

    private lazy var encryptInsertButton = makeButton(action: #selector(encryptInsertTapped))
    private lazy var decryptClipboardButton = makeButton(action: #selector(decryptClipboardTapped))
    private lazy var decryptInputButton = makeButton(action: #selector(decryptInputTapped))
    private lazy var copyPlainButton = makeButton(action: #selector(copyPlainTapped))

    private lazy var nextKeyboardButton: UIButton = {
        let button = UIButton(type: .system)
        button.addTarget(self, action: #selector(nextKeyboardTapped), for: .touchUpInside)
        return button
    }()

    private lazy var resultLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 3
        label.font = .systemFont(ofSize: 13)
        label.layer.borderWidth = 1
        label.layer.borderColor = UIColor.separator.cgColor
        label.layer.cornerRadius = 8
        label.textColor = .label
        label.backgroundColor = .secondarySystemBackground
        return label
    }()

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
        view.backgroundColor = .systemBackground

        view.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            rootStack.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -8),
            plaintextView.heightAnchor.constraint(equalToConstant: 56),
            ciphertextView.heightAnchor.constraint(equalToConstant: 56),
            resultLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])

        let buttonRowA = UIStackView(arrangedSubviews: [encryptInsertButton, decryptClipboardButton])
        buttonRowA.axis = .horizontal
        buttonRowA.spacing = 8
        buttonRowA.distribution = .fillEqually

        let buttonRowB = UIStackView(arrangedSubviews: [decryptInputButton, copyPlainButton])
        buttonRowB.axis = .horizontal
        buttonRowB.spacing = 8
        buttonRowB.distribution = .fillEqually

        rootStack.addArrangedSubview(topRow)
        rootStack.addArrangedSubview(sessionButton)
        rootStack.addArrangedSubview(languageControl)
        rootStack.addArrangedSubview(passwordField)
        rootStack.addArrangedSubview(plaintextView)
        rootStack.addArrangedSubview(buttonRowA)
        rootStack.addArrangedSubview(ciphertextView)
        rootStack.addArrangedSubview(buttonRowB)
        rootStack.addArrangedSubview(resultLabel)
        rootStack.addArrangedSubview(statusLabel)

        nextKeyboardButton.isHidden = !needsInputModeSwitchKey
    }

    private func applyLocalizedText() {
        titleLabel.text = localizer.text("SecureChat Keyboard")
        sessionButton.setTitle(localizer.text("Choose Session"), for: .normal)
        passwordField.placeholder = localizer.text("Password")
        plaintextView.text = plaintextView.text.isEmpty ? localizer.text("Plaintext") : plaintextView.text
        ciphertextView.text = ciphertextView.text.isEmpty ? localizer.text("Ciphertext") : ciphertextView.text

        encryptInsertButton.setTitle(localizer.text("Encrypt & Insert"), for: .normal)
        decryptClipboardButton.setTitle(localizer.text("Decrypt Clipboard"), for: .normal)
        decryptInputButton.setTitle(localizer.text("Decrypt Input"), for: .normal)
        copyPlainButton.setTitle(localizer.text("Copy Plain"), for: .normal)
        nextKeyboardButton.setTitle(localizer.text("Next Keyboard"), for: .normal)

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

    private func makeTextView() -> UITextView {
        let textView = UITextView()
        textView.font = .systemFont(ofSize: 13)
        textView.layer.borderWidth = 1
        textView.layer.borderColor = UIColor.separator.cgColor
        textView.layer.cornerRadius = 8
        return textView
    }

    private func makeButton(action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        return button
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

    @objc private func encryptInsertTapped() {
        guard let session = selectedSession else {
            statusLabel.text = localizer.text("No shared sessions found. Please create one in app first.")
            return
        }

        let plaintext = plaintextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !plaintext.isEmpty, plaintext != localizer.text("Plaintext") else {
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

        guard clipboard.hasPrefix(KeyboardMessenger.protocolPrefix) else {
            statusLabel.text = localizer.text("Clipboard is not SecureChat ciphertext.")
            return
        }

        ciphertextView.text = clipboard
        decryptCiphertext(clipboard, fromClipboard: true)
    }

    @objc private func decryptInputTapped() {
        let message = ciphertextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty, message != localizer.text("Ciphertext") else {
            statusLabel.text = localizer.text("Ciphertext required.")
            return
        }

        decryptCiphertext(message, fromClipboard: false)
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
