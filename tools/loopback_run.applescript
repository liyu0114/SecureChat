on run argv
    if (count of argv) is 0 then error "Missing action argument."

    set actionName to item 1 of argv

    if actionName is "window_rect" then
        if (count of argv) < 2 then error "window_rect requires process name."
        return my windowRect(item 2 of argv)
    else if actionName is "securechat_prepare_encrypt" then
        if (count of argv) < 4 then error "securechat_prepare_encrypt requires session, password, plaintext."
        return my secureChatPrepareEncrypt(item 2 of argv, item 3 of argv, item 4 of argv)
    else if actionName is "securechat_create_or_update" then
        if (count of argv) < 3 then error "securechat_create_or_update requires session, password."
        return my secureChatCreateOrUpdate(item 2 of argv, item 3 of argv)
    else if actionName is "securechat_copy_cipher" then
        return my secureChatCopyCipher()
    else if actionName is "securechat_dump_indices" then
        return my secureChatDumpIndices()
    else if actionName is "securechat_set_display_always" then
        return my secureChatSetDisplayAlways()
    else if actionName is "securechat_decrypt_copy_plain" then
        return my secureChatDecryptCopyPlain()
    else if actionName is "securechat_send_to_wechat" then
        return my secureChatSendToWeChat()
    else if actionName is "securechat_read_wechat_last_sent_and_copy_plain" then
        return my secureChatReadWeChatLastSentAndCopyPlain()
    else if actionName is "securechat_button_channel_loopback" then
        if (count of argv) < 4 then error "securechat_button_channel_loopback requires session, password, plaintext."
        return my secureChatButtonChannelLoopback(item 2 of argv, item 3 of argv, item 4 of argv)
    else if actionName is "wechat_send_and_copy" then
        return my weChatSendAndCopy()
    else
        error "Unknown action: " & actionName
    end if
end run

on secureChatContainerRef()
    tell application "System Events"
        tell process "SecureChat"
            set mainWindowRef to my secureChatMainWindowRef()
            set rootGroup to UI element 1 of UI element 1 of UI element 1 of UI element 1 of UI element 1 of mainWindowRef
            set scrollArea to UI element 1 of rootGroup
            set childrenOfScrollArea to UI elements of scrollArea

            repeat with e in childrenOfScrollArea
                try
                    if role of e is "AXGroup" then
                        if (count of UI elements of e) > 23 then
                            if (role of UI element 8 of e) is "AXTextField" and (role of UI element 13 of e) is "AXTextArea" then
                                return e
                            end if
                        end if
                    end if
                end try
            end repeat

            set mainGroup to missing value
            set maxChildCount to -1

            repeat with e in childrenOfScrollArea
                try
                    if role of e is "AXGroup" then
                        set childCount to count of UI elements of e
                        if childCount > maxChildCount then
                            set maxChildCount to childCount
                            set mainGroup to e
                        end if
                    end if
                end try
            end repeat

            if mainGroup is missing value then error "Main content group not found."
            return mainGroup
        end tell
    end tell
end secureChatContainerRef

on secureChatMainWindowRef()
    tell application "System Events"
        tell process "SecureChat"
            set allWindows to windows
            repeat with w in allWindows
                try
                    if (name of w) is "SecureChat" then return w
                end try
            end repeat

            if (count of allWindows) > 0 then
                return item (count of allWindows) of allWindows
            end if
        end tell
    end tell
    error "SecureChat main window not found."
end secureChatMainWindowRef

on waitForSecureChatReady()
    repeat with _i from 1 to 30
        try
            set g to my secureChatContainerRef()
            tell application "System Events"
                set elementCount to count of UI elements of g
            end tell
            if elementCount > 23 then
                return true
            end if
        end try
        delay 0.2
    end repeat
    error "SecureChat UI did not become ready in time."
end waitForSecureChatReady

on activateSecureChat()
    tell application "SecureChat" to reopen
    tell application "SecureChat" to activate
    tell application "System Events"
        tell process "SecureChat"
            set frontmost to true
        end tell
    end tell
    delay 0.4
end activateSecureChat

on activateWeChat()
    tell application "WeChat" to reopen
    tell application "WeChat" to activate
    tell application "System Events"
        tell process "WeChat"
            set frontmost to true
        end tell
    end tell
    delay 0.4
end activateWeChat

on secureChatScrollTop()
    tell application "System Events"
        tell process "SecureChat"
            key code 115
            delay 0.15
            key code 115
        end tell
    end tell
    delay 0.2
end secureChatScrollTop

