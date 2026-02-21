import Foundation
import UIKit

extension Notification.Name {
    static let secureChatStateDidChange = Notification.Name("SecureChatStateDidChange")
}

enum AppContextError: Error {
    case noSelectedSession
    case sessionNameEmpty
    case passwordEmpty
    case inviteEmpty
    case noPasswordInKeychain
    case noInviteSession
}

final class SecureChatAppContext {
    private let repository: SessionRepository
    private let vault: KeychainVault
    let messenger: SecureMessenger
    let weChatChannel: WeChatChannelBridge
    let localizer: AppLocalizer

    private(set) var sessions: [ChatSession]
    private(set) var selectedSessionID: String?
    private(set) var settings: SecureChatSettings

    init(
        repository: SessionRepository = SessionRepository(),
        vault: KeychainVault = KeychainVault(),
        messenger: SecureMessenger = SecureMessenger(),
        weChatChannel: WeChatChannelBridge = WeChatChannelBridge(),
        localizer: AppLocalizer = AppLocalizer()
    ) {
        self.repository = repository
        self.vault = vault
        self.messenger = messenger
        self.weChatChannel = weChatChannel
        self.localizer = localizer

        sessions = repository.loadSessions().sorted(by: { $0.updatedAt > $1.updatedAt })
        selectedSessionID = repository.loadSelectedSessionID()
        settings = repository.loadSettings()
        localizer.setLanguage(settings.language)
        weChatChannel.setBoundWindowTitle(settings.boundWeChatWindowTitle)

        if selectedSession == nil {
            selectedSessionID = sessions.first?.id
            repository.saveSelectedSessionID(selectedSessionID)
        }
    }

    var selectedSession: ChatSession? {
        guard let selectedSessionID else {
            return nil
        }
        return sessions.first(where: { $0.id == selectedSessionID })
    }

    func setSelectedSession(id: String?) {
        selectedSessionID = id
        persistState()
    }

    func createOrUpdateSession(name: String, password: String) throws -> ChatSession {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw AppContextError.sessionNameEmpty
        }
        guard !password.isEmpty else {
            throw AppContextError.passwordEmpty
        }

        let now = Date()
        var sessionToSave: ChatSession

        if let selectedSessionID,
           let index = sessions.firstIndex(where: { $0.id == selectedSessionID }) {
            sessionToSave = sessions[index]
            sessionToSave.name = trimmedName
            sessionToSave.isEnabled = true
            sessionToSave.updatedAt = now
            sessions[index] = sessionToSave
        } else if let index = sessions.firstIndex(where: { $0.name.caseInsensitiveCompare(trimmedName) == .orderedSame }) {
            sessionToSave = sessions[index]
            sessionToSave.isEnabled = true
            sessionToSave.updatedAt = now
            sessions[index] = sessionToSave
        } else {
            sessionToSave = try ChatSession.make(name: trimmedName, now: now)
            sessions.append(sessionToSave)
        }

