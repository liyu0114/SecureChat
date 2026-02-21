//
//  ViewController.swift
//  SecureChat
//
//  Created by liyu on 2026/2/20.
//

import UIKit
import CryptoKit
import CommonCrypto
import Security
import Darwin

enum SharedStorage {
    static let appGroupIdentifier = "group.liyuSoftware.SecureChat"

    static func defaults() -> UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}

enum AppLanguage: String, Codable, CaseIterable {
    case zhHans = "zh-Hans"
    case en = "en"
}

final class Localizer {
    private(set) var language: AppLanguage = .zhHans
    private let fallbackLanguage: AppLanguage = .zhHans

    private let dictionary: [String: [AppLanguage: String]] = [
        "Always": [.zhHans: "常显", .en: "Always"],
        "Tap": [.zhHans: "点击", .en: "Tap"],
        "Hold": [.zhHans: "按住", .en: "Hold"],
        "Plaintext is empty.": [.zhHans: "明文为空。", .en: "Plaintext is empty."],
        "Ciphertext prefix is invalid.": [.zhHans: "密文前缀无效。", .en: "Ciphertext prefix is invalid."],
        "Ciphertext payload is broken or unsupported.": [.zhHans: "密文载荷损坏或不受支持。", .en: "Ciphertext payload is broken or unsupported."],
        "Session salt is invalid.": [.zhHans: "会话盐值无效。", .en: "Session salt is invalid."],
        "Ciphertext nonce is invalid.": [.zhHans: "密文随机数无效。", .en: "Ciphertext nonce is invalid."],
        "Message text encoding failed.": [.zhHans: "消息文本编码失败。", .en: "Message text encoding failed."],
        "No password found for this session.": [.zhHans: "未找到该会话口令。", .en: "No password found for this session."],
        "This session is paused.": [.zhHans: "该会话已暂停。", .en: "This session is paused."],
        "Ciphertext version %@ is not supported.": [.zhHans: "不支持密文版本 %@。", .en: "Ciphertext version %@ is not supported."],
        "Authentication failed. Password may be wrong or message is tampered.": [.zhHans: "认证失败，口令错误或消息被篡改。", .en: "Authentication failed. Password may be wrong or message is tampered."],
        "Key derivation failed (%@).": [.zhHans: "密钥派生失败（%@）。", .en: "Key derivation failed (%@)."],
        "Random generation failed (%@).": [.zhHans: "随机数生成失败（%@）。", .en: "Random generation failed (%@)."],
        "Select Session": [.zhHans: "选择会话", .en: "Select Session"],
        "Create / Update Session": [.zhHans: "创建 / 更新会话", .en: "Create / Update Session"],
        "Encrypt": [.zhHans: "加密", .en: "Encrypt"],
        "Copy Ciphertext": [.zhHans: "复制密文", .en: "Copy Ciphertext"],
        "Bind WeChat Window": [.zhHans: "接管当前微信窗口", .en: "Bind WeChat Window"],
        "Send to WeChat": [.zhHans: "发送到微信", .en: "Send to WeChat"],
        "Read Clipboard": [.zhHans: "读取剪贴板", .en: "Read Clipboard"],
        "Read WeChat Last Sent": [.zhHans: "回读微信上一条已发送", .en: "Read WeChat Last Sent"],
        "Decrypt": [.zhHans: "解密", .en: "Decrypt"],
        "Reveal": [.zhHans: "显示明文", .en: "Reveal"],
        "Copy Plaintext": [.zhHans: "复制明文", .en: "Copy Plaintext"],
        "Session name (for one contact)": [.zhHans: "会话名称（对应联系人）", .en: "Session name (for one contact)"],
        "Shared password": [.zhHans: "共享口令", .en: "Shared password"],
        "No decrypted plaintext.": [.zhHans: "暂无解密明文。", .en: "No decrypted plaintext."],
        "SecureChat MVP": [.zhHans: "SecureChat 最小可用版", .en: "SecureChat MVP"],
        "Usage Guide": [.zhHans: "使用说明", .en: "How to Use"],
        "Usage Steps": [
            .zhHans: "1. 在“会话”输入联系人名称和共享口令，点击“创建 / 更新会话”。\n2. 在微信中点开目标聊天窗口，回到 SecureChat 点击“接管当前微信窗口”。\n3. 在“加密”输入明文并点击“加密”，再点“发送到微信”。\n4. 可点“回读微信上一条已发送”自动回读并解密，或手动用“读取剪贴板”再“解密”。",
            .en: "1. In Session, enter contact name and shared password, then tap Create / Update Session.\n2. Open the target chat window in WeChat, return to SecureChat, and tap Bind WeChat Window.\n3. Enter plaintext, tap Encrypt, then tap Send to WeChat.\n4. Tap Read WeChat Last Sent for loopback decrypt, or use Read Clipboard then Decrypt manually."
        ],
        "Session": [.zhHans: "会话", .en: "Session"],
        "Session Enabled": [.zhHans: "会话开关", .en: "Session Enabled"],
        "Type plaintext, encrypt, then copy ciphertext to WeChat.": [.zhHans: "输入明文后加密，再复制密文到微信发送。", .en: "Type plaintext, encrypt, then copy ciphertext to WeChat."],
        "Use WeChat active chat as a transport channel (macOS).": [.zhHans: "将微信聊天窗口作为传输通道（仅 macOS）。", .en: "Use WeChat chat windows as a transport channel (macOS)."],
        "No WeChat window bound. Will use current WeChat main window.": [.zhHans: "未接管窗口，将使用微信当前主窗口。", .en: "No WeChat window bound. Will use current WeChat main window."],
        "Bound WeChat window: %@": [.zhHans: "已接管微信窗口：%@", .en: "Bound WeChat window: %@"],
        "Paste ciphertext or read from clipboard.": [.zhHans: "粘贴密文或从剪贴板读取。", .en: "Paste ciphertext or read from clipboard."],
        "Settings": [.zhHans: "设置", .en: "Settings"],
        "Auto Read Clipboard": [.zhHans: "自动读取剪贴板", .en: "Auto Read Clipboard"],
        "Clear On Background": [.zhHans: "后台清空", .en: "Clear On Background"],
        "Plaintext Display": [.zhHans: "明文展示", .en: "Plaintext Display"],
        "Timeout": [.zhHans: "超时", .en: "Timeout"],
        "Status": [.zhHans: "状态", .en: "Status"],
        "Language": [.zhHans: "语言", .en: "Language"],
        "Ready.": [.zhHans: "就绪。", .en: "Ready."],
        "Auto-clear timeout: %@s": [.zhHans: "自动清空超时：%@秒", .en: "Auto-clear timeout: %@s"],
        "Current Session: %@": [.zhHans: "当前会话：%@", .en: "Current Session: %@"],
        "ENABLED": [.zhHans: "已启用", .en: "ENABLED"],
        "PAUSED": [.zhHans: "已暂停", .en: "PAUSED"],
        "%@ | Session %@ | Key#%@": [.zhHans: "%@ | 会话 %@ | Key#%@", .en: "%@ | Session %@ | Key#%@"],
        "No active session. Create or select one before encrypting/decrypting.": [.zhHans: "当前无激活会话，请先创建或选择会话后再加解密。", .en: "No active session. Create or select one before encrypting/decrypting."],
        "Potential replay/out-of-window message.": [.zhHans: "可能是重放消息或超出时间窗。", .en: "Potential replay/out-of-window message."],
        "Clipboard decrypted from session %@.%@": [.zhHans: "已从会话 %@ 解密剪贴板内容。%@", .en: "Clipboard decrypted from session %@.%@"],
        "Decrypted at %@.%@": [.zhHans: "已在 %@ 解密。%@", .en: "Decrypted at %@.%@"],
        "Clipboard is empty.": [.zhHans: "剪贴板为空。", .en: "Clipboard is empty."],
        "Clipboard content is not SecureChat ciphertext.": [.zhHans: "剪贴板内容不是 SecureChat 密文。", .en: "Clipboard content is not SecureChat ciphertext."],
        "Always Visible": [.zhHans: "始终显示", .en: "Always Visible"],
        "Hide": [.zhHans: "隐藏", .en: "Hide"],
        "Plaintext hidden. Tap Reveal.": [.zhHans: "明文已隐藏，点击“显示明文”查看。", .en: "Plaintext hidden. Tap Reveal."],
        "Press and Hold": [.zhHans: "按住显示", .en: "Press and Hold"],
        "Plaintext hidden. Press and hold to show.": [.zhHans: "明文已隐藏，按住按钮显示。", .en: "Plaintext hidden. Press and hold to show."],
        "Plaintext auto-cleared.": [.zhHans: "明文已自动清空。", .en: "Plaintext auto-cleared."],
        "Sensitive content cleared in background.": [.zhHans: "已在后台清空敏感内容。", .en: "Sensitive content cleared in background."],
        "Choose Session": [.zhHans: "选择会话", .en: "Choose Session"],
        "Create New Session": [.zhHans: "创建新会话", .en: "Create New Session"],
        "on": [.zhHans: "开", .en: "on"],
        "off": [.zhHans: "关", .en: "off"],
        "Cancel": [.zhHans: "取消", .en: "Cancel"],
        "Session name is required.": [.zhHans: "请输入会话名称。", .en: "Session name is required."],
        "Password is required.": [.zhHans: "请输入口令。", .en: "Password is required."],
        "Session saved. Password stored in Keychain.": [.zhHans: "会话已保存，口令已存入钥匙串。", .en: "Session saved. Password stored in Keychain."],
        "Failed to save session: %@": [.zhHans: "保存会话失败：%@", .en: "Failed to save session: %@"],
        "enabled": [.zhHans: "已启用", .en: "enabled"],
        "paused": [.zhHans: "已暂停", .en: "paused"],
        "Session %@ is %@.": [.zhHans: "会话 %@ 已%@。", .en: "Session %@ is %@."],
        "Select a session first.": [.zhHans: "请先选择会话。", .en: "Select a session first."],
        "No session password in Keychain.": [.zhHans: "钥匙串中不存在该会话口令。", .en: "No session password in Keychain."],
        "Encryption success. Copy ciphertext and send in WeChat.": [.zhHans: "加密成功，请复制密文并发送到微信。", .en: "Encryption success. Copy ciphertext and send in WeChat."],
        "Encryption failed: %@": [.zhHans: "加密失败：%@", .en: "Encryption failed: %@"],
        "No ciphertext to copy.": [.zhHans: "没有可复制的密文。", .en: "No ciphertext to copy."],
        "Ciphertext copied.": [.zhHans: "密文已复制。", .en: "Ciphertext copied."],
        "Copied. On Mac paste with Command+V in WeChat.": [.zhHans: "已复制。Mac 微信请使用 Command+V 粘贴。", .en: "Copied. On Mac paste with Command+V in WeChat."],
        "WeChat window captured.": [.zhHans: "已接管当前微信窗口。", .en: "WeChat window captured."],
        "Accessibility permission is required for WeChat channel control.": [.zhHans: "微信通道需要辅助功能权限。", .en: "Accessibility permission is required for WeChat channel control."],
        "Please enable accessibility for SecureChat in System Settings > Privacy & Security > Accessibility, then retry. For command-line automation, also enable Codex/Xcode/Terminal.": [.zhHans: "请在“系统设置 > 隐私与安全性 > 辅助功能”中允许 SecureChat，然后重试。若做命令行自动化，还需允许 Codex/Xcode/Terminal。", .en: "Please enable accessibility for SecureChat in System Settings > Privacy & Security > Accessibility, then retry. For command-line automation, also enable Codex/Xcode/Terminal."],
        "Open Accessibility Settings": [.zhHans: "打开辅助功能设置", .en: "Open Accessibility Settings"],
        "WeChat is not running.": [.zhHans: "微信未运行。", .en: "WeChat is not running."],
        "WeChat window is not open.": [.zhHans: "微信窗口未打开。", .en: "WeChat window is not open."],
        "Bound WeChat window disappeared. Rebind and retry.": [.zhHans: "已接管的微信窗口不存在，请重新接管后再试。", .en: "Bound WeChat window disappeared. Rebind and retry."],
        "Ciphertext sent to active WeChat chat.": [.zhHans: "密文已发送到微信当前会话。", .en: "Ciphertext sent to active WeChat chat."],
        "Read last sent WeChat message and decrypted.": [.zhHans: "已回读微信上一条已发送消息并完成解密。", .en: "Read last sent WeChat message and decrypted."],
        "Read fallback used local sent ciphertext.": [.zhHans: "未能直接回读微信消息，已回退使用最近发送密文并完成解密。", .en: "Direct WeChat readback failed; decrypted with the most recently sent ciphertext fallback."],
        "WeChat message is not SecureChat ciphertext.": [.zhHans: "微信回读内容不是 SecureChat 密文。", .en: "WeChat message is not SecureChat ciphertext."],
        "WeChat channel unavailable on this device.": [.zhHans: "当前设备不支持微信自动化通道。", .en: "WeChat channel unavailable on this device."],
        "WeChat channel failed: %@": [.zhHans: "微信通道失败：%@", .en: "WeChat channel failed: %@"],
        "Clipboard write failed.": [.zhHans: "写入剪贴板失败。", .en: "Clipboard write failed."],
        "Ciphertext is empty.": [.zhHans: "密文为空。", .en: "Ciphertext is empty."],
        "No plaintext to copy.": [.zhHans: "没有可复制的明文。", .en: "No plaintext to copy."],
        "Plaintext copied.": [.zhHans: "明文已复制。", .en: "Plaintext copied."],
        "Settings updated.": [.zhHans: "设置已更新。", .en: "Settings updated."],
        "Display mode set to %@.": [.zhHans: "展示模式已切换为 %@。", .en: "Display mode set to %@."],
        "Auto-clear timeout updated.": [.zhHans: "自动清空超时已更新。", .en: "Auto-clear timeout updated."],
        "Language switched.": [.zhHans: "语言已切换。", .en: "Language switched."],
        "Operation Result": [.zhHans: "操作结果", .en: "Operation Result"],
        "Error": [.zhHans: "错误", .en: "Error"],
        "OK": [.zhHans: "确定", .en: "OK"],
        "Session %@ created or updated successfully.": [.zhHans: "会话 %@ 创建或更新成功。", .en: "Session %@ created or updated successfully."],
        "中文": [.zhHans: "中文", .en: "中文"],
        "English": [.zhHans: "English", .en: "English"]
    ]

