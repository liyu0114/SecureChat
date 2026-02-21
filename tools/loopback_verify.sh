#!/usr/bin/env bash
set -euo pipefail

WORKDIR="/Users/liyu/Project/AIProgram/SecureChat"
APP_PATH="/tmp/SecureChat-Run/Build/Products/Debug-maccatalyst/SecureChat.app"
ASCRIPT="$WORKDIR/tools/loopback_run.applescript"

TS="$(date +%Y%m%d_%H%M%S)"
OUT_DIR="${1:-/tmp/securechat_loopback_${TS}}"
LOG_FILE="$OUT_DIR/loopback.log"

SESSION_NAME="${SESSION_NAME:-liyu}"
SESSION_PASSWORD="${SESSION_PASSWORD:-test123456}"
PLAINTEXT="${PLAINTEXT:-LOOPBACK_${TS}}"

mkdir -p "$OUT_DIR"

log() {
  printf '[%s] %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG_FILE"
}

fail() {
  log "FAIL: $*"
  exit 1
}

capture_window() {
  local process_name="$1"
  local output_path="$2"
  local rect
  rect="$(osascript "$ASCRIPT" window_rect "$process_name" 2>>"$LOG_FILE" | tail -n 1)"
  IFS=',' read -r x y w h <<< "$rect"
  screencapture -x -R"$x,$y,$w,$h" "$output_path"
}

prefix_ok() {
  local value="$1"
  [[ "$value" == *"WENC1:"* ]]
}

normalize_cipher() {
  local value="$1"
  if [[ "$value" == '$WENC1:'* ]]; then
    printf '%s' "$value"
    return
  fi
  if [[ "$value" == *"WENC1:"* ]]; then
    printf '$WENC1:%s' "${value#*WENC1:}"
    return
  fi
  printf '%s' "$value"
}

cipher_payload() {
  local value="$1"
  local normalized
  normalized="$(normalize_cipher "$value")"
  if [[ "$normalized" == *"WENC1:"* ]]; then
    printf '%s' "${normalized#*WENC1:}"
  else
    printf '%s' ""
  fi
}

log "Output directory: $OUT_DIR"
log "Session: $SESSION_NAME"
log "Plaintext: $PLAINTEXT"

if [[ ! -d "$APP_PATH" ]]; then
  fail "SecureChat app not found at $APP_PATH"
fi

log "Building SecureChat (Mac Catalyst)..."
if ! xcodebuild -scheme SecureChat -destination 'generic/platform=macOS,variant=Mac Catalyst' -derivedDataPath /tmp/SecureChat-Run CODE_SIGNING_ALLOWED=NO build >>"$LOG_FILE" 2>&1; then
  fail "xcodebuild failed. See $LOG_FILE"
fi
log "Build succeeded."

pkill -f '/private/tmp/SecureChat-Run/Build/Products/Debug-maccatalyst/SecureChat.app/Contents/MacOS/SecureChat' >/dev/null 2>&1 || true
sleep 1

open "$APP_PATH"
open /Applications/WeChat.app
sleep 2

log "Step 1: SecureChat prepare + encrypt"
osascript "$ASCRIPT" securechat_prepare_encrypt "$SESSION_NAME" "$SESSION_PASSWORD" "$PLAINTEXT" >>"$LOG_FILE" 2>&1 || fail "securechat_prepare_encrypt failed"

capture_window "SecureChat" "$OUT_DIR/A_securechat_encrypted.png"
log "Screenshot A: $OUT_DIR/A_securechat_encrypted.png"

log "Step 2: SecureChat copy ciphertext"
CIPHERTEXT="$(osascript "$ASCRIPT" securechat_copy_cipher 2>>"$LOG_FILE" | tr -d '\r\n')"
if [[ -z "$CIPHERTEXT" ]]; then
  fail "Ciphertext is empty after copy"
fi
if ! prefix_ok "$CIPHERTEXT"; then
  fail "Ciphertext prefix invalid: ${CIPHERTEXT:0:20}"
fi
printf '%s' "$CIPHERTEXT" | pbcopy
log "Ciphertext copied and validated. Length=${#CIPHERTEXT}"

log "Step 3: WeChat send + copy latest message"
EXPECTED_PAYLOAD="$(cipher_payload "$CIPHERTEXT")"
WECHAT_CLIP=""
for attempt in 1 2 3; do
  printf '%s' "$CIPHERTEXT" | pbcopy
  WECHAT_CLIP="$(osascript "$ASCRIPT" wechat_send_and_copy 2>>"$LOG_FILE" | tr -d '\r\n')"
  WECHAT_CLIP="$(normalize_cipher "$WECHAT_CLIP")"
  if prefix_ok "$WECHAT_CLIP"; then
    if [[ "$(cipher_payload "$WECHAT_CLIP")" == "$EXPECTED_PAYLOAD" ]]; then
      log "WeChat roundtrip copy success on attempt $attempt"
      break
    fi
    log "WARN: WeChat copy attempt $attempt payload mismatch (not latest sent message)."
  else
    log "WARN: WeChat copy attempt $attempt did not return ciphertext prefix."
  fi
  sleep 1
done

capture_window "WeChat" "$OUT_DIR/B_wechat_sent.png"
log "Screenshot B: $OUT_DIR/B_wechat_sent.png"

if ! prefix_ok "$WECHAT_CLIP"; then
  fail "Unable to copy ciphertext back from WeChat after retries"
fi
printf '%s' "$WECHAT_CLIP" | pbcopy

log "Step 4: Set SecureChat display mode to Always"
osascript "$ASCRIPT" securechat_set_display_always >>"$LOG_FILE" 2>&1 || log "WARN: unable to switch display mode; continuing"

log "Step 5: SecureChat decrypt + copy plaintext"
PLAIN_FROM_APP="$(osascript "$ASCRIPT" securechat_decrypt_copy_plain 2>>"$LOG_FILE" | tr -d '\r')"
capture_window "SecureChat" "$OUT_DIR/C_securechat_decrypted.png"
log "Screenshot C: $OUT_DIR/C_securechat_decrypted.png"

if [[ "$PLAIN_FROM_APP" != "$PLAINTEXT" ]]; then
  fail "Plaintext mismatch. expected='$PLAINTEXT' actual='$PLAIN_FROM_APP'"
fi

log "PASS: End-to-end loopback succeeded."
log "Artifacts:"
log " - $OUT_DIR/A_securechat_encrypted.png"
log " - $OUT_DIR/B_wechat_sent.png"
log " - $OUT_DIR/C_securechat_decrypted.png"
log " - $LOG_FILE"

printf '%s\n' "$OUT_DIR"
