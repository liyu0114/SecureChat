import Foundation
import CryptoKit
import CommonCrypto
import Security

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

    enum CryptoError: Error, Equatable {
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
        let plaintextData = Data(trimmed.utf8)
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
