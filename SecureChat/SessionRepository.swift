import Foundation
import CryptoKit
import Security

enum SharedStorage {
    static let appGroupIdentifier = "group.liyuSoftware.SecureChat"

    static func defaults() -> UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}

enum PlaintextDisplayMode: Int, Codable, CaseIterable {
    case always = 0
    case tapToReveal = 1
    case holdToReveal = 2

    var localizationKey: String {
        switch self {
        case .always:
            return "Always"
        case .tapToReveal:
            return "Tap"
        case .holdToReveal:
            return "Hold"
        }
    }
}

struct SecureChatSettings: Codable {
    var autoReadClipboard: Bool = false
    var displayMode: PlaintextDisplayMode = .tapToReveal
    var clearOnBackground: Bool = true
    var clearAfterSeconds: Int = 45
    var language: AppLanguage = .zhHans
    var boundWeChatWindowTitle: String? = nil

    enum CodingKeys: String, CodingKey {
        case autoReadClipboard
        case displayMode
        case clearOnBackground
        case clearAfterSeconds
        case language
        case boundWeChatWindowTitle
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        autoReadClipboard = try container.decodeIfPresent(Bool.self, forKey: .autoReadClipboard) ?? false
        displayMode = try container.decodeIfPresent(PlaintextDisplayMode.self, forKey: .displayMode) ?? .tapToReveal
        clearOnBackground = try container.decodeIfPresent(Bool.self, forKey: .clearOnBackground) ?? true
        clearAfterSeconds = try container.decodeIfPresent(Int.self, forKey: .clearAfterSeconds) ?? 45
        language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .zhHans
        boundWeChatWindowTitle = try container.decodeIfPresent(String.self, forKey: .boundWeChatWindowTitle)
    }
}

struct ChatSession: Codable, Equatable {
    var id: String
    var name: String
    var isEnabled: Bool
    var saltBase64: String
    var createdAt: Date
    var updatedAt: Date

    var keyIdentifier: String {
        let digest = SHA256.hash(data: Data("\(id)|\(saltBase64)".utf8))
        return digest.prefix(3).map { String(format: "%02X", $0) }.joined()
    }

    static func make(name: String, now: Date = Date(), sessionID: String? = nil, saltBase64: String? = nil) throws -> ChatSession {
        let sid = try sessionID ?? randomSessionID()
        let salt = try saltBase64 ?? generateSaltBase64()
        return ChatSession(
            id: sid,
            name: name,
            isEnabled: true,
            saltBase64: salt,
            createdAt: now,
            updatedAt: now
        )
    }

    static func generateSaltBase64() throws -> String {
        try secureRandomData(length: 16).base64EncodedString()
    }

    private static func randomSessionID() throws -> String {
        try secureRandomData(length: 4).map { String(format: "%02X", $0) }.joined()
    }

    private static func secureRandomData(length: Int) throws -> Data {
        var data = Data(count: length)
        let status = data.withUnsafeMutableBytes { buffer -> Int32 in
            guard let baseAddress = buffer.baseAddress else {
                return errSecParam
            }
            return SecRandomCopyBytes(kSecRandomDefault, length, baseAddress)
        }
        guard status == errSecSuccess else {
            throw KeychainVaultError.unexpectedStatus(status)
        }
        return data
    }
}

enum InviteError: Error {
    case invalidPrefix
    case invalidPayload
    case unsupportedVersion(Int)
    case invalidSessionID
    case invalidSalt
}

struct SessionInvite: Codable, Equatable {
    static let prefix = "SCINV1:"

    var version: Int
    var sessionID: String
    var saltBase64: String
    var displayName: String

    init(version: Int = 1, sessionID: String, saltBase64: String, displayName: String) {
        self.version = version
        self.sessionID = sessionID
        self.saltBase64 = saltBase64
        self.displayName = displayName
    }