    init() {}

    func setLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func text(_ key: String) -> String {
        dictionary[key]?[language] ?? dictionary[key]?[fallbackLanguage] ?? key
    }
}

enum PlaintextDisplayMode: Int, Codable, CaseIterable {
    case always = 0
    case tapToReveal = 1
    case holdToReveal = 2

    var key: String {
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
    var displayMode: PlaintextDisplayMode = .holdToReveal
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
        displayMode = try container.decodeIfPresent(PlaintextDisplayMode.self, forKey: .displayMode) ?? .holdToReveal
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

    static func make(name: String, now: Date = Date()) throws -> ChatSession {
        let sessionID = try randomSessionID()
        return ChatSession(
            id: sessionID,
            name: name,
            isEnabled: true,
            saltBase64: try generateSaltBase64(),
            createdAt: now,
            updatedAt: now
        )
    }

    static func generateSaltBase64() throws -> String {
        try secureRandomData(length: 16).base64EncodedString()
    }

    private static func randomSessionID() throws -> String {
        let bytes = try secureRandomData(length: 4)
        return bytes.map { String(format: "%02X", $0) }.joined()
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

final class SessionRepository {
    private let defaults: UserDefaults
    private let sessionsKey = "securechat.sessions.v1"
    private let selectedSessionKey = "securechat.selected-session.v1"
    private let settingsKey = "securechat.settings.v1"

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

final class SecureMessenger {
    static let protocolPrefix = "$WENC1:"

    static func canonicalCiphertext(_ message: String) -> String? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }

        if trimmed.hasPrefix(protocolPrefix) {
            return trimmed
        }

        guard let markerRange = trimmed.range(of: "WENC1:") else {
            return nil
        }

        let payload = String(trimmed[markerRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !payload.isEmpty else {
            return nil
        }

        return protocolPrefix + payload
    }

    struct Payload: Codable, Equatable {
        var v: Int
        var sid: String
        var salt: String
        var ts: Int64
        var n: String
        var c: String
        var t: String
    }

    struct DecryptionOutput {
        let plaintext: String
        let sessionID: String
        let timestamp: Date
        let replayWarning: Bool
    }

    enum CryptoError: Error, Equatable, LocalizedError {
        case emptyPlaintext
        case invalidPrefix
        case invalidPayload
        case invalidSalt
        case invalidNonce
        case invalidEncoding
        case missingPassword
        case sessionDisabled
        case unsupportedVersion(Int)
        case authenticationFailed
        case keyDerivationFailed(Int32)
        case randomGenerationFailed(Int32)

        var userMessage: String {
            switch self {
            case .emptyPlaintext:
                return "Plaintext is empty."
            case .invalidPrefix:
                return "Ciphertext prefix is invalid."
            case .invalidPayload:
                return "Ciphertext payload is broken or unsupported."
            case .invalidSalt:
                return "Session salt is invalid."
            case .invalidNonce:
                return "Ciphertext nonce is invalid."
            case .invalidEncoding:
                return "Message text encoding failed."
            case .missingPassword:
                return "No password found for this session."
            case .sessionDisabled:
                return "This session is paused."
            case .unsupportedVersion(let version):
                return "Ciphertext version \(version) is not supported."
            case .authenticationFailed:
                return "Authentication failed. Password may be wrong or message is tampered."
            case .keyDerivationFailed(let status):
                return "Key derivation failed (\(status))."
            case .randomGenerationFailed(let status):
                return "Random generation failed (\(status))."
            }
        }

        var errorDescription: String? {
            userMessage
        }
    }

    private let keyLength = 32
    private let pbkdf2Rounds = 150_000
    private let replayWindow: TimeInterval = 48 * 60 * 60
    private let now: () -> Date

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    func encrypt(plaintext: String, session: ChatSession, password: String) throws -> String {
        guard session.isEnabled else {
            throw CryptoError.sessionDisabled
        }

        let trimmed = plaintext.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw CryptoError.emptyPlaintext
        }

        guard let salt = Data(base64Encoded: session.saltBase64) else {
            throw CryptoError.invalidSalt
        }

        let key = try deriveKey(password: password, salt: salt)
        let nonceData = try randomData(length: 12)
        let nonce = try AES.GCM.Nonce(data: nonceData)
        let plaintextData = Data(plaintext.utf8)
        let sealed = try AES.GCM.seal(plaintextData, using: key, nonce: nonce)

        let payload = Payload(
            v: 1,
            sid: session.id,
            salt: session.saltBase64,
            ts: Int64(now().timeIntervalSince1970),
            n: nonceData.base64EncodedString(),
            c: sealed.ciphertext.base64EncodedString(),
            t: sealed.tag.base64EncodedString()
        )

        return try encodeMessage(payload: payload)
    }

    func decrypt(message: String, passwordResolver: (String) throws -> String?) throws -> DecryptionOutput {
        let payload = try decodePayload(from: message)

        guard payload.v == 1 else {
            throw CryptoError.unsupportedVersion(payload.v)
        }

        let password = try passwordResolver(payload.sid)
        guard let password, !password.isEmpty else {
            throw CryptoError.missingPassword
        }

        guard let saltData = Data(base64Encoded: payload.salt) else {
            throw CryptoError.invalidSalt
        }

        let nonceData = try decodeBase64(payload.n)
        guard nonceData.count == 12 else {
            throw CryptoError.invalidNonce
        }

        let ciphertext = try decodeBase64(payload.c)
        let tag = try decodeBase64(payload.t)

        let key = try deriveKey(password: password, salt: saltData)
        let nonce = try AES.GCM.Nonce(data: nonceData)
        let box = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)

        let plaintextData: Data
        do {
            plaintextData = try AES.GCM.open(box, using: key)
        } catch {
            throw CryptoError.authenticationFailed
        }

        guard let plaintext = String(data: plaintextData, encoding: .utf8) else {
            throw CryptoError.invalidEncoding
        }

        let timestamp = Date(timeIntervalSince1970: TimeInterval(payload.ts))
        let replayWarning = abs(now().timeIntervalSince(timestamp)) > replayWindow

        return DecryptionOutput(
            plaintext: plaintext,
            sessionID: payload.sid,
            timestamp: timestamp,
            replayWarning: replayWarning
        )
    }

    func decodePayload(from message: String) throws -> Payload {
        guard let canonicalCiphertext = Self.canonicalCiphertext(message) else {
            throw CryptoError.invalidPrefix
        }

        let encoded = String(canonicalCiphertext.dropFirst(Self.protocolPrefix.count))
        guard let payloadData = Data(base64Encoded: encoded) else {
            throw CryptoError.invalidPayload
        }

        do {
            return try JSONDecoder().decode(Payload.self, from: payloadData)
        } catch {
            throw CryptoError.invalidPayload
        }
    }

    func encodeMessage(payload: Payload) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let payloadData = try encoder.encode(payload)
        return Self.protocolPrefix + payloadData.base64EncodedString()
    }

    private func deriveKey(password: String, salt: Data) throws -> SymmetricKey {
        guard !password.isEmpty else {
            throw CryptoError.missingPassword
        }

        var derived = Data(repeating: 0, count: keyLength)
        let passwordLength = password.lengthOfBytes(using: .utf8)

        let status = derived.withUnsafeMutableBytes { derivedBuffer -> Int32 in
            salt.withUnsafeBytes { saltBuffer -> Int32 in
                password.withCString { passwordBuffer -> Int32 in
                    let saltPointer = saltBuffer.bindMemory(to: UInt8.self).baseAddress
                    let keyPointer = derivedBuffer.bindMemory(to: UInt8.self).baseAddress
                    return CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBuffer,
                        passwordLength,
                        saltPointer,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(pbkdf2Rounds),
                        keyPointer,
                        keyLength
                    )
                }
            }
        }

        guard status == kCCSuccess else {
            throw CryptoError.keyDerivationFailed(status)
        }

        return SymmetricKey(data: derived)
    }