        try vault.setPassword(password, for: sessionToSave.id)
        selectedSessionID = sessionToSave.id
        sessions.sort(by: { $0.updatedAt > $1.updatedAt })
        persistState()
        return sessionToSave
    }

    func setSessionEnabled(sessionID: String, enabled: Bool) {
        guard let index = sessions.firstIndex(where: { $0.id == sessionID }) else {
            return
        }
        sessions[index].isEnabled = enabled
        sessions[index].updatedAt = Date()
        sessions.sort(by: { $0.updatedAt > $1.updatedAt })
        persistState()
    }

    func exportInvite(for sessionID: String? = nil) throws -> String {
        let sid = sessionID ?? selectedSessionID
        guard let sid,
              let session = sessions.first(where: { $0.id == sid })
        else {
            throw AppContextError.noInviteSession
        }

        let invite = SessionInvite(
            sessionID: session.id,
            saltBase64: session.saltBase64,
            displayName: session.name
        )
        return try invite.encode()
    }

    func importInvite(_ code: String, password: String) throws -> ChatSession {
        guard !password.isEmpty else {
            throw AppContextError.passwordEmpty
        }

        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AppContextError.inviteEmpty
        }

        let invite = try SessionInvite.decode(trimmed)
        let now = Date()

        let importedName = invite.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = importedName.isEmpty ? "Session-\(invite.sessionID)" : importedName

        var importedSession: ChatSession
        if let index = sessions.firstIndex(where: { $0.id == invite.sessionID }) {
            importedSession = sessions[index]
            importedSession.name = finalName
            importedSession.saltBase64 = invite.saltBase64
            importedSession.isEnabled = true
            importedSession.updatedAt = now
            sessions[index] = importedSession
        } else {
            importedSession = try ChatSession.make(
                name: finalName,
                now: now,
                sessionID: invite.sessionID,
                saltBase64: invite.saltBase64
            )
            sessions.append(importedSession)
        }

        try vault.setPassword(password, for: invite.sessionID)

        selectedSessionID = invite.sessionID
        sessions.sort(by: { $0.updatedAt > $1.updatedAt })
        persistState()
        return importedSession
    }

    func encryptAndRecord(plaintext: String, channel: MessageChannel) throws -> String {
        guard let session = selectedSession else {
            throw AppContextError.noSelectedSession
        }

        guard let password = try vault.password(for: session.id), !password.isEmpty else {
            throw AppContextError.noPasswordInKeychain
        }

        let ciphertext = try messenger.encrypt(plaintext: plaintext, session: session, password: password)

        repository.appendMessage(
            ConversationMessage(
                sessionID: session.id,
                direction: .outgoing,
                channel: channel,
                ciphertext: ciphertext,
                plaintext: plaintext,
                status: .sent
            )
        )

        touchSession(session.id)
        persistState()
        return ciphertext
    }

    @discardableResult
    func decryptAndRecord(ciphertext: String, channel: MessageChannel) throws -> SecureMessenger.DecryptionOutput {
        let canonical = SecureMessenger.canonicalCiphertext(ciphertext) ?? ciphertext
        let output = try messenger.decrypt(message: canonical) { [weak self] sessionID in
            guard let self else {
                return nil
            }
            guard let session = self.sessions.first(where: { $0.id == sessionID }) else {
                return nil
            }
            guard session.isEnabled else {
                throw SecureMessenger.CryptoError.sessionDisabled
            }
            return try self.vault.password(for: sessionID)
        }

        repository.appendMessage(
            ConversationMessage(
                sessionID: output.sessionID,
                direction: .incoming,
                channel: channel,
                ciphertext: canonical,
                plaintext: output.plaintext,
                status: .decrypted
            )
        )

        selectedSessionID = output.sessionID
        touchSession(output.sessionID)
        persistState()
        return output
    }

    func loadMessagesForSelectedSession() -> [ConversationMessage] {
        guard let sid = selectedSessionID else {
            return []
        }
        return repository.loadMessages(sessionID: sid)
    }

    func clearMessagesForSelectedSession() {
        guard let sid = selectedSessionID else {
            return
        }
        repository.clearMessages(sessionID: sid)
        notifyStateChanged()
    }

    func markLatestOutgoingAsMacAuto() {
        guard let sid = selectedSessionID else {
            return
        }
        repository.updateLatestOutgoingChannel(sessionID: sid, to: .wechatMacAuto)
        notifyStateChanged()
    }

    func updateSettings(_ mutate: (inout SecureChatSettings) -> Void) {
        mutate(&settings)
        if settings.clearAfterSeconds < 15 {
            settings.clearAfterSeconds = 15
        }
        if settings.clearAfterSeconds > 300 {
            settings.clearAfterSeconds = 300
        }

        localizer.setLanguage(settings.language)
        weChatChannel.setBoundWindowTitle(settings.boundWeChatWindowTitle)
        persistState()
    }

    func persistBoundWindowTitle() {
        settings.boundWeChatWindowTitle = weChatChannel.boundWindowTitle
        persistState()
    }

    func localizedError(_ error: Error) -> String {
        if let contextError = error as? AppContextError {
            switch contextError {
            case .noSelectedSession:
                return localizer.text("No active session")
            case .sessionNameEmpty:
                return localizer.text("Session name is required.")
            case .passwordEmpty:
                return localizer.text("Password is required.")
            case .inviteEmpty:
                return localizer.text("Invite code is empty.")
            case .noPasswordInKeychain:
                return localizer.text("No password found for this session.")
            case .noInviteSession:
                return localizer.text("No active session for invite.")
            }
        }

        if let inviteError = error as? InviteError {
            switch inviteError {
            case .invalidPrefix:
                return localizer.text("Invalid invite prefix.")
            case .invalidPayload:
                return localizer.text("Invite payload is invalid.")
            case .unsupportedVersion(let v):
                return localizer.format("Invite version %@ is not supported.", "\(v)")
            case .invalidSessionID:
                return localizer.text("Invite session ID is invalid.")
            case .invalidSalt:
                return localizer.text("Invite salt is invalid.")
            }
        }

        if let cryptoError = error as? SecureMessenger.CryptoError {
            switch cryptoError {
            case .emptyPlaintext:
                return localizer.text("Plaintext is empty.")
            case .invalidPrefix:
                return localizer.text("Ciphertext prefix is invalid.")
            case .invalidPayload:
                return localizer.text("Ciphertext payload is broken or unsupported.")
            case .invalidSalt:
                return localizer.text("Session salt is invalid.")
            case .invalidNonce:
                return localizer.text("Ciphertext nonce is invalid.")
            case .invalidEncoding:
                return localizer.text("Message text encoding failed.")
            case .missingPassword:
                return localizer.text("No password found for this session.")
            case .sessionDisabled:
                return localizer.text("This session is paused.")
            case .unsupportedVersion(let version):
                return localizer.format("Ciphertext version %@ is not supported.", "\(version)")
            case .authenticationFailed:
                return localizer.text("Authentication failed. Password may be wrong or message is tampered.")
            case .keyDerivationFailed(let status):
                return localizer.format("Key derivation failed (%@).", "\(status)")
            case .randomGenerationFailed(let status):
                return localizer.format("Random generation failed (%@).", "\(status)")
            }
        }

        if let channelError = error as? WeChatChannelError {
            switch channelError {
            case .unsupportedPlatform:
                return localizer.text("WeChat channel unavailable on this device.")
            case .emptyResponse:
                return localizer.text("Clipboard is empty.")
            case .permissionDenied:
                return localizer.text("Accessibility permission is required for WeChat channel control.")
            case .weChatNotRunning:
                return localizer.text("WeChat is not running.")
            case .windowNotOpen:
                return localizer.text("WeChat window is not open.")
            case .boundWindowMissing:
                return localizer.text("Bound WeChat window disappeared. Rebind and retry.")
            case .scriptFailed(let detail):
                return detail
            }
        }

        return error.localizedDescription
    }

    private func touchSession(_ sessionID: String) {
        guard let index = sessions.firstIndex(where: { $0.id == sessionID }) else {
            return
        }
        sessions[index].updatedAt = Date()
        sessions.sort(by: { $0.updatedAt > $1.updatedAt })
    }

    private func persistState() {
        repository.saveSessions(sessions)
        repository.saveSelectedSessionID(selectedSessionID)
        repository.saveSettings(settings)
        notifyStateChanged()
    }

    private func notifyStateChanged() {
        NotificationCenter.default.post(name: .secureChatStateDidChange, object: self)
    }
}