    func encode() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(self)
        return Self.prefix + data.base64EncodedString()
    }

    static func decode(_ code: String) throws -> SessionInvite {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix(Self.prefix) else {
            throw InviteError.invalidPrefix
        }

        let encoded = String(trimmed.dropFirst(Self.prefix.count))
        guard let data = Data(base64Encoded: encoded) else {
            throw InviteError.invalidPayload
        }

        guard let invite = try? JSONDecoder().decode(SessionInvite.self, from: data) else {
            throw InviteError.invalidPayload
        }

        guard invite.version == 1 else {
            throw InviteError.unsupportedVersion(invite.version)
        }

        guard invite.sessionID.range(of: "^[A-F0-9]{8}$", options: .regularExpression) != nil else {
            throw InviteError.invalidSessionID
        }

        guard let salt = Data(base64Encoded: invite.saltBase64), salt.count == 16 else {
            throw InviteError.invalidSalt
        }

        return invite
    }
}

enum MessageDirection: String, Codable {
    case outgoing
    case incoming
}

enum MessageChannel: String, Codable {
    case wechatMacAuto
    case wechatManual
    case clipboard
}

enum MessageStatus: String, Codable {
    case sent
    case decrypted
    case failed
}

struct ConversationMessage: Codable, Equatable {
    var id: String
    var sessionID: String
    var direction: MessageDirection
    var channel: MessageChannel
    var ciphertext: String
    var plaintext: String
    var timestamp: Date
    var status: MessageStatus

    init(
        id: String = UUID().uuidString,
        sessionID: String,
        direction: MessageDirection,
        channel: MessageChannel,
        ciphertext: String,
        plaintext: String,
        timestamp: Date = Date(),
        status: MessageStatus
    ) {
        self.id = id
        self.sessionID = sessionID
        self.direction = direction
        self.channel = channel
        self.ciphertext = ciphertext
        self.plaintext = plaintext
        self.timestamp = timestamp
        self.status = status
    }
}

final class SessionRepository {
    private let defaults: UserDefaults

    private let sessionsKey = "securechat.sessions.v1"
    private let selectedSessionKey = "securechat.selected-session.v1"
    private let settingsKey = "securechat.settings.v1"
    private let messagesKey = "securechat.messages.v1"

    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(defaults: UserDefaults = SharedStorage.defaults()) {
        self.defaults = defaults

        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func loadSessions() -> [ChatSession] {
        guard let data = defaults.data(forKey: sessionsKey) else {
            return []
        }
        return (try? decoder.decode([ChatSession].self, from: data)) ?? []
    }

    func saveSessions(_ sessions: [ChatSession]) {
        guard let data = try? encoder.encode(sessions) else {
            return
        }
        defaults.set(data, forKey: sessionsKey)
    }

    func loadSelectedSessionID() -> String? {
        defaults.string(forKey: selectedSessionKey)
    }

    func saveSelectedSessionID(_ sessionID: String?) {
        defaults.set(sessionID, forKey: selectedSessionKey)
    }

    func loadSettings() -> SecureChatSettings {
        guard let data = defaults.data(forKey: settingsKey) else {
            return SecureChatSettings()
        }
        return (try? decoder.decode(SecureChatSettings.self, from: data)) ?? SecureChatSettings()
    }

    func saveSettings(_ settings: SecureChatSettings) {
        guard let data = try? encoder.encode(settings) else {
            return
        }
        defaults.set(data, forKey: settingsKey)
    }

    func loadAllMessages() -> [ConversationMessage] {
        guard let data = defaults.data(forKey: messagesKey) else {
            return []
        }
        return (try? decoder.decode([ConversationMessage].self, from: data)) ?? []
    }

    func saveAllMessages(_ messages: [ConversationMessage]) {
        guard let data = try? encoder.encode(messages) else {
            return
        }
        defaults.set(data, forKey: messagesKey)
    }

    func loadMessages(sessionID: String) -> [ConversationMessage] {
        loadAllMessages()
            .filter { $0.sessionID == sessionID }
            .sorted(by: { $0.timestamp < $1.timestamp })
    }

    func appendMessage(_ message: ConversationMessage, limitPerSession: Int = 500) {
        var all = loadAllMessages()
        all.append(message)

        let grouped = Dictionary(grouping: all, by: { $0.sessionID })
        var normalized: [ConversationMessage] = []

        for (_, values) in grouped {
            let sorted = values.sorted(by: { $0.timestamp < $1.timestamp })
            let sliced = Array(sorted.suffix(limitPerSession))
            normalized.append(contentsOf: sliced)
        }

        normalized.sort(by: { $0.timestamp < $1.timestamp })
        saveAllMessages(normalized)
    }

    func clearMessages(sessionID: String) {
        let filtered = loadAllMessages().filter { $0.sessionID != sessionID }
        saveAllMessages(filtered)
    }

    func updateLatestOutgoingChannel(sessionID: String, to channel: MessageChannel) {
        var all = loadAllMessages()
        guard let index = all.lastIndex(where: { $0.sessionID == sessionID && $0.direction == .outgoing }) else {
            return
        }
        all[index].channel = channel
        saveAllMessages(all)
    }
}

enum KeychainVaultError: Error, LocalizedError {
    case unexpectedStatus(OSStatus)