    private func decodeBase64(_ value: String) throws -> Data {
        guard let data = Data(base64Encoded: value) else {
            throw CryptoError.invalidPayload
        }
        return data
    }

    private func randomData(length: Int) throws -> Data {
        var data = Data(count: length)
        let status = data.withUnsafeMutableBytes { buffer -> Int32 in
            guard let baseAddress = buffer.baseAddress else {
                return errSecParam
            }
            return SecRandomCopyBytes(kSecRandomDefault, length, baseAddress)
        }

        guard status == errSecSuccess else {
            throw CryptoError.randomGenerationFailed(status)
        }

        return data
    }
}

enum WeChatChannelError: Error, LocalizedError {
    case unsupportedPlatform
    case emptyResponse
    case permissionDenied
    case weChatNotRunning
    case windowNotOpen
    case boundWindowMissing(String)
    case scriptFailed(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedPlatform:
            return "WeChat channel unavailable on this device."
        case .emptyResponse:
            return "Clipboard is empty."
        case .permissionDenied:
            return "Accessibility permission is required for WeChat channel control."
        case .weChatNotRunning:
            return "WeChat is not running."
        case .windowNotOpen:
            return "WeChat window is not open."
        case .boundWindowMissing(let title):
            return "Bound WeChat window is not found: \(title)"
        case .scriptFailed(let detail):
            return detail
        }
    }
}

final class WeChatChannelBridge {
    private(set) var boundWindowTitle: String?
    private(set) var lastReadUsedFallback = false
    private var lastSentCiphertext: String?
#if targetEnvironment(macCatalyst)
    private var boundWindowID: CGWindowID?

    private struct TargetWindow {
        let id: CGWindowID
        let title: String
        let bounds: CGRect
    }

    private enum KeyCode {
        static let a: CGKeyCode = 0
        static let c: CGKeyCode = 8
        static let v: CGKeyCode = 9
        static let delete: CGKeyCode = 51
        static let returnKey: CGKeyCode = 36
        static let upArrow: CGKeyCode = 126
    }
#endif

    var isAvailable: Bool {
#if targetEnvironment(macCatalyst)
        true
#else
        false
#endif
    }

    func setBoundWindowTitle(_ title: String?) {
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let trimmed, !trimmed.isEmpty {
            boundWindowTitle = trimmed
        } else {
            boundWindowTitle = nil
        }
#if targetEnvironment(macCatalyst)
        boundWindowID = nil
#endif
    }

    @discardableResult
    func captureCurrentWindowBinding() throws -> String {
#if targetEnvironment(macCatalyst)
        try validateAccessibility()
        try activateWeChat()
        usleep(220_000)

        guard let target = topMostWeChatWindow() else {
            throw WeChatChannelError.windowNotOpen
        }

        boundWindowID = target.id
        let normalizedTitle = normalizeWindowTitle(target.title)
        boundWindowTitle = normalizedTitle.isEmpty ? nil : normalizedTitle
        return boundWindowTitle ?? ""
#else
        throw WeChatChannelError.unsupportedPlatform
#endif
    }

    func validateAccessibility() throws {
#if targetEnvironment(macCatalyst)
        if CGPreflightPostEventAccess() {
            return
        }
        _ = CGRequestPostEventAccess()
        guard CGPreflightPostEventAccess() else {
            throw WeChatChannelError.permissionDenied
        }
#else
        throw WeChatChannelError.unsupportedPlatform
#endif
    }

    func sendCiphertext(_ ciphertext: String) throws {
#if targetEnvironment(macCatalyst)
        try validateAccessibility()
        try activateWeChat()
        usleep(240_000)

        let target = try resolveTargetWindow()
        let activatePoint = titleBarPoint(for: target.bounds)
        let inputPoint = inputAreaPoint(for: target.bounds)

        UIPasteboard.general.string = ciphertext
        lastSentCiphertext = ciphertext

        try click(at: activatePoint)
        usleep(120_000)
        try click(at: inputPoint)
        usleep(110_000)

        try keyStroke(keyCode: KeyCode.a, flags: [.maskCommand])
        usleep(70_000)
        try keyStroke(keyCode: KeyCode.v, flags: [.maskCommand])
        usleep(90_000)
        try keyStroke(keyCode: KeyCode.returnKey)
#else
        throw WeChatChannelError.unsupportedPlatform
#endif
    }

    func readLastSentMessage() throws -> String {
#if targetEnvironment(macCatalyst)
        lastReadUsedFallback = false
        try validateAccessibility()
        try activateWeChat()
        usleep(240_000)

        let target = try resolveTargetWindow()
        let activatePoint = titleBarPoint(for: target.bounds)
        let inputPoint = inputAreaPoint(for: target.bounds)
        let lastBubblePoint = latestSentBubblePoint(for: target.bounds)

        // Try copying a user-selected message first.
        let sentinel = "__SC_WECHAT_READ_SENTINEL_\(UUID().uuidString)__"
        UIPasteboard.general.string = sentinel
        try click(at: activatePoint)
        usleep(100_000)
        try keyStroke(keyCode: KeyCode.c, flags: [.maskCommand])
        usleep(110_000)
        let firstCopied = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if firstCopied.contains("WENC1:") {
            return firstCopied
        }

        // Fallback #1: edit previous sent message, select all, then copy.
        UIPasteboard.general.string = sentinel
        try click(at: inputPoint)
        usleep(110_000)
        try keyStroke(keyCode: KeyCode.a, flags: [.maskCommand])
        usleep(60_000)
        try keyStroke(keyCode: KeyCode.delete)
        usleep(60_000)
        try keyStroke(keyCode: KeyCode.upArrow)
        usleep(140_000)
        try keyStroke(keyCode: KeyCode.a, flags: [.maskCommand])
        usleep(70_000)
        try keyStroke(keyCode: KeyCode.c, flags: [.maskCommand])
        usleep(120_000)

        let secondCopied = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if secondCopied.contains("WENC1:") {
            return secondCopied
        }

        // Fallback #2: click approximate latest sent bubble location and copy.
        UIPasteboard.general.string = sentinel
        try click(at: lastBubblePoint)
        usleep(120_000)
        try keyStroke(keyCode: KeyCode.c, flags: [.maskCommand])
        usleep(120_000)

        let output = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !output.isEmpty, output != sentinel else {
            if let fallback = lastSentCiphertext, SecureMessenger.canonicalCiphertext(fallback) != nil {
                lastReadUsedFallback = true
                return fallback
            }
            throw WeChatChannelError.emptyResponse
        }
        if SecureMessenger.canonicalCiphertext(output) == nil,
           let fallback = lastSentCiphertext,
           SecureMessenger.canonicalCiphertext(fallback) != nil {
            lastReadUsedFallback = true
            return fallback
        }
        return output
#else
        throw WeChatChannelError.unsupportedPlatform
#endif
    }

#if targetEnvironment(macCatalyst)
    private func normalizeWindowTitle(_ title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func isSameWindowTitle(_ lhs: String, _ rhs: String) -> Bool {
        let a = normalizeWindowTitle(lhs)
        let b = normalizeWindowTitle(rhs)
        if a == b {
            return true
        }
        if a.isEmpty || b.isEmpty {
            return false
        }
        return a.contains(b) || b.contains(a)
    }

    private func weChatWindows() -> [TargetWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        var result: [TargetWindow] = []
        for info in raw {
            guard let ownerName = info[kCGWindowOwnerName as String] as? String,
                  ownerName == "WeChat" || ownerName == "微信" else {
                continue
            }
            guard let layer = info[kCGWindowLayer as String] as? Int, layer == 0 else {
                continue
            }
            guard let windowNumber = info[kCGWindowNumber as String] as? UInt32 else {
                continue
            }
            guard let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict) else {
                continue
            }

            let title = (info[kCGWindowName as String] as? String) ?? ""
            result.append(TargetWindow(id: CGWindowID(windowNumber), title: title, bounds: bounds))
        }

        return result
    }

