//
//  SecureChatTests.swift
//  SecureChatTests
//
//  Created by liyu on 2026/2/20.
//

import Foundation
import Testing
@testable import SecureChat

struct SecureChatTests {

    @Test("Round-trip decrypt works and nonce randomization changes ciphertext")
    func testEncryptDecryptRoundTrip() throws {
        let fixedNow = Date(timeIntervalSince1970: 1_700_000_000)
        let messenger = SecureMessenger(now: { fixedNow })
        let session = try ChatSession.make(name: "liyu", now: fixedNow)

        let ciphertextA = try messenger.encrypt(plaintext: "Hello SecureChat", session: session, password: "123456")
        let ciphertextB = try messenger.encrypt(plaintext: "Hello SecureChat", session: session, password: "123456")

        #expect(ciphertextA != ciphertextB)

        let output = try messenger.decrypt(message: ciphertextA) { sessionID in
            sessionID == session.id ? "123456" : nil
        }

        #expect(output.plaintext == "Hello SecureChat")
        #expect(output.sessionID == session.id)
        #expect(output.replayWarning == false)
    }

    @Test("Wrong password fails authentication")
    func testWrongPasswordFails() throws {
        let messenger = SecureMessenger()
        let session = try ChatSession.make(name: "alice")

        let ciphertext = try messenger.encrypt(plaintext: "top secret", session: session, password: "123456")

        do {
            _ = try messenger.decrypt(message: ciphertext) { _ in "bad-password" }
            Issue.record("Expected decrypt to fail with authenticationFailed")
        } catch let error as SecureMessenger.CryptoError {
            #expect(error == .authenticationFailed)
        }
    }

    @Test("Ciphertext without prefix is rejected")
    func testInvalidPrefix() throws {
        let messenger = SecureMessenger()

        do {
            _ = try messenger.decrypt(message: "not-a-ciphertext") { _ in "123456" }
            Issue.record("Expected invalidPrefix")
        } catch let error as SecureMessenger.CryptoError {
            #expect(error == .invalidPrefix)
        }
    }

    @Test("Unsupported payload version is rejected before crypto")
    func testUnsupportedVersion() throws {
        let messenger = SecureMessenger()

        let payload = SecureMessenger.Payload(
            v: 2,
            sid: "AB12CD34",
            salt: Data(repeating: 0x11, count: 16).base64EncodedString(),
            ts: Int64(Date().timeIntervalSince1970),
            n: Data(repeating: 0x22, count: 12).base64EncodedString(),
            c: Data([0xAA, 0xBB, 0xCC]).base64EncodedString(),
            t: Data([0x01, 0x02, 0x03]).base64EncodedString()
        )

        let message = try messenger.encodeMessage(payload: payload)

        do {
            _ = try messenger.decrypt(message: message) { _ in "123456" }
            Issue.record("Expected unsupportedVersion")
        } catch let error as SecureMessenger.CryptoError {
            #expect(error == .unsupportedVersion(2))
        }
    }

    @Test("Session invite round-trip encode/decode")
    func testSessionInviteRoundTrip() throws {
        let invite = SessionInvite(
            sessionID: "AB12CD34",
            saltBase64: Data(repeating: 0x1F, count: 16).base64EncodedString(),
            displayName: "Alice"
        )

        let code = try invite.encode()
        let decoded = try SessionInvite.decode(code)

        #expect(decoded.version == 1)
        #expect(decoded.sessionID == "AB12CD34")
        #expect(decoded.displayName == "Alice")
        #expect(decoded.saltBase64 == invite.saltBase64)
    }

    @Test("Repository keeps latest 500 messages per session")
    func testMessageLimitPerSession() throws {
        let suiteName = "securechat.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            Issue.record("Cannot create isolated defaults suite")
            return
        }
        defaults.removePersistentDomain(forName: suiteName)

        let repository = SessionRepository(defaults: defaults)
        let sid = "AB12CD34"
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)

        for i in 0..<520 {
            repository.appendMessage(
                ConversationMessage(
                    id: "msg-\(i)",
                    sessionID: sid,
                    direction: .outgoing,
                    channel: .wechatManual,
                    ciphertext: "$WENC1:test-\(i)",
                    plaintext: "p-\(i)",
                    timestamp: baseDate.addingTimeInterval(TimeInterval(i)),
                    status: .sent
                )
            )
        }

        let messages = repository.loadMessages(sessionID: sid)
        #expect(messages.count == 500)
        #expect(messages.first?.id == "msg-20")
        #expect(messages.last?.id == "msg-519")
    }
}