    var errorDescription: String? {
        switch self {
        case .unexpectedStatus(let status):
            return "Keychain status: \(status)"
        }
    }
}

final class KeychainVault {
    private let service = "com.securechat.session-password"
    private let fallbackPasswordsKey = "securechat.keychain-fallback-passwords.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = SharedStorage.defaults()) {
        self.defaults = defaults
    }

    func setPassword(_ password: String, for sessionID: String) throws {
        let deleteQuery = baseQuery(sessionID: sessionID)
        let deleteStatus = SecItemDelete(deleteQuery as CFDictionary)
        if deleteStatus != errSecSuccess && deleteStatus != errSecItemNotFound && deleteStatus != errSecMissingEntitlement {
            throw KeychainVaultError.unexpectedStatus(deleteStatus)
        }

        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainVaultError.unexpectedStatus(errSecParam)
        }

        var addQuery = deleteQuery
        addQuery[kSecValueData as String] = passwordData
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        if status == errSecMissingEntitlement {
            setFallbackPassword(password, for: sessionID)
            return
        }

        guard status == errSecSuccess else {
            throw KeychainVaultError.unexpectedStatus(status)
        }

        removeFallbackPassword(for: sessionID)
    }

    func password(for sessionID: String) throws -> String? {
        var query = baseQuery(sessionID: sessionID)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound || status == errSecMissingEntitlement {
            return fallbackPassword(for: sessionID)
        }

        guard status == errSecSuccess else {
            throw KeychainVaultError.unexpectedStatus(status)
        }
        guard
            let passwordData = result as? Data,
            let password = String(data: passwordData, encoding: .utf8)
        else {
            throw KeychainVaultError.unexpectedStatus(errSecDecode)
        }

        return password
    }

    private func fallbackPassword(for sessionID: String) -> String? {
        loadFallbackPasswords()[sessionID]
    }

    private func setFallbackPassword(_ password: String, for sessionID: String) {
        var all = loadFallbackPasswords()
        all[sessionID] = password
        saveFallbackPasswords(all)
    }

    private func removeFallbackPassword(for sessionID: String) {
        var all = loadFallbackPasswords()
        all.removeValue(forKey: sessionID)
        saveFallbackPasswords(all)
    }

    private func loadFallbackPasswords() -> [String: String] {
        guard let data = defaults.data(forKey: fallbackPasswordsKey),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data)
        else {
            return [:]
        }
        return decoded
    }

    private func saveFallbackPasswords(_ values: [String: String]) {
        guard let data = try? JSONEncoder().encode(values) else {
            return
        }
        defaults.set(data, forKey: fallbackPasswordsKey)
    }

    private func baseQuery(sessionID: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: sessionID
        ]
    }
}