    private func isLikelyChatWindow(_ window: TargetWindow) -> Bool {
        window.bounds.width >= 500 && window.bounds.height >= 380
    }

    private func topMostWeChatWindow() -> TargetWindow? {
        let candidates = weChatWindows()
        guard !candidates.isEmpty else {
            return nil
        }

        let preferred = candidates.filter { isLikelyChatWindow($0) }
        let pool = preferred.isEmpty ? candidates : preferred
        return pool.max { lhs, rhs in
            lhs.bounds.width * lhs.bounds.height < rhs.bounds.width * rhs.bounds.height
        }
    }

    private func resolveTargetWindow() throws -> TargetWindow {
        let candidates = weChatWindows()
        guard !candidates.isEmpty else {
            throw WeChatChannelError.windowNotOpen
        }

        if let boundWindowID, let matchedByID = candidates.first(where: { $0.id == boundWindowID }) {
            return matchedByID
        }

        if let title = boundWindowTitle, !title.isEmpty {
            if let matchedByTitle = candidates.first(where: { isSameWindowTitle($0.title, title) }) {
                boundWindowID = matchedByTitle.id
                let normalized = normalizeWindowTitle(matchedByTitle.title)
                if !normalized.isEmpty {
                    boundWindowTitle = normalized
                }
                return matchedByTitle
            }
            if let fallback = topMostWeChatWindow() {
                boundWindowID = fallback.id
                let normalized = normalizeWindowTitle(fallback.title)
                if !normalized.isEmpty {
                    boundWindowTitle = normalized
                } else {
                    boundWindowTitle = nil
                }
                return fallback
            }
            throw WeChatChannelError.boundWindowMissing(title)
        }

        let fallback = candidates[0]
        boundWindowID = fallback.id
        return fallback
    }

    private func titleBarPoint(for bounds: CGRect) -> CGPoint {
        CGPoint(
            x: bounds.midX,
            y: bounds.minY + min(30, max(14, bounds.height * 0.06))
        )
    }

    private func inputAreaPoint(for bounds: CGRect) -> CGPoint {
        CGPoint(
            x: bounds.midX,
            y: bounds.maxY - max(36, min(110, bounds.height * 0.10))
        )
    }

    private func latestSentBubblePoint(for bounds: CGRect) -> CGPoint {
        CGPoint(
            x: bounds.maxX - max(120, min(260, bounds.width * 0.22)),
            y: bounds.maxY - max(170, min(320, bounds.height * 0.34))
        )
    }

    private func click(at point: CGPoint) throws {
        guard let move = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else {
            throw WeChatChannelError.scriptFailed("Failed to create mouse move event.")
        }
        move.post(tap: .cghidEventTap)
        usleep(14_000)

        guard let down = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: point,
            mouseButton: .left
        ), let up = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else {
            throw WeChatChannelError.scriptFailed("Failed to create mouse click events.")
        }

        down.post(tap: .cghidEventTap)
        usleep(12_000)
        up.post(tap: .cghidEventTap)
    }

    private func keyStroke(keyCode: CGKeyCode, flags: CGEventFlags = []) throws {
        guard let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false) else {
            throw WeChatChannelError.scriptFailed("Failed to create keyboard events.")
        }

        down.flags = flags
        up.flags = flags
        down.post(tap: .cghidEventTap)
        usleep(12_000)
        up.post(tap: .cghidEventTap)
    }

    private func activateWeChat() throws {
        let script = """
        on run argv
            tell application "WeChat" to activate
            return "OK"
        end run
        """
        _ = try runAppleScript(script, arguments: [])
    }

    private func runAppleScript(_ source: String, arguments: [String]) throws -> String {
        let scriptURL = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("securechat-wechat-\(UUID().uuidString).applescript")
        try source.write(to: scriptURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: scriptURL) }

        let launchPath = "/usr/bin/osascript"
        let spawnArgs = [launchPath, scriptURL.path] + arguments
        var cArgs = spawnArgs.map { strdup($0) }
        cArgs.append(nil)
        defer {
            for ptr in cArgs where ptr != nil {
                free(ptr)
            }
        }

        var outPipe: [Int32] = [0, 0]
        var errPipe: [Int32] = [0, 0]
        guard pipe(&outPipe) == 0, pipe(&errPipe) == 0 else {
            throw WeChatChannelError.scriptFailed("Cannot create process pipes.")
        }

        var fileActions: posix_spawn_file_actions_t? = nil
        guard posix_spawn_file_actions_init(&fileActions) == 0 else {
            close(outPipe[0]); close(outPipe[1])
            close(errPipe[0]); close(errPipe[1])
            throw WeChatChannelError.scriptFailed("Cannot initialize process file actions.")
        }
        defer { posix_spawn_file_actions_destroy(&fileActions) }

        posix_spawn_file_actions_adddup2(&fileActions, outPipe[1], STDOUT_FILENO)
        posix_spawn_file_actions_adddup2(&fileActions, errPipe[1], STDERR_FILENO)
        posix_spawn_file_actions_addclose(&fileActions, outPipe[0])
        posix_spawn_file_actions_addclose(&fileActions, errPipe[0])

        var pid: pid_t = 0
        let spawnStatus = posix_spawn(&pid, launchPath, &fileActions, nil, &cArgs, nil)

        close(outPipe[1])
        close(errPipe[1])

        guard spawnStatus == 0 else {
            close(outPipe[0])
            close(errPipe[0])
            throw WeChatChannelError.scriptFailed("Failed to launch osascript (\(spawnStatus)).")
        }

        let stdoutData = readAllFromFD(outPipe[0])
        let stderrData = readAllFromFD(errPipe[0])
        close(outPipe[0])
        close(errPipe[0])

        var waitStatus: Int32 = 0
        waitpid(pid, &waitStatus, 0)
        let exitCode = (waitStatus & 0x7f) == 0 ? ((waitStatus >> 8) & 0xff) : -1

        let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
        let stderr = String(data: stderrData, encoding: .utf8) ?? ""

        guard exitCode == 0 else {
            let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? stdout.trimmingCharacters(in: .whitespacesAndNewlines)
                : stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            throw classifyAppleScriptError(detail.isEmpty ? "Unknown AppleScript error." : detail)
        }

        return stdout
    }

    private func classifyAppleScriptError(_ detail: String) -> WeChatChannelError {
        let lowered = detail.lowercased()

        if lowered.contains("application isn") && lowered.contains("wechat") {
            return .weChatNotRunning
        }
        if lowered.contains("not authorised to send apple events")
            || lowered.contains("not authorized to send apple events") {
            return .permissionDenied
        }

        return .scriptFailed(detail)
    }

    private func readAllFromFD(_ fd: Int32) -> Data {
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)

        while true {
            let bytesRead = read(fd, &buffer, buffer.count)
            if bytesRead > 0 {
                data.append(buffer, count: Int(bytesRead))
                continue
            }
            break
        }

        return data
    }
#endif
}

final class ViewController: UIViewController {
    private let repository = SessionRepository()
    private let vault = KeychainVault()
    private let messenger = SecureMessenger()
    private let weChatChannel = WeChatChannelBridge()
    private let localizer = Localizer()

    private var sessions: [ChatSession] = []
    private var selectedSessionID: String?
    private var settings = SecureChatSettings()

    private var decryptedPlaintext: String?
    private var isPlaintextVisible = false
    private var clearTimer: Timer?
    private var hasRunDebugLoopback = false

