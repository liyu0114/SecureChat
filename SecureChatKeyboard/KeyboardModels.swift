import Foundation
import CryptoKit
import CommonCrypto
import Security

enum KeyboardLanguage: String, Codable, CaseIterable {
    case zhHans = "zh-Hans"
    case en = "en"
}

struct KeyboardSession: Codable, Equatable {
    var id: String
    var name: String
    var isEnabled: Bool
    var saltBase64: String
    var createdAt: Date
    var updatedAt: Date
}

struct KeyboardSettingsSnapshot: Codable {
    var language: KeyboardLanguage = .zhHans

    enum CodingKeys: String, CodingKey {
        case language
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        language = try container.decodeIfPresent(KeyboardLanguage.self, forKey: .language) ?? .zhHans
    }
}

final class KeyboardSessionStore {
    static let appGroupIdentifier = "group.liyuSoftware.SecureChat"

    private let sessionsKey = "securechat.sessions.v1"
    private let selectedSessionKey = "securechat.selected-session.v1"
    private let settingsKey = "securechat.settings.v1"

    private let defaults: UserDefaults
    private let decoder: JSONDecoder

    init(defaults: UserDefaults? = nil) {
        if let defaults {
            self.defaults = defaults
        } else {
            self.defaults = UserDefaults(suiteName: Self.appGroupIdentifier) ?? .standard
        }

        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func loadSessions() -> [KeyboardSession] {
        guard let data = defaults.data(forKey: sessionsKey) else {
            return []
        }

        return (try? decoder.decode([KeyboardSession].self, from: data)) ?? []
    }

    func loadSelectedSessionID() -> String? {
        defaults.string(forKey: selectedSessionKey)
    }

    func saveSelectedSessionID(_ sessionID: String?) {
        defaults.set(sessionID, forKey: selectedSessionKey)
    }

    func loadLanguage() -> KeyboardLanguage {
        guard let data = defaults.data(forKey: settingsKey),
              let snapshot = try? decoder.decode(KeyboardSettingsSnapshot.self, from: data)
        else {
            return .zhHans
        }

        return snapshot.language
    }

    func saveLanguage(_ language: KeyboardLanguage) {
        var settingsObject: [String: Any] = [:]

        if let data = defaults.data(forKey: settingsKey),
           let object = try? JSONSerialization.jsonObject(with: data),
           let dictionary = object as? [String: Any] {
            settingsObject = dictionary
        }

        settingsObject["language"] = language.rawValue

        guard JSONSerialization.isValidJSONObject(settingsObject),
              let mergedData = try? JSONSerialization.data(withJSONObject: settingsObject)
        else {
            return
        }

        defaults.set(mergedData, forKey: settingsKey)
    }
}

final class KeyboardLocalizer {
    private(set) var language: KeyboardLanguage = .zhHans

    private let dictionary: [String: [KeyboardLanguage: String]] = [
        "SecureChat Keyboard": [.zhHans: "SecureChat 键盘", .en: "SecureChat Keyboard"],
        "Session": [.zhHans: "会话", .en: "Session"],
        "Choose Session": [.zhHans: "选择会话", .en: "Choose Session"],
        "No Session": [.zhHans: "无会话", .en: "No Session"],
        "Password": [.zhHans: "口令", .en: "Password"],
        "Plaintext": [.zhHans: "明文", .en: "Plaintext"],
        "Ciphertext": [.zhHans: "密文", .en: "Ciphertext"],
        "Encrypt & Insert": [.zhHans: "加密并写入", .en: "Encrypt & Insert"],
        "Decrypt Clipboard": [.zhHans: "解密剪贴板", .en: "Decrypt Clipboard"],
        "Decrypt Input": [.zhHans: "解密输入", .en: "Decrypt Input"],
        "Copy Plain": [.zhHans: "复制明文", .en: "Copy Plain"],
        "Show Advanced": [.zhHans: "更多操作", .en: "Show Advanced"],
        "Hide Advanced": [.zhHans: "收起操作", .en: "Hide Advanced"],
        "Next Keyboard": [.zhHans: "切换键盘", .en: "Next Keyboard"],
        "No shared sessions found. Please create one in app first.": [.zhHans: "未发现共享会话，请先在主 App 创建会话。", .en: "No shared sessions found. Please create one in app first."],
        "Password required.": [.zhHans: "请输入口令。", .en: "Password required."],
        "Plaintext required.": [.zhHans: "请输入明文。", .en: "Plaintext required."],
        "Ciphertext required.": [.zhHans: "请输入密文。", .en: "Ciphertext required."],
        "Clipboard empty.": [.zhHans: "剪贴板为空。", .en: "Clipboard empty."],
        "Clipboard is not SecureChat ciphertext.": [.zhHans: "剪贴板内容不是 SecureChat 密文。", .en: "Clipboard is not SecureChat ciphertext."],
        "Encrypted and inserted.": [.zhHans: "已加密并写入输入框。", .en: "Encrypted and inserted."],
        "Decrypted from clipboard.": [.zhHans: "已从剪贴板解密。", .en: "Decrypted from clipboard."],
        "Decrypted from input.": [.zhHans: "已解密输入内容。", .en: "Decrypted from input."],
        "Plaintext copied.": [.zhHans: "明文已复制。", .en: "Plaintext copied."],
        "Need Full Access to read clipboard.": [.zhHans: "读取剪贴板需要开启“允许完全访问”。", .en: "Need Full Access to read clipboard."],
        "Need Full Access to copy plaintext.": [.zhHans: "复制到剪贴板需要开启“允许完全访问”。", .en: "Need Full Access to copy plaintext."],
        "Cancel": [.zhHans: "取消", .en: "Cancel"],
        "on": [.zhHans: "开", .en: "on"],
        "off": [.zhHans: "关", .en: "off"],
        "Selected %@ [%@]": [.zhHans: "已选 %@ [%@]", .en: "Selected %@ [%@]"],
        "Authentication failed.": [.zhHans: "认证失败，口令错误或密文被篡改。", .en: "Authentication failed."],
        "Unsupported ciphertext format.": [.zhHans: "不支持的密文格式。", .en: "Unsupported ciphertext format."],
        "Message is empty.": [.zhHans: "消息为空。", .en: "Message is empty."],
        "Session paused.": [.zhHans: "会话已暂停。", .en: "Session paused."],
        "Language": [.zhHans: "语言", .en: "Language"],
        "中文": [.zhHans: "中文", .en: "中文"],
        "English": [.zhHans: "English", .en: "English"]
    ]