on secureChatScrollBottom()
    tell application "System Events"
        tell process "SecureChat"
            key code 119
            delay 0.15
            key code 119
        end tell
    end tell
    delay 0.2
end secureChatScrollBottom

on dismissSecureChatDialogs()
    tell application "System Events"
        tell process "SecureChat"
            set mainWindowRef to my secureChatMainWindowRef()
            repeat with _i from 1 to 3
                set handled to false
                try
                    if exists sheet 1 of mainWindowRef then
                        try
                            click button 1 of sheet 1 of mainWindowRef
                        on error
                            key code 36
                        end try
                        delay 0.25
                        set handled to true
                    end if
                end try

                if handled is false then
                    try
                        repeat with w in windows
                            if (name of w) is not "SecureChat" then
                                try
                                    click button 1 of w
                                on error
                                    key code 36
                                end try
                                delay 0.25
                                set handled to true
                                exit repeat
                            end if
                        end repeat
                    end try
                end if

                if handled is false then exit repeat
            end repeat
        end tell
    end tell
end dismissSecureChatDialogs

on clipboardTextOrEmpty()
    try
        set t to the clipboard as text
        return t
    on error
        return ""
    end try
end clipboardTextOrEmpty

on secureChatPrepareEncrypt(sessionName, passwordText, plainText)
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()

    set _selectResult to my secureChatSelectFirstExistingSession()

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            set value of UI element 8 of g to sessionName
            set value of UI element 9 of g to passwordText
            click UI element 10 of g
        end tell
    end tell

    delay 0.8
    my dismissSecureChatDialogs()

    my activateSecureChat()
    my secureChatScrollTop()

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            set value of UI element 13 of g to plainText
            click UI element 14 of g
        end tell
    end tell

    delay 1.0
    my dismissSecureChatDialogs()
    my activateSecureChat()
    my secureChatScrollTop()

    return "OK"
end secureChatPrepareEncrypt

on secureChatCreateOrUpdate(sessionName, passwordText)
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()
    set _selectResult to my secureChatSelectFirstExistingSession()

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            set value of UI element 8 of g to sessionName
            set value of UI element 9 of g to passwordText
            click UI element 10 of g
        end tell
    end tell

    delay 0.8
    my dismissSecureChatDialogs()
    return "OK"
end secureChatCreateOrUpdate

on secureChatSelectFirstExistingSession()
    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            click UI element 6 of g
        end tell
    end tell

    delay 0.5

    tell application "System Events"
        tell process "SecureChat"
            set mainWindowRef to my secureChatMainWindowRef()
            try
                if exists sheet 1 of mainWindowRef then
                    set sheetRef to sheet 1 of mainWindowRef
                    set buttonCount to count of buttons of sheetRef
                    if buttonCount > 2 then
                        click button 2 of sheetRef
                        delay 0.3
                        return "selected"
                    else
                        click button buttonCount of sheetRef
                        delay 0.2
                        return "none"
                    end if
                end if
            end try
        end tell
    end tell

    return "none"
end secureChatSelectFirstExistingSession

on secureChatCopyCipher()
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()

    set sentinel to "__SC_CIPHER_SENTINEL_" & ((random number from 100000 to 999999) as text) & "__"
    set the clipboard to sentinel

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            click UI element 16 of g
        end tell
    end tell

    delay 0.6
    my dismissSecureChatDialogs()
    delay 0.2

    set copiedText to my clipboardTextOrEmpty()
    if copiedText is sentinel then
        return ""
    end if

    return copiedText
end secureChatCopyCipher

on secureChatDumpIndices()
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            set c to count of UI elements of g
            set out to "count=" & c
            repeat with i from 1 to c
                set e to UI element i of g
                set rr to ""
                set vv to ""
                try
                    set rr to role of e
                end try
                try
                    set vv to value of e as text
                end try
                set out to out & linefeed & i & "|" & rr & "|" & vv
            end repeat
            return out
        end tell
    end tell
end secureChatDumpIndices

on secureChatSetDisplayAlways()
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollBottom()

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            set tg to UI element 33 of g
            click UI element 1 of tg
            delay 0.25
            set v1 to value of UI element 1 of tg as text
            set v2 to value of UI element 2 of tg as text
            set v3 to value of UI element 3 of tg as text
            return "segments=" & v1 & "," & v2 & "," & v3
        end tell
    end tell
end secureChatSetDisplayAlways