    private lazy var scrollView: UIScrollView = {
        let view = UIScrollView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private lazy var statusLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var selectSessionButton = makeButton(title: "", action: #selector(selectSessionTapped))
    private lazy var saveSessionButton = makeButton(title: "", action: #selector(saveSessionTapped))
    private lazy var encryptButton = makeButton(title: "", action: #selector(encryptTapped), emphasized: true)
    private lazy var copyCipherButton = makeButton(title: "", action: #selector(copyCipherTapped))
    private lazy var bindWeChatWindowButton = makeButton(title: "", action: #selector(bindWeChatWindowTapped))
    private lazy var sendToWeChatButton = makeButton(title: "", action: #selector(sendToWeChatTapped))
    private lazy var readClipboardButton = makeButton(title: "", action: #selector(readClipboardTapped))
    private lazy var readWeChatLastSentButton = makeButton(title: "", action: #selector(readWeChatLastSentTapped))
    private lazy var decryptButton = makeButton(title: "", action: #selector(decryptTapped), emphasized: true)
    private lazy var revealButton = makeButton(title: "", action: #selector(revealTapped))
    private lazy var copyPlainButton = makeButton(title: "", action: #selector(copyPlainTapped))

    private lazy var sessionEnabledSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.addTarget(self, action: #selector(sessionEnabledChanged), for: .valueChanged)
        return toggle
    }()

    private lazy var autoReadClipboardSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.addTarget(self, action: #selector(settingsSwitchChanged), for: .valueChanged)
        return toggle
    }()

    private lazy var clearBackgroundSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.addTarget(self, action: #selector(settingsSwitchChanged), for: .valueChanged)
        return toggle
    }()

    private lazy var displayModeControl: UISegmentedControl = {
        let control = UISegmentedControl(items: PlaintextDisplayMode.allCases.map { _ in "" })
        control.addTarget(self, action: #selector(displayModeChanged), for: .valueChanged)
        return control
    }()

    private lazy var languageControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["", ""])
        control.addTarget(self, action: #selector(languageChanged), for: .valueChanged)
        return control
    }()

    private lazy var timeoutStepper: UIStepper = {
        let stepper = UIStepper()
        stepper.minimumValue = 15
        stepper.maximumValue = 300
        stepper.stepValue = 15
        stepper.addTarget(self, action: #selector(timeoutChanged), for: .valueChanged)
        return stepper
    }()

    private lazy var timeoutLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        return label
    }()

    private lazy var sessionNameField = makeTextField(placeholder: "")
    private lazy var passwordField = makeTextField(placeholder: "")

    private lazy var plaintextInput = makeTextView(readOnly: false)
    private lazy var ciphertextOutput = makeTextView(readOnly: true)
    private lazy var ciphertextInput = makeTextView(readOnly: false)

    private lazy var decryptedCardLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.text = ""
        label.layer.cornerRadius = 8
        label.layer.borderWidth = 1
        label.layer.borderColor = UIColor.separator.cgColor
        label.backgroundColor = .secondarySystemBackground
        label.layoutMargins = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var feedbackLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var weChatBindingLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var holdGesture: UILongPressGestureRecognizer = {
        let recognizer = UILongPressGestureRecognizer(target: self, action: #selector(handleRevealHold(_:)))
        recognizer.minimumPressDuration = 0.1
        return recognizer
    }()

    private var selectedSession: ChatSession? {
        guard let selectedSessionID else {
            return nil
        }
        return sessions.first(where: { $0.id == selectedSessionID })
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        loadStateFromStorage()
        localizer.setLanguage(settings.language)
        weChatChannel.setBoundWindowTitle(settings.boundWeChatWindowTitle)
        configureUI()
        applySettingsToControls()
        refreshSessionUI()
        refreshWeChatBindingUI()
        refreshDecryptionCard()
        setFeedback(tr("Ready."), isError: false)
        registerLifecycleNotifications()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if settings.autoReadClipboard {
            decryptFromClipboard(automatic: true)
        }
        runDebugLoopbackIfNeeded()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        clearTimer?.invalidate()
    }

    private func configureUI() {
        view.backgroundColor = .systemBackground

        passwordField.isSecureTextEntry = true
        revealButton.addGestureRecognizer(holdGesture)

        [plaintextInput, ciphertextOutput, ciphertextInput].forEach {
            $0.heightAnchor.constraint(equalToConstant: 96).isActive = true
        }

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -20),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32)
        ])

        rebuildLocalizedContent()
    }

    private func loadStateFromStorage() {
        sessions = repository.loadSessions().sorted(by: { $0.updatedAt > $1.updatedAt })
        settings = repository.loadSettings()
        selectedSessionID = repository.loadSelectedSessionID()

        if selectedSession == nil {
            selectedSessionID = sessions.first?.id
        }
    }

    private func applySettingsToControls() {
        autoReadClipboardSwitch.isOn = settings.autoReadClipboard
        clearBackgroundSwitch.isOn = settings.clearOnBackground
        displayModeControl.selectedSegmentIndex = settings.displayMode.rawValue
        languageControl.selectedSegmentIndex = AppLanguage.allCases.firstIndex(of: settings.language) ?? 0

        let clampedTimeout = min(max(settings.clearAfterSeconds, 15), 300)
        settings.clearAfterSeconds = clampedTimeout
        timeoutStepper.value = Double(clampedTimeout)
        timeoutLabel.text = trf("Auto-clear timeout: %@s", "\(clampedTimeout)")
    }

    private func tr(_ key: String) -> String {
        localizer.text(key)
    }

    private func trf(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: tr(key), locale: Locale(identifier: settings.language.rawValue), arguments: arguments)
    }

    private func localizedDisplayModeTitle(_ mode: PlaintextDisplayMode) -> String {
        tr(mode.key)
    }

    private func setButtonTitle(_ button: UIButton, _ title: String) {
        if button.configuration != nil {
            var config = button.configuration
            config?.title = title
            button.configuration = config
        }
        button.setTitle(title, for: .normal)
    }

    private func applyLocalizedControlTexts() {
        setButtonTitle(selectSessionButton, tr("Select Session"))
        setButtonTitle(saveSessionButton, tr("Create / Update Session"))
        setButtonTitle(encryptButton, tr("Encrypt"))
        setButtonTitle(copyCipherButton, tr("Copy Ciphertext"))
        setButtonTitle(bindWeChatWindowButton, tr("Bind WeChat Window"))
        setButtonTitle(sendToWeChatButton, tr("Send to WeChat"))
        setButtonTitle(readClipboardButton, tr("Read Clipboard"))
        setButtonTitle(readWeChatLastSentButton, tr("Read WeChat Last Sent"))
        setButtonTitle(decryptButton, tr("Decrypt"))
        setButtonTitle(revealButton, tr("Reveal"))
        setButtonTitle(copyPlainButton, tr("Copy Plaintext"))

        sessionNameField.placeholder = tr("Session name (for one contact)")
        passwordField.placeholder = tr("Shared password")

        displayModeControl.setTitle(localizedDisplayModeTitle(.always), forSegmentAt: 0)
        displayModeControl.setTitle(localizedDisplayModeTitle(.tapToReveal), forSegmentAt: 1)
        displayModeControl.setTitle(localizedDisplayModeTitle(.holdToReveal), forSegmentAt: 2)

        languageControl.setTitle(tr("中文"), forSegmentAt: 0)
        languageControl.setTitle(tr("English"), forSegmentAt: 1)
    }

    private func rebuildLocalizedContent() {
        applyLocalizedControlTexts()
        for arrangedView in contentStack.arrangedSubviews {
            contentStack.removeArrangedSubview(arrangedView)
            arrangedView.removeFromSuperview()
        }

        contentStack.addArrangedSubview(makeSectionTitle(tr("SecureChat MVP")))
        contentStack.addArrangedSubview(statusLabel)

        contentStack.addArrangedSubview(makeSectionTitle(tr("Usage Guide")))
        contentStack.addArrangedSubview(makeInstructionCard(tr("Usage Steps")))

        contentStack.addArrangedSubview(makeSectionTitle(tr("Session")))
        contentStack.addArrangedSubview(selectSessionButton)
        contentStack.addArrangedSubview(makeHorizontalRow(title: tr("Session Enabled"), trailingView: sessionEnabledSwitch))
        contentStack.addArrangedSubview(sessionNameField)
        contentStack.addArrangedSubview(passwordField)
        contentStack.addArrangedSubview(saveSessionButton)

        contentStack.addArrangedSubview(makeSectionTitle(tr("Encrypt")))
        contentStack.addArrangedSubview(makeCaption(tr("Type plaintext, encrypt, then copy ciphertext to WeChat.")))
        contentStack.addArrangedSubview(plaintextInput)
        contentStack.addArrangedSubview(encryptButton)
        contentStack.addArrangedSubview(ciphertextOutput)
        contentStack.addArrangedSubview(copyCipherButton)
        if weChatChannel.isAvailable {
            contentStack.addArrangedSubview(bindWeChatWindowButton)
            contentStack.addArrangedSubview(weChatBindingLabel)
            contentStack.addArrangedSubview(sendToWeChatButton)
            contentStack.addArrangedSubview(makeCaption(tr("Use WeChat active chat as a transport channel (macOS).")))
        }

        contentStack.addArrangedSubview(makeSectionTitle(tr("Decrypt")))
        contentStack.addArrangedSubview(makeCaption(tr("Paste ciphertext or read from clipboard.")))
        contentStack.addArrangedSubview(ciphertextInput)
        if weChatChannel.isAvailable {
            contentStack.addArrangedSubview(readWeChatLastSentButton)
        }
        contentStack.addArrangedSubview(readClipboardButton)
        contentStack.addArrangedSubview(decryptButton)
        contentStack.addArrangedSubview(decryptedCardLabel)
        contentStack.addArrangedSubview(revealButton)
        contentStack.addArrangedSubview(copyPlainButton)

        contentStack.addArrangedSubview(makeSectionTitle(tr("Settings")))
        contentStack.addArrangedSubview(makeHorizontalRow(title: tr("Language"), trailingView: languageControl))
        contentStack.addArrangedSubview(makeHorizontalRow(title: tr("Auto Read Clipboard"), trailingView: autoReadClipboardSwitch))
        contentStack.addArrangedSubview(makeHorizontalRow(title: tr("Clear On Background"), trailingView: clearBackgroundSwitch))
        contentStack.addArrangedSubview(makeCaption(tr("Plaintext Display")))
        contentStack.addArrangedSubview(displayModeControl)
        contentStack.addArrangedSubview(makeHorizontalRow(title: tr("Timeout"), trailingView: timeoutStepper))
        contentStack.addArrangedSubview(timeoutLabel)

        contentStack.addArrangedSubview(makeSectionTitle(tr("Status")))
        contentStack.addArrangedSubview(feedbackLabel)

        refreshWeChatBindingUI()
    }

    private func refreshSessionUI() {
        if let session = selectedSession {
            setButtonTitle(selectSessionButton, trf("Current Session: %@", session.name))
            sessionNameField.text = session.name
            sessionEnabledSwitch.isOn = session.isEnabled
            sessionEnabledSwitch.isEnabled = true

            let status = session.isEnabled ? tr("ENABLED") : tr("PAUSED")
            statusLabel.text = trf("%@ | Session %@ | Key#%@", status, session.name, session.keyIdentifier)
        } else {
            setButtonTitle(selectSessionButton, tr("Select Session"))
            statusLabel.text = tr("No active session. Create or select one before encrypting/decrypting.")
            sessionEnabledSwitch.isOn = false
            sessionEnabledSwitch.isEnabled = false
        }
    }

    private func persistState() {
        settings.boundWeChatWindowTitle = weChatChannel.boundWindowTitle
        repository.saveSessions(sessions)
        repository.saveSelectedSessionID(selectedSessionID)
        repository.saveSettings(settings)
    }

    private func refreshWeChatBindingUI() {
        guard weChatChannel.isAvailable else {
            weChatBindingLabel.text = ""
            return
        }

        if let title = weChatChannel.boundWindowTitle, !title.isEmpty {
            weChatBindingLabel.text = trf("Bound WeChat window: %@", title)
        } else {
            weChatBindingLabel.text = tr("No WeChat window bound. Will use current WeChat main window.")
        }
    }

    private func localizedWeChatError(_ error: Error) -> String {
        guard let channelError = error as? WeChatChannelError else {
            return error.localizedDescription
        }

        switch channelError {
        case .unsupportedPlatform:
            return tr("WeChat channel unavailable on this device.")
        case .emptyResponse:
            return tr("Clipboard is empty.")
        case .permissionDenied:
            return tr("Accessibility permission is required for WeChat channel control.")
        case .weChatNotRunning:
            return tr("WeChat is not running.")
        case .windowNotOpen:
            return tr("WeChat window is not open.")
        case .boundWindowMissing:
            return tr("Bound WeChat window disappeared. Rebind and retry.")
        case .scriptFailed(let detail):
            return detail
        }
    }

    private func isWeChatPermissionError(_ error: Error) -> Bool {
        guard let channelError = error as? WeChatChannelError else {
            return false
        }
        if case .permissionDenied = channelError {
            return true
        }
        return false
    }

    private func handleWeChatChannelError(_ error: Error) {
        if let channelError = error as? WeChatChannelError {
            if case .boundWindowMissing = channelError {
                weChatChannel.setBoundWindowTitle(nil)
                refreshWeChatBindingUI()
                persistState()
            }
        }

        let localized = localizedWeChatError(error)
        let message = trf("WeChat channel failed: %@", localized)
        setFeedback(message, isError: true)

        if isWeChatPermissionError(error) {
            showWeChatPermissionDialog()
        } else {
            showResultDialog(message: message, isError: true)
        }
    }

    private func showWeChatPermissionDialog() {
        let message = "\(tr("Accessibility permission is required for WeChat channel control."))\n\n\(tr("Please enable accessibility for SecureChat in System Settings > Privacy & Security > Accessibility, then retry. For command-line automation, also enable Codex/Xcode/Terminal."))"
        let alert = UIAlertController(
            title: tr("Error"),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: tr("Open Accessibility Settings"), style: .default, handler: { [weak self] _ in
            self?.openAccessibilitySettings()
        }))
        alert.addAction(UIAlertAction(title: tr("OK"), style: .cancel))

        if presentedViewController == nil {
            present(alert, animated: true)
        }
    }

    private func openAccessibilitySettings() {
#if targetEnvironment(macCatalyst)
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
#endif
    }

    private func runDebugLoopbackIfNeeded() {
#if targetEnvironment(macCatalyst)
        guard !hasRunDebugLoopback else {
            return
        }
        let env = ProcessInfo.processInfo.environment
        guard env["SECURECHAT_AUTORUN_LOOPBACK"] == "1" else {
            return
        }

        hasRunDebugLoopback = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            self?.runDebugLoopback()
        }
#endif
    }

    private func runDebugLoopback() {
#if targetEnvironment(macCatalyst)
        let env = ProcessInfo.processInfo.environment
        let sessionName = (env["SECURECHAT_AUTORUN_SESSION"] ?? "liyu").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = env["SECURECHAT_AUTORUN_PASSWORD"] ?? "test123456"
        let plaintext = env["SECURECHAT_AUTORUN_PLAINTEXT"] ?? "LOOPBACK_\(Int(Date().timeIntervalSince1970))"
        let logPath = env["SECURECHAT_AUTORUN_LOG"] ?? "/tmp/securechat_autorun.log"

        func log(_ text: String) {
            appendDebugLoopbackLog(text, path: logPath)
        }

        log("=== DEBUG LOOPBACK BEGIN \(Date()) ===")
        log("session=\(sessionName) plaintext=\(plaintext)")

        do {
            try weChatChannel.validateAccessibility()
            log("[PASS] accessibility granted")

            let boundTitle = try weChatChannel.captureCurrentWindowBinding()
            refreshWeChatBindingUI()
            persistState()
            log("[PASS] captured window title=\(boundTitle)")

            let session = try findOrCreateSessionForDebugLoopback(name: sessionName)
            selectedSessionID = session.id
            refreshSessionUI()
            persistState()
            log("[PASS] session ready id=\(session.id)")

            plaintextInput.text = plaintext
            let ciphertext = try messenger.encrypt(plaintext: plaintext, session: session, password: password)
            ciphertextOutput.text = ciphertext
            log("[PASS] encrypt ciphertextPrefix=\(ciphertext.prefix(7)) len=\(ciphertext.count)")

            try weChatChannel.sendCiphertext(ciphertext)
            log("[PASS] send to wechat")

            let backFromWeChat = try weChatChannel.readLastSentMessage()
            log("[PASS] read back len=\(backFromWeChat.count)")
            if weChatChannel.lastReadUsedFallback {
                log("[WARN] read used local fallback ciphertext")
            }

            guard let canonical = SecureMessenger.canonicalCiphertext(backFromWeChat) else {
                throw WeChatChannelError.scriptFailed("Loopback readback is not SecureChat ciphertext.")
            }
            ciphertextInput.text = canonical

            let decrypted = try messenger.decrypt(message: canonical) { sessionID in
                sessionID == session.id ? password : nil
            }

            decryptedPlaintext = decrypted.plaintext
            isPlaintextVisible = true
            refreshDecryptionCard()

            if decrypted.plaintext == plaintext {
                let message = "DEBUG loopback success: plaintext roundtrip matched."
                setFeedback(message, isError: false)
                log("[PASS] decrypt match")
            } else {
                let message = "DEBUG loopback mismatch."
                setFeedback(message, isError: true)
                log("[FAIL] decrypt mismatch expected=\(plaintext) actual=\(decrypted.plaintext)")
            }
        } catch {
            let localized = localizedWeChatError(error)
            let message = "DEBUG loopback failed: \(localized)"
            setFeedback(message, isError: true)
            log("[FAIL] \(localized)")
        }

        log("=== DEBUG LOOPBACK END \(Date()) ===")
#endif
    }

    private func findOrCreateSessionForDebugLoopback(name: String) throws -> ChatSession {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let index = sessions.firstIndex(where: { $0.name.caseInsensitiveCompare(normalized) == .orderedSame }) {
            sessions[index].isEnabled = true
            sessions[index].updatedAt = Date()
            return sessions[index]
        }

        let newSession = try ChatSession.make(name: normalized)
        sessions.append(newSession)
        sessions.sort { $0.updatedAt > $1.updatedAt }
        return newSession
    }

    private func appendDebugLoopbackLog(_ text: String, path: String) {
        let line = "\(text)\n"
        guard let data = line.data(using: .utf8) else {
            return
        }

        let fileURL = URL(fileURLWithPath: path)
        if FileManager.default.fileExists(atPath: path) {
            if let handle = try? FileHandle(forWritingTo: fileURL) {
                defer { try? handle.close() }
                try? handle.seekToEnd()
                try? handle.write(contentsOf: data)
            }
        } else {
            try? data.write(to: fileURL)
        }
    }

    private func setFeedback(_ text: String, isError: Bool) {
        feedbackLabel.textColor = isError ? .systemRed : .secondaryLabel
        feedbackLabel.text = text
        scrollToFeedback()
    }

    private func scrollToFeedback() {
        guard feedbackLabel.superview != nil else {
            return
        }

        view.layoutIfNeeded()
        let rect = feedbackLabel.convert(feedbackLabel.bounds, to: scrollView)
        scrollView.scrollRectToVisible(rect.insetBy(dx: 0, dy: -20), animated: true)
    }

    private func showResultDialog(message: String, isError: Bool) {
        let alert = UIAlertController(
            title: isError ? tr("Error") : tr("Operation Result"),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: tr("OK"), style: .default))

        if presentedViewController == nil {
            present(alert, animated: true)
        }
    }

    private func writeToClipboard(_ text: String) -> Bool {
        UIPasteboard.general.string = text
        return UIPasteboard.general.string == text
    }

    private func readClipboardText() -> String? {
        if let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            return text
        }

        return nil
    }

    private func localizedCryptoError(_ error: SecureMessenger.CryptoError) -> String {
        switch error {
        case .emptyPlaintext:
            return tr("Plaintext is empty.")
        case .invalidPrefix:
            return tr("Ciphertext prefix is invalid.")
        case .invalidPayload:
            return tr("Ciphertext payload is broken or unsupported.")
        case .invalidSalt:
            return tr("Session salt is invalid.")
        case .invalidNonce:
            return tr("Ciphertext nonce is invalid.")
        case .invalidEncoding:
            return tr("Message text encoding failed.")
        case .missingPassword:
            return tr("No password found for this session.")
        case .sessionDisabled:
            return tr("This session is paused.")
        case .unsupportedVersion(let version):
            return trf("Ciphertext version %@ is not supported.", "\(version)")
        case .authenticationFailed:
            return tr("Authentication failed. Password may be wrong or message is tampered.")
        case .keyDerivationFailed(let status):
            return trf("Key derivation failed (%@).", "\(status)")
        case .randomGenerationFailed(let status):
            return trf("Random generation failed (%@).", "\(status)")
        }
    }

    private func updateSession(_ session: ChatSession) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index] = session
        } else {
            sessions.append(session)
        }

        sessions.sort { $0.updatedAt > $1.updatedAt }
    }

    private func findSessionIndex(sessionID: String) -> Int? {
        sessions.firstIndex(where: { $0.id == sessionID })
    }

    private func decryptCiphertext(_ message: String, automatic: Bool) {
        do {
            let output = try messenger.decrypt(message: message) { [weak self] sessionID in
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

            decryptedPlaintext = output.plaintext
            isPlaintextVisible = settings.displayMode == .always
            selectedSessionID = output.sessionID

            if let index = findSessionIndex(sessionID: output.sessionID) {
                sessions[index].updatedAt = Date()
                sessions.sort { $0.updatedAt > $1.updatedAt }
            }

            persistState()
            refreshSessionUI()
            refreshDecryptionCard()
            scheduleAutoClear()

            let dateString = DateFormatter.localizedString(from: output.timestamp, dateStyle: .short, timeStyle: .medium)
            let replayText = output.replayWarning ? tr("Potential replay/out-of-window message.") : ""

            if automatic {
                setFeedback(trf("Clipboard decrypted from session %@.%@", output.sessionID, replayText), isError: false)
            } else {
                setFeedback(trf("Decrypted at %@.%@", dateString, replayText), isError: false)
            }
        } catch let error as SecureMessenger.CryptoError {
            setFeedback(localizedCryptoError(error), isError: true)
        } catch {
            setFeedback(error.localizedDescription, isError: true)
        }
    }

    private func decryptFromClipboard(automatic: Bool) {
        guard let clipboard = readClipboardText() else {
            if !automatic {
                setFeedback(tr("Clipboard is empty."), isError: true)
                showResultDialog(message: tr("Clipboard is empty."), isError: true)
            }
            return
        }

        guard let canonicalCiphertext = SecureMessenger.canonicalCiphertext(clipboard) else {
            if !automatic {
                setFeedback(tr("Clipboard content is not SecureChat ciphertext."), isError: true)
                showResultDialog(message: tr("Clipboard content is not SecureChat ciphertext."), isError: true)
            }
            return
        }

        ciphertextInput.text = canonicalCiphertext
        decryptCiphertext(canonicalCiphertext, automatic: automatic)
    }

    private func refreshDecryptionCard() {
        guard let plaintext = decryptedPlaintext else {
            decryptedCardLabel.text = tr("No decrypted plaintext.")
            setButtonTitle(revealButton, tr("Reveal"))
            revealButton.isEnabled = false
            copyPlainButton.isEnabled = false
            return
        }

        copyPlainButton.isEnabled = true

        switch settings.displayMode {
        case .always:
            isPlaintextVisible = true
            decryptedCardLabel.text = plaintext
            revealButton.isEnabled = false
            setButtonTitle(revealButton, tr("Always Visible"))
        case .tapToReveal:
            revealButton.isEnabled = true
            setButtonTitle(revealButton, tr(isPlaintextVisible ? "Hide" : "Reveal"))
            decryptedCardLabel.text = isPlaintextVisible ? plaintext : tr("Plaintext hidden. Tap Reveal.")
        case .holdToReveal:
            revealButton.isEnabled = true
            setButtonTitle(revealButton, tr("Press and Hold"))
            decryptedCardLabel.text = isPlaintextVisible ? plaintext : tr("Plaintext hidden. Press and hold to show.")
        }
    }

    private func scheduleAutoClear() {
        clearTimer?.invalidate()

        let timeout = max(settings.clearAfterSeconds, 0)
        guard timeout > 0 else {
            return
        }

        clearTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(timeout), repeats: false) { [weak self] _ in
            self?.clearDecryptedContent(reason: self?.tr("Plaintext auto-cleared."))
        }

        if let clearTimer {
            RunLoop.main.add(clearTimer, forMode: .common)
        }
    }

    private func clearDecryptedContent(reason: String?) {
        clearTimer?.invalidate()
        clearTimer = nil
        decryptedPlaintext = nil
        isPlaintextVisible = false
        refreshDecryptionCard()

        if let reason {
            setFeedback(reason, isError: false)
        }
    }

    private func registerLifecycleNotifications() {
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

    @objc private func appDidEnterBackground() {
        guard settings.clearOnBackground else {
            return
        }

        clearDecryptedContent(reason: tr("Sensitive content cleared in background."))
        plaintextInput.text = ""
        ciphertextOutput.text = ""
    }

    @objc private func appDidBecomeActive() {
        if settings.autoReadClipboard {
            decryptFromClipboard(automatic: true)
        }
    }

    @objc private func selectSessionTapped() {
        let sheet = UIAlertController(title: tr("Choose Session"), message: nil, preferredStyle: .actionSheet)

        sheet.addAction(UIAlertAction(title: tr("Create New Session"), style: .default, handler: { [weak self] _ in
            self?.selectedSessionID = nil
            self?.sessionNameField.text = ""
            self?.passwordField.text = ""
            self?.refreshSessionUI()
            self?.persistState()
        }))

        for session in sessions {
            let marker = session.isEnabled ? tr("on") : tr("off")
            let title = "\(session.name) [\(marker)]"
            sheet.addAction(UIAlertAction(title: title, style: .default, handler: { [weak self] _ in
                self?.selectedSessionID = session.id
                self?.refreshSessionUI()
                self?.persistState()
            }))
        }

        sheet.addAction(UIAlertAction(title: tr("Cancel"), style: .cancel))

        if let popover = sheet.popoverPresentationController {
            popover.sourceView = selectSessionButton
            popover.sourceRect = selectSessionButton.bounds
        }

        present(sheet, animated: true)
    }

    @objc private func saveSessionTapped() {
        let sessionName = (sessionNameField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = passwordField.text ?? ""

        guard !sessionName.isEmpty else {
            setFeedback(tr("Session name is required."), isError: true)
            showResultDialog(message: tr("Session name is required."), isError: true)
            return
        }

        guard !password.isEmpty else {
            setFeedback(tr("Password is required."), isError: true)
            showResultDialog(message: tr("Password is required."), isError: true)
            return
        }

        do {
            let now = Date()
            var sessionToSave: ChatSession

            if let selectedSessionID,
               let selectedIndex = sessions.firstIndex(where: { $0.id == selectedSessionID }) {
                sessionToSave = sessions[selectedIndex]
                sessionToSave.name = sessionName
                sessionToSave.isEnabled = true
                sessionToSave.updatedAt = now
                sessions[selectedIndex] = sessionToSave
            } else if let existingIndex = sessions.firstIndex(where: { $0.name.caseInsensitiveCompare(sessionName) == .orderedSame }) {
                sessionToSave = sessions[existingIndex]
                sessionToSave.isEnabled = true
                sessionToSave.updatedAt = now
                sessions[existingIndex] = sessionToSave
            } else {
                sessionToSave = try ChatSession.make(name: sessionName, now: now)
                sessions.append(sessionToSave)
            }

            try vault.setPassword(password, for: sessionToSave.id)
            selectedSessionID = sessionToSave.id
            updateSession(sessionToSave)

            sessions.sort { $0.updatedAt > $1.updatedAt }
            persistState()
            refreshSessionUI()

            passwordField.text = ""
            let message = trf("Session %@ created or updated successfully.", sessionToSave.name)
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } catch {
            let message = trf("Failed to save session: %@", error.localizedDescription)
            setFeedback(message, isError: true)
            showResultDialog(message: message, isError: true)
        }
    }

    @objc private func sessionEnabledChanged() {
        guard let selectedSessionID,
              let selectedIndex = sessions.firstIndex(where: { $0.id == selectedSessionID })
        else {
            sessionEnabledSwitch.isOn = false
            return
        }

        sessions[selectedIndex].isEnabled = sessionEnabledSwitch.isOn
        sessions[selectedIndex].updatedAt = Date()
        sessions.sort { $0.updatedAt > $1.updatedAt }

        persistState()
        refreshSessionUI()

        let stateText = sessionEnabledSwitch.isOn ? tr("enabled") : tr("paused")
        setFeedback(trf("Session %@ is %@.", sessions[selectedIndex].name, stateText), isError: false)
    }

    @objc private func encryptTapped() {
        guard let session = selectedSession else {
            setFeedback(tr("Select a session first."), isError: true)
            showResultDialog(message: tr("Select a session first."), isError: true)
            return
        }

        let plaintext = plaintextInput.text ?? ""

        do {
            guard let password = try vault.password(for: session.id), !password.isEmpty else {
                setFeedback(tr("No session password in Keychain."), isError: true)
                showResultDialog(message: tr("No session password in Keychain."), isError: true)
                return
            }

            let ciphertext = try messenger.encrypt(plaintext: plaintext, session: session, password: password)
            ciphertextOutput.text = ciphertext
            ciphertextInput.text = ciphertext

            if let index = findSessionIndex(sessionID: session.id) {
                sessions[index].updatedAt = Date()
            }
            sessions.sort { $0.updatedAt > $1.updatedAt }

            persistState()
            let message = tr("Encryption success. Copy ciphertext and send in WeChat.")
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } catch let error as SecureMessenger.CryptoError {
            let message = localizedCryptoError(error)
            setFeedback(message, isError: true)
            showResultDialog(message: message, isError: true)
        } catch {
            let message = trf("Encryption failed: %@", error.localizedDescription)
            setFeedback(message, isError: true)
            showResultDialog(message: message, isError: true)
        }
    }

    @objc private func copyCipherTapped() {
        let ciphertext = ciphertextOutput.text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !ciphertext.isEmpty else {
            setFeedback(tr("No ciphertext to copy."), isError: true)
            showResultDialog(message: tr("No ciphertext to copy."), isError: true)
            return
        }

        if writeToClipboard(ciphertext) {
            let message = tr("Copied. On Mac paste with Command+V in WeChat.")
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } else {
            let message = tr("Clipboard write failed.")
            setFeedback(message, isError: true)
            showResultDialog(message: message, isError: true)
        }
    }

    @objc private func bindWeChatWindowTapped() {
        guard weChatChannel.isAvailable else {
            setFeedback(tr("WeChat channel unavailable on this device."), isError: true)
            showResultDialog(message: tr("WeChat channel unavailable on this device."), isError: true)
            return
        }

        do {
            try weChatChannel.validateAccessibility()
            let title = try weChatChannel.captureCurrentWindowBinding()
            refreshWeChatBindingUI()
            persistState()

            let message = title.isEmpty
                ? tr("WeChat window captured.")
                : trf("Bound WeChat window: %@", title)
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } catch {
            handleWeChatChannelError(error)
        }
    }

    @objc private func sendToWeChatTapped() {
        let ciphertext = ciphertextOutput.text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !ciphertext.isEmpty else {
            setFeedback(tr("No ciphertext to copy."), isError: true)
            showResultDialog(message: tr("No ciphertext to copy."), isError: true)
            return
        }

        guard weChatChannel.isAvailable else {
            setFeedback(tr("WeChat channel unavailable on this device."), isError: true)
            showResultDialog(message: tr("WeChat channel unavailable on this device."), isError: true)
            return
        }

        do {
            try weChatChannel.validateAccessibility()
            try weChatChannel.sendCiphertext(ciphertext)
            let message = tr("Ciphertext sent to active WeChat chat.")
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } catch {
            handleWeChatChannelError(error)
        }
    }

    @objc private func readWeChatLastSentTapped() {
        guard weChatChannel.isAvailable else {
            setFeedback(tr("WeChat channel unavailable on this device."), isError: true)
            showResultDialog(message: tr("WeChat channel unavailable on this device."), isError: true)
            return
        }

        do {
            try weChatChannel.validateAccessibility()
            let weChatText = try weChatChannel.readLastSentMessage()
            guard let canonicalCiphertext = SecureMessenger.canonicalCiphertext(weChatText) else {
                setFeedback(tr("WeChat message is not SecureChat ciphertext."), isError: true)
                showResultDialog(message: tr("WeChat message is not SecureChat ciphertext."), isError: true)
                return
            }

            ciphertextInput.text = canonicalCiphertext
            decryptCiphertext(canonicalCiphertext, automatic: false)

            let message = weChatChannel.lastReadUsedFallback
                ? tr("Read fallback used local sent ciphertext.")
                : tr("Read last sent WeChat message and decrypted.")
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } catch {
            handleWeChatChannelError(error)
        }
    }

    @objc private func readClipboardTapped() {
        decryptFromClipboard(automatic: false)
    }

    @objc private func decryptTapped() {
        let rawMessage = ciphertextInput.text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !rawMessage.isEmpty else {
            setFeedback(tr("Ciphertext is empty."), isError: true)
            showResultDialog(message: tr("Ciphertext is empty."), isError: true)
            return
        }

        guard let canonicalCiphertext = SecureMessenger.canonicalCiphertext(rawMessage) else {
            setFeedback(tr("Ciphertext prefix is invalid."), isError: true)
            showResultDialog(message: tr("Ciphertext prefix is invalid."), isError: true)
            return
        }

        if canonicalCiphertext != rawMessage {
            ciphertextInput.text = canonicalCiphertext
        }
        decryptCiphertext(canonicalCiphertext, automatic: false)
    }

    @objc private func revealTapped() {
        guard settings.displayMode == .tapToReveal else {
            return
        }

        isPlaintextVisible.toggle()
        refreshDecryptionCard()
    }

    @objc private func handleRevealHold(_ gesture: UILongPressGestureRecognizer) {
        guard settings.displayMode == .holdToReveal else {
            return
        }

        switch gesture.state {
        case .began, .changed:
            if !isPlaintextVisible {
                isPlaintextVisible = true
                refreshDecryptionCard()
            }
        case .ended, .cancelled, .failed:
            if isPlaintextVisible {
                isPlaintextVisible = false
                refreshDecryptionCard()
            }
        default:
            break
        }
    }

    @objc private func copyPlainTapped() {
        guard let plaintext = decryptedPlaintext, !plaintext.isEmpty else {
            setFeedback(tr("No plaintext to copy."), isError: true)
            showResultDialog(message: tr("No plaintext to copy."), isError: true)
            return
        }

        if writeToClipboard(plaintext) {
            let message = tr("Copied. On Mac paste with Command+V in WeChat.")
            setFeedback(message, isError: false)
            showResultDialog(message: message, isError: false)
        } else {
            let message = tr("Clipboard write failed.")
            setFeedback(message, isError: true)
            showResultDialog(message: message, isError: true)
        }
    }

    @objc private func settingsSwitchChanged() {
        settings.autoReadClipboard = autoReadClipboardSwitch.isOn
        settings.clearOnBackground = clearBackgroundSwitch.isOn
        persistState()

        setFeedback(tr("Settings updated."), isError: false)
    }

    @objc private func languageChanged() {
        let allLanguages = AppLanguage.allCases
        guard languageControl.selectedSegmentIndex >= 0, languageControl.selectedSegmentIndex < allLanguages.count else {
            return
        }

        let selectedLanguage = allLanguages[languageControl.selectedSegmentIndex]
        guard selectedLanguage != settings.language else {
            return
        }

        settings.language = selectedLanguage
        localizer.setLanguage(selectedLanguage)
        persistState()

        rebuildLocalizedContent()
        applySettingsToControls()
        refreshSessionUI()
        refreshDecryptionCard()
        setFeedback(tr("Language switched."), isError: false)
    }

    @objc private func displayModeChanged() {
        settings.displayMode = PlaintextDisplayMode(rawValue: displayModeControl.selectedSegmentIndex) ?? .holdToReveal

        if settings.displayMode == .always {
            isPlaintextVisible = true
        } else {
            isPlaintextVisible = false
        }

        persistState()
        refreshDecryptionCard()

        setFeedback(trf("Display mode set to %@.", localizedDisplayModeTitle(settings.displayMode)), isError: false)
    }

    @objc private func timeoutChanged() {
        settings.clearAfterSeconds = Int(timeoutStepper.value)
        timeoutLabel.text = trf("Auto-clear timeout: %@s", "\(settings.clearAfterSeconds)")
        persistState()

        if decryptedPlaintext != nil {
            scheduleAutoClear()
        }

        setFeedback(tr("Auto-clear timeout updated."), isError: false)
    }

    private func makeSectionTitle(_ title: String) -> UILabel {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .headline)
        return label
    }

    private func makeCaption(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        return label
    }

    private func makeInstructionCard(_ text: String) -> UIView {
        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.backgroundColor = .secondarySystemBackground
        container.layer.cornerRadius = 10
        container.addSubview(label)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10)
        ])

        return container
    }

    private func makeHorizontalRow(title: String, trailingView: UIView) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .body)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [label, spacer, trailingView])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        return row
    }

    private func makeButton(title: String, action: Selector, emphasized: Bool = false) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.titleLabel?.font = .preferredFont(forTextStyle: .body)

        if emphasized {
            button.configuration = UIButton.Configuration.tinted()
            button.configuration?.title = title
        }

        return button
    }

    private func makeTextField(placeholder: String) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.borderStyle = .roundedRect
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        return field
    }

    private func makeTextView(readOnly: Bool) -> UITextView {
        let textView = UITextView()
        textView.font = .preferredFont(forTextStyle: .body)
        textView.layer.borderWidth = 1
        textView.layer.borderColor = UIColor.separator.cgColor
        textView.layer.cornerRadius = 8
        textView.isEditable = !readOnly
        textView.backgroundColor = readOnly ? .secondarySystemBackground : .systemBackground
        return textView
    }
}
