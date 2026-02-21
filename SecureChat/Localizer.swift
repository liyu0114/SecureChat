import Foundation

enum AppLanguage: String, Codable, CaseIterable {
    case zhHans = "zh-Hans"
    case en = "en"
}

final class AppLocalizer {
    private(set) var language: AppLanguage = .zhHans
    private let fallback: AppLanguage = .zhHans

    private let dictionary: [String: [AppLanguage: String]] = [
        "AppName": [.zhHans: "SecureChat", .en: "SecureChat"],
        "Chat": [.zhHans: "聊天", .en: "Chat"],
        "Sessions": [.zhHans: "会话", .en: "Sessions"],
        "Settings": [.zhHans: "设置", .en: "Settings"],

        "Current Session": [.zhHans: "当前会话", .en: "Current Session"],
        "No active session": [.zhHans: "当前无激活会话", .en: "No active session"],
        "Select Session": [.zhHans: "选择会话", .en: "Select Session"],
        "Session Enabled": [.zhHans: "会话开关", .en: "Session Enabled"],
        "enabled": [.zhHans: "已启用", .en: "enabled"],
        "paused": [.zhHans: "已暂停", .en: "paused"],

        "Plaintext": [.zhHans: "明文", .en: "Plaintext"],
        "Ciphertext": [.zhHans: "密文", .en: "Ciphertext"],
        "Encrypt": [.zhHans: "加密", .en: "Encrypt"],
        "Copy Ciphertext": [.zhHans: "复制密文", .en: "Copy Ciphertext"],
        "Send to WeChat": [.zhHans: "发送到微信", .en: "Send to WeChat"],
        "Read Clipboard": [.zhHans: "读取剪贴板", .en: "Read Clipboard"],
        "Decrypt Input": [.zhHans: "解密输入", .en: "Decrypt Input"],
        "Read WeChat Last Sent": [.zhHans: "回读微信上一条已发送", .en: "Read WeChat Last Sent"],
        "Decrypt": [.zhHans: "解密", .en: "Decrypt"],
        "Clear Messages": [.zhHans: "清空消息", .en: "Clear Messages"],

        "Show Plaintext": [.zhHans: "显示明文", .en: "Show Plaintext"],
        "Hide Plaintext": [.zhHans: "隐藏明文", .en: "Hide Plaintext"],
        "Ciphertext Layer": [.zhHans: "密文层", .en: "Ciphertext Layer"],
        "Plaintext Layer": [.zhHans: "明文层", .en: "Plaintext Layer"],

        "WeChat iOS note": [
            .zhHans: "iPhone/iPad 端无法自动控制微信窗口，请使用 SecureChat 键盘发送密文，并通过复制密文到本 App 解密。",
            .en: "iPhone/iPad cannot automate WeChat windows. Use SecureChat keyboard to send ciphertext and paste ciphertext into this app to decrypt."
        ],
        "WeChat channel unavailable on this device.": [.zhHans: "当前设备不支持微信自动化通道。", .en: "WeChat channel unavailable on this device."],
        "Bound WeChat window: %@": [.zhHans: "已接管微信窗口：%@", .en: "Bound WeChat window: %@"],
        "No WeChat window bound.": [.zhHans: "未接管微信窗口。", .en: "No WeChat window bound."],
        "Bind WeChat Window": [.zhHans: "接管当前微信窗口", .en: "Bind WeChat Window"],

        "Session name": [.zhHans: "会话名称", .en: "Session name"],
        "Shared password": [.zhHans: "共享口令", .en: "Shared password"],
        "Create / Update Session": [.zhHans: "创建 / 更新会话", .en: "Create / Update Session"],
        "Invite code": [.zhHans: "邀请码", .en: "Invite code"],
        "Generate Invite": [.zhHans: "生成邀请码", .en: "Generate Invite"],
        "Copy Invite": [.zhHans: "复制邀请码", .en: "Copy Invite"],
        "Paste invite here": [.zhHans: "在此粘贴邀请码", .en: "Paste invite here"],
        "Import Invite": [.zhHans: "导入邀请码", .en: "Import Invite"],

        "Language": [.zhHans: "语言", .en: "Language"],
        "Auto Read Clipboard": [.zhHans: "自动读取剪贴板", .en: "Auto Read Clipboard"],
        "Clear On Background": [.zhHans: "后台清空", .en: "Clear On Background"],
        "Plaintext Display": [.zhHans: "明文展示", .en: "Plaintext Display"],
        "Timeout": [.zhHans: "超时", .en: "Timeout"],
        "Auto-clear timeout: %@s": [.zhHans: "自动清空超时：%@秒", .en: "Auto-clear timeout: %@s"],
        "Always": [.zhHans: "常显", .en: "Always"],
        "Tap": [.zhHans: "点击", .en: "Tap"],
        "Hold": [.zhHans: "按住", .en: "Hold"],

        "Ready.": [.zhHans: "就绪。", .en: "Ready."],
        "Clipboard is empty.": [.zhHans: "剪贴板为空。", .en: "Clipboard is empty."],
        "Clipboard content is not SecureChat ciphertext.": [.zhHans: "剪贴板内容不是 SecureChat 密文。", .en: "Clipboard content is not SecureChat ciphertext."],
        "No ciphertext to copy.": [.zhHans: "没有可复制的密文。", .en: "No ciphertext to copy."],
        "Clipboard write failed.": [.zhHans: "写入剪贴板失败。", .en: "Clipboard write failed."],
        "No plaintext to copy.": [.zhHans: "没有可复制的明文。", .en: "No plaintext to copy."],
        "No invite to copy.": [.zhHans: "没有可复制的邀请码。", .en: "No invite to copy."],
        "Session name is required.": [.zhHans: "请输入会话名称。", .en: "Session name is required."],
        "Password is required.": [.zhHans: "请输入口令。", .en: "Password is required."],
        "No active session for invite.": [.zhHans: "当前会话为空，无法生成邀请码。", .en: "No active session for invite."],
        "Invite code is empty.": [.zhHans: "邀请码为空。", .en: "Invite code is empty."],

        "Session %@ saved.": [.zhHans: "会话 %@ 已保存。", .en: "Session %@ saved."],
        "Invite generated.": [.zhHans: "邀请码已生成。", .en: "Invite generated."],
        "Invite copied.": [.zhHans: "邀请码已复制。", .en: "Invite copied."],
        "Invite imported for session %@.": [.zhHans: "已导入会话 %@。", .en: "Invite imported for session %@."],
        "Ciphertext copied.": [.zhHans: "密文已复制。", .en: "Ciphertext copied."],
        "Plaintext copied.": [.zhHans: "明文已复制。", .en: "Plaintext copied."],
        "Decrypted successfully.": [.zhHans: "解密成功。", .en: "Decrypted successfully."],
        "Encrypted successfully.": [.zhHans: "加密成功。", .en: "Encrypted successfully."],
        "Messages cleared.": [.zhHans: "消息已清空。", .en: "Messages cleared."],
        "Language switched.": [.zhHans: "语言已切换。", .en: "Language switched."],
        "Settings updated.": [.zhHans: "设置已更新。", .en: "Settings updated."],
        "Sensitive content cleared in background.": [.zhHans: "已在后台清空敏感内容。", .en: "Sensitive content cleared in background."],

        "Error": [.zhHans: "错误", .en: "Error"],
        "Operation Result": [.zhHans: "操作结果", .en: "Operation Result"],
        "OK": [.zhHans: "确定", .en: "OK"],
        "Cancel": [.zhHans: "取消", .en: "Cancel"],

        "Plaintext is empty.": [.zhHans: "明文为空。", .en: "Plaintext is empty."],
        "Ciphertext is empty.": [.zhHans: "密文为空。", .en: "Ciphertext is empty."],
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

        "Invalid invite prefix.": [.zhHans: "邀请码前缀无效。", .en: "Invalid invite prefix."],
        "Invite payload is invalid.": [.zhHans: "邀请码载荷无效。", .en: "Invite payload is invalid."],
        "Invite version %@ is not supported.": [.zhHans: "不支持的邀请码版本 %@。", .en: "Invite version %@ is not supported."],
        "Invite session ID is invalid.": [.zhHans: "邀请码会话 ID 无效。", .en: "Invite session ID is invalid."],
        "Invite salt is invalid.": [.zhHans: "邀请码盐值无效。", .en: "Invite salt is invalid."],

        "Accessibility permission is required for WeChat channel control.": [.zhHans: "微信通道需要辅助功能权限。", .en: "Accessibility permission is required for WeChat channel control."],
        "Please enable accessibility for SecureChat in System Settings > Privacy & Security > Accessibility, then retry.": [.zhHans: "请在“系统设置 > 隐私与安全性 > 辅助功能”中允许 SecureChat，然后重试。", .en: "Please enable accessibility for SecureChat in System Settings > Privacy & Security > Accessibility, then retry."],
        "Open Accessibility Settings": [.zhHans: "打开辅助功能设置", .en: "Open Accessibility Settings"],
        "WeChat is not running.": [.zhHans: "微信未运行。", .en: "WeChat is not running."],
        "WeChat window is not open.": [.zhHans: "微信窗口未打开。", .en: "WeChat window is not open."],
        "Bound WeChat window disappeared. Rebind and retry.": [.zhHans: "已接管的微信窗口不存在，请重新接管后再试。", .en: "Bound WeChat window disappeared. Rebind and retry."],
        "Ciphertext sent to active WeChat chat.": [.zhHans: "密文已发送到微信当前会话。", .en: "Ciphertext sent to active WeChat chat."],
        "Read last sent WeChat message and decrypted.": [.zhHans: "已回读微信上一条已发送消息并完成解密。", .en: "Read last sent WeChat message and decrypted."],
        "Read fallback used local sent ciphertext.": [.zhHans: "未能直接回读微信消息，已回退使用最近发送密文并完成解密。", .en: "Read fallback used local sent ciphertext."],
        "WeChat message is not SecureChat ciphertext.": [.zhHans: "微信回读内容不是 SecureChat 密文。", .en: "WeChat message is not SecureChat ciphertext."],
        "WeChat channel failed: %@": [.zhHans: "微信通道失败：%@", .en: "WeChat channel failed: %@"],

        "中文": [.zhHans: "中文", .en: "中文"],
        "English": [.zhHans: "English", .en: "English"]
    ]

    func setLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func text(_ key: String) -> String {
        dictionary[key]?[language] ?? dictionary[key]?[fallback] ?? key
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale(identifier: language.rawValue), arguments: arguments)
    }
}