on secureChatDecryptCopyPlain()
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()

    tell application "System Events"
        tell process "SecureChat"
            set gRead to my secureChatContainerRef()
            click UI element 23 of gRead
        end tell
    end tell

    delay 0.5

    tell application "System Events"
        tell process "SecureChat"
            set gDecrypt to my secureChatContainerRef()
            click UI element 24 of gDecrypt
        end tell
    end tell

    delay 1.0
    my dismissSecureChatDialogs()

    set sentinel to "__SC_PLAIN_SENTINEL_" & ((random number from 100000 to 999999) as text) & "__"
    set the clipboard to sentinel

    tell application "System Events"
        tell process "SecureChat"
            set gCopy to my secureChatContainerRef()
            click UI element 27 of gCopy
        end tell
    end tell

    delay 0.7
    my dismissSecureChatDialogs()
    delay 0.2

    set copiedText to my clipboardTextOrEmpty()
    if copiedText is sentinel then
        return ""
    end if

    return copiedText
end secureChatDecryptCopyPlain

on secureChatSendToWeChat()
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()

    tell application "System Events"
        tell process "SecureChat"
            set g to my secureChatContainerRef()
            click UI element 17 of g
        end tell
    end tell

    delay 1.0
    my dismissSecureChatDialogs()
    return "OK"
end secureChatSendToWeChat

on secureChatReadWeChatLastSentAndCopyPlain()
    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()

    tell application "System Events"
        tell process "SecureChat"
            set gRead to my secureChatContainerRef()
            click UI element 22 of gRead
        end tell
    end tell

    delay 1.0
    my dismissSecureChatDialogs()

    set sentinel to "__SC_PLAIN_SENTINEL_" & ((random number from 100000 to 999999) as text) & "__"
    set the clipboard to sentinel

    tell application "System Events"
        tell process "SecureChat"
            set gCopy to my secureChatContainerRef()
            click UI element 27 of gCopy
        end tell
    end tell

    delay 0.7
    my dismissSecureChatDialogs()
    delay 0.2

    set copiedText to my clipboardTextOrEmpty()
    if copiedText is sentinel then
        return ""
    end if
    return copiedText
end secureChatReadWeChatLastSentAndCopyPlain

on secureChatButtonChannelLoopback(sessionName, passwordText, plainText)
    my secureChatPrepareEncrypt(sessionName, passwordText, plainText)

    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()
    tell application "System Events"
        tell process "SecureChat"
            set gSend to my secureChatContainerRef()
            click UI element 17 of gSend
        end tell
    end tell

    delay 1.0
    my activateSecureChat()
    my dismissSecureChatDialogs()
    delay 0.2

    my activateSecureChat()
    my waitForSecureChatReady()
    my secureChatScrollTop()
    tell application "System Events"
        tell process "SecureChat"
            set gRead to my secureChatContainerRef()
            click UI element 22 of gRead
        end tell
    end tell

    delay 1.0
    my dismissSecureChatDialogs()

    set sentinel to "__SC_PLAIN_SENTINEL_" & ((random number from 100000 to 999999) as text) & "__"
    set the clipboard to sentinel

    tell application "System Events"
        tell process "SecureChat"
            set gCopy to my secureChatContainerRef()
            click UI element 27 of gCopy
        end tell
    end tell

    delay 0.8
    my dismissSecureChatDialogs()

    set copiedText to my clipboardTextOrEmpty()
    if copiedText is sentinel then
        return ""
    end if
    return copiedText
end secureChatButtonChannelLoopback

on weChatSendAndCopy()
    my activateWeChat()

    tell application "System Events"
        tell process "WeChat"
            set p to position of window 1
            set s to size of window 1

            set inputX to (item 1 of p) + ((item 1 of s) div 2)
            set inputY to (item 2 of p) + ((item 2 of s) * 9 div 10)

            click at {inputX, inputY}
            delay 0.2
            keystroke "v" using {command down}
            delay 0.2
            key code 36
            delay 0.8

            -- Use "edit previous sent message" to recover full ciphertext reliably.
            click at {inputX, inputY}
            delay 0.15
            key code 126
            delay 0.2
            keystroke "a" using {command down}
            delay 0.1
            keystroke "c" using {command down}
        end tell
    end tell

    delay 0.25
    return my clipboardTextOrEmpty()
end weChatSendAndCopy

on windowRect(processName)
    tell application "System Events"
        tell process processName
            set p to position of window 1
            set s to size of window 1
            return (item 1 of p as text) & "," & (item 2 of p as text) & "," & (item 1 of s as text) & "," & (item 2 of s as text)
        end tell
    end tell
end windowRect
