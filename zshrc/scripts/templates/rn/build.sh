#!/usr/bin/env zsh
set -euo pipefail

ROOT="${0:A:h}"

ANDROID_SDK_DIR="${ANDROID_SDK_DIR:-$HOME/Android/Sdk}"
# Use Android Studio's bundled JBR so the whole toolchain is single-source (the SDK is already its).
# It's JDK 21 — below the JDK 24+ that breaks the native CMake build ("restricted method in
# java.lang.System"). Set unconditionally so a newer default JAVA_HOME in the shell can't leak in.
export JAVA_HOME=/opt/android-studio/jbr
export ANDROID_HOME="$ANDROID_SDK_DIR"

# Project-local Gradle home so concurrent builds of different apps never share ~/.gradle (cache/daemon
# corruption). Override with GRADLE_USER_HOME=… to opt back into sharing.
export GRADLE_USER_HOME="${GRADLE_USER_HOME:-$ROOT/.gradle-home}"

APP_ID="com.__NAME__"
MAIN_ACTIVITY="$APP_ID/.MainActivity"
EMULATOR_BIN="$ANDROID_SDK_DIR/emulator/emulator"
ADB="adb"
APK="$ROOT/android/app/build/outputs/apk/debug/app-debug.apk"
RELEASE_APK="$ROOT/android/app/build/outputs/apk/release/app-release.apk"
AVD_NAME="${AVD_NAME:-Pixel_10}"

BUNDLE_OUT="$ROOT/android/app/src/main/assets"
BUNDLE_FILE="$BUNDLE_OUT/index.android.bundle"

# AsyncStorage backup/restore across reinstalls. Adjust DB_SRC if you rename the store.
DB_SRC="databases/AsyncStorage"
DB_TMP_LOCAL="/tmp/__NAME__-data.db"
DB_TMP_DEVICE="/data/local/tmp/__NAME__-data.db"
DB_HOST_BACKUP="$HOME/.__NAME__-dev/AsyncStorage"

source "$ROOT/scripts/logging.sh"

gradle()       { (cd "$ROOT/android" && ./gradlew "$@"); }
gradle_debug() { gradle "$@" -PreactNativeArchitectures=arm64-v8a,x86_64; }

bundle_js() {
  mkdir -p "$BUNDLE_OUT"
  npx react-native bundle \
    --platform android \
    --dev false \
    --entry-file index.js \
    --bundle-output "$BUNDLE_FILE" \
    --assets-dest "$BUNDLE_OUT"
}

db_backup() {
  mkdir -p "$(dirname "$DB_HOST_BACKUP")"
  info "Backing up user data..."
  "$ADB" "$@" shell am force-stop "$APP_ID"
  sleep 0.5
  "$ADB" "$@" exec-out run-as "$APP_ID" cat "$DB_SRC" > "$DB_TMP_LOCAL" 2>/dev/null || true
  "$ADB" "$@" exec-out run-as "$APP_ID" cat "${DB_SRC}-wal" > "${DB_TMP_LOCAL}-wal" 2>/dev/null || true
  if [ -s "$DB_TMP_LOCAL" ]; then
    local MAGIC
    MAGIC=$(xxd -l 6 -p "$DB_TMP_LOCAL" 2>/dev/null | tr -d ' \n')
    if [ "$MAGIC" = "53514c697465" ]; then
      cp "$DB_TMP_LOCAL" "$DB_HOST_BACKUP"
      if [ -s "${DB_TMP_LOCAL}-wal" ]; then
        cp "${DB_TMP_LOCAL}-wal" "${DB_HOST_BACKUP}-wal"
      else
        rm -f "${DB_HOST_BACKUP}-wal"
      fi
      info "Backup valid"
    else
      warn "Transfer corrupted (bad SQLite header) — restore skipped, device data untouched"
      rm -f "$DB_TMP_LOCAL" "${DB_TMP_LOCAL}-wal"
    fi
  elif [ -s "$DB_HOST_BACKUP" ]; then
    warn "No data on device — restoring from last known-good backup"
    cp "$DB_HOST_BACKUP" "$DB_TMP_LOCAL"
    [ -s "${DB_HOST_BACKUP}-wal" ] && cp "${DB_HOST_BACKUP}-wal" "${DB_TMP_LOCAL}-wal" || true
  fi
}

db_restore() {
  if [ ! -s "$DB_TMP_LOCAL" ]; then return; fi
  local MAGIC
  MAGIC=$(xxd -l 6 -p "$DB_TMP_LOCAL" 2>/dev/null | tr -d ' \n')
  if [ "$MAGIC" != "53514c697465" ]; then
    warn "Restore skipped — backup failed SQLite validation"
    return
  fi
  info "Restoring user data..."
  "$ADB" "$@" push "$DB_TMP_LOCAL" "$DB_TMP_DEVICE"
  "$ADB" "$@" shell run-as "$APP_ID" mkdir -p databases
  "$ADB" "$@" shell run-as "$APP_ID" cp "$DB_TMP_DEVICE" "$DB_SRC"
  "$ADB" "$@" shell rm -f "$DB_TMP_DEVICE"
  if [ -s "${DB_TMP_LOCAL}-wal" ]; then
    "$ADB" "$@" push "${DB_TMP_LOCAL}-wal" "${DB_TMP_DEVICE}-wal"
    "$ADB" "$@" shell run-as "$APP_ID" cp "${DB_TMP_DEVICE}-wal" "${DB_SRC}-wal"
    "$ADB" "$@" shell run-as "$APP_ID" rm -f "${DB_SRC}-shm"
    "$ADB" "$@" shell rm -f "${DB_TMP_DEVICE}-wal"
  else
    "$ADB" "$@" shell run-as "$APP_ID" rm -f "${DB_SRC}-wal" "${DB_SRC}-shm"
  fi
  rm -f "$DB_TMP_LOCAL" "${DB_TMP_LOCAL}-wal"
}