    func setLanguage(_ language: KeyboardLanguage) {
        self.language = language
    }

    func text(_ key: String) -> String {
        dictionary[key]?[language] ?? key
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale(identifier: language.rawValue), arguments: arguments)
    }
}

enum KeyboardCryptoError: Error {
    case sessionPaused
    case messageEmpty
    case invalidPrefix
    case invalidPayload
    case invalidSalt
    case invalidNonce
    case invalidEncoding
    case unsupportedVersion(Int)
    case authenticationFailed
    case missingPassword
    case keyDerivationFailed(Int32)
    case randomGenerationFailed(Int32)
}

final class KeyboardMessenger {
    static let protocolPrefix = "\u{00A7}WENC1:"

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

    struct Payload: Codable {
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
    }

    private let keyLength = 32
    private let pbkdf2Rounds = 150_000

    func encrypt(plaintext: String, session: KeyboardSession, password: String) throws -> String {
        guard session.isEnabled else {
            throw KeyboardCryptoError.sessionPaused
        }

        let trimmed = plaintext.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw KeyboardCryptoError.messageEmpty
        }

        guard !password.isEmpty else {
            throw KeyboardCryptoError.missingPassword
        }

        guard let salt = Data(base64Encoded: session.saltBase64) else {
            throw KeyboardCryptoError.invalidSalt
        }

        let key = try deriveKey(password: password, salt: salt)
        let nonceData = try randomData(length: 12)
        let nonce = try AES.GCM.Nonce(data: nonceData)
        let plaintextData = Data(trimmed.utf8)
        let sealed = try AES.GCM.seal(plaintextData, using: key, nonce: nonce)

        let payload = Payload(
            v: 1,
            sid: session.id,
            salt: session.saltBase64,
            ts: Int64(Date().timeIntervalSince1970),
            n: nonceData.base64EncodedString(),
            c: sealed.ciphertext.base64EncodedString(),
            t: sealed.tag.base64EncodedString()
        )

        return try encodeMessage(payload: payload)
    }

    func decrypt(message: String, password: String) throws -> DecryptionOutput {
        guard !password.isEmpty else {
            throw KeyboardCryptoError.missingPassword
        }

        let payload = try decodePayload(from: message)
        guard payload.v == 1 else {
            throw KeyboardCryptoError.unsupportedVersion(payload.v)
        }

        guard let salt = Data(base64Encoded: payload.salt) else {
            throw KeyboardCryptoError.invalidSalt
        }

        guard let nonceData = Data(base64Encoded: payload.n), nonceData.count == 12 else {
            throw KeyboardCryptoError.invalidNonce
        }

        guard let ciphertext = Data(base64Encoded: payload.c),
              let tag = Data(base64Encoded: payload.t)
        else {
            throw KeyboardCryptoError.invalidPayload
        }

        let key = try deriveKey(password: password, salt: salt)
        let nonce = try AES.GCM.Nonce(data: nonceData)
        let box = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)

        let plaintextData: Data
        do {
            plaintextData = try AES.GCM.open(box, using: key)
        } catch {
            throw KeyboardCryptoError.authenticationFailed
        }

        guard let plaintext = String(data: plaintextData, encoding: .utf8) else {
            throw KeyboardCryptoError.invalidEncoding
        }

        return DecryptionOutput(plaintext: plaintext, sessionID: payload.sid)
    }

    private func decodePayload(from message: String) throws -> Payload {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw KeyboardCryptoError.messageEmpty
        }
        guard let canonical = Self.canonicalCiphertext(trimmed) else {
            throw KeyboardCryptoError.invalidPrefix
        }

        let encoded = String(canonical.dropFirst(Self.protocolPrefix.count))
        guard let payloadData = Data(base64Encoded: encoded) else {
            throw KeyboardCryptoError.invalidPayload
        }

        guard let payload = try? JSONDecoder().decode(Payload.self, from: payloadData) else {
            throw KeyboardCryptoError.invalidPayload
        }

        return payload
    }

    private func encodeMessage(payload: Payload) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        return Self.protocolPrefix + data.base64EncodedString()
    }

    private func deriveKey(password: String, salt: Data) throws -> SymmetricKey {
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
            throw KeyboardCryptoError.keyDerivationFailed(status)
        }

        return SymmetricKey(data: derived)
    }

    private func randomData(length: Int) throws -> Data {
        var data = Data(count: length)
        let status = data.withUnsafeMutableBytes { bytes -> Int32 in
            guard let baseAddress = bytes.baseAddress else {
                return errSecParam
            }

            return SecRandomCopyBytes(kSecRandomDefault, length, baseAddress)
        }

        guard status == errSecSuccess else {
            throw KeyboardCryptoError.randomGenerationFailed(status)
        }

        return data
    }
}
