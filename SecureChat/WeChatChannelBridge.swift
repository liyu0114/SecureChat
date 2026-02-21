import UIKit
import Darwin

enum WeChatChannelError: Error {
    case unsupportedPlatform
    case emptyResponse
    case permissionDenied
    case weChatNotRunning
    case windowNotOpen
    case boundWindowMissing(String)
    case scriptFailed(String)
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
                boundWindowTitle = normalized.isEmpty ? nil : normalized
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