detect_device() {
  local serial
  serial=$("$ADB" devices | awk '/\tdevice$/{print $1; exit}')
  if [ -z "$serial" ]; then
    err "No device or emulator connected"
    exit 1
  fi
  echo "$serial"
}

metro_running() {
  curl -sf http://localhost:8081/status 2>/dev/null | grep -q "packager-status:running"
}

cmd_build()  { gradle_debug assembleDebug; }
cmd_bundle() { bundle_js; gradle_debug assembleDebug; }

cmd_run() {
  bundle_js
  gradle_debug assembleDebug
  db_backup -d
  "$ADB" -d install -r "$APK"
  db_restore -d
  "$ADB" -d shell am start -n "$MAIN_ACTIVITY"
}

cmd_dev() {
  "$ADB" -d reverse tcp:8081 tcp:8081
  gradle_debug assembleDebug
  db_backup -d
  "$ADB" -d install -r "$APK"
  db_restore -d
  "$ADB" -d shell am start -n "$MAIN_ACTIVITY"
  cmd "Run './build.sh start' in another terminal to start Metro"
}

cmd_wipe() {
  db_backup -d
  "$ADB" -d shell pm clear "$APP_ID"
  db_restore -d
}

cmd_backup() {
  db_backup -d
  [ -s "$DB_HOST_BACKUP" ] && info "Persistent copy at $DB_HOST_BACKUP"
}

cmd_wipe_user() {
  "$ADB" -d shell am force-stop "$APP_ID"
  "$ADB" -d shell run-as "$APP_ID" rm -f "$DB_SRC"
  rm -f "$DB_HOST_BACKUP" "${DB_HOST_BACKUP}-wal"
  warn "User data wiped — device + host backup cleared"
}

cmd_restore() {
  [ -s "$DB_TMP_LOCAL" ] || { err "No backup found at $DB_TMP_LOCAL"; exit 1; }
  "$ADB" -d shell am force-stop "$APP_ID"
  db_restore -d
  info "Done"
}

cmd_beta() {
  gradle assembleRelease
  "$ADB" -d install -r "$RELEASE_APK"
  "$ADB" -d shell am start -n "$MAIN_ACTIVITY"
}

cmd_emulator() {
  local EMU_SERIAL
  EMU_SERIAL=$("$ADB" devices | awk '/^emulator-.*\tdevice$/{print $1; exit}')
  if [ -z "$EMU_SERIAL" ]; then
    info "Starting emulator $AVD_NAME..."
    "$EMULATOR_BIN" -avd "$AVD_NAME" -no-snapshot-save -no-boot-anim -gpu host &>/tmp/emulator.log &
    until "$ADB" devices | grep -q "^emulator-.*device$"; do sleep 1; done
    EMU_SERIAL=$("$ADB" devices | awk '/^emulator-.*\tdevice$/{print $1; exit}')
    info "Waiting for boot ($EMU_SERIAL)..."
    until "$ADB" -s "$EMU_SERIAL" shell getprop sys.boot_completed 2>/dev/null | grep -q 1; do sleep 2; done
  else
    info "Using running emulator: $EMU_SERIAL"
  fi
  "$ADB" -s "$EMU_SERIAL" reverse tcp:8081 tcp:8081
  gradle_debug assembleDebug
  "$ADB" -s "$EMU_SERIAL" install -r "$APK"
  if ! metro_running; then
    warn "Metro is not running — start it with './build.sh start', then relaunch"
    return
  fi
  "$ADB" -s "$EMU_SERIAL" shell am start -n "$MAIN_ACTIVITY"
}

cmd_start() {
  fuser -k 8081/tcp 2>/dev/null || true
  (until metro_running; do sleep 1; done
   "$ADB" -d shell am force-stop "$APP_ID" 2>/dev/null || true
   sleep 0.3
   "$ADB" -d shell am start -n "$MAIN_ACTIVITY" 2>/dev/null || true) &
  npx react-native start --reset-cache
}

cmd_log() {
  local serial
  serial=$(detect_device)
  info "Streaming logs from $serial (Ctrl-C to stop)..."
  "$ADB" -s "$serial" logcat ReactNativeJS:V ReactNative:V '*:E'
}

cmd_release() { gradle assembleRelease; }

cmd_clean() {
  gradle clean
  rm -rf node_modules/.cache "$BUNDLE_FILE"
}

# ─── JS-only (no native project required) ─────────────────────────────────
cmd_install() { npm install; }
cmd_lint()    { npx biome check src/; }
cmd_format()  { npx biome check --write src/; }
cmd_tc()      { npx tsc --noEmit; }

case "${1:-help}" in
  install)   cmd_install ;;
  lint)      cmd_lint ;;
  format)    cmd_format ;;
  tc)        cmd_tc ;;
  build)     cmd_build ;;
  bundle)    cmd_bundle ;;
  run)       cmd_run ;;
  dev)       cmd_dev ;;
  wipe)      cmd_wipe ;;
  backup)    cmd_backup ;;
  wipe-user) cmd_wipe_user ;;
  restore)   cmd_restore ;;
  beta)      cmd_beta ;;
  emulator)  cmd_emulator ;;
  start)     cmd_start ;;
  log)       cmd_log ;;
  release)   cmd_release ;;
  clean)     cmd_clean ;;
  *)
    echo "Usage: $0 {install|lint|format|tc|build|bundle|run|dev|wipe|backup|wipe-user|restore|beta|emulator|start|log|release|clean}"
    exit 1
    ;;
esac
