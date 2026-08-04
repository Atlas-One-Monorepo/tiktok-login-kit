#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

dart run pigeon \
  --input pigeons/tiktok_login_api.dart \
  --package_name tiktok_login_android \
  --dart_out packages/tiktok_login_android/lib/src/messages.g.dart \
  --kotlin_out packages/tiktok_login_android/android/src/main/kotlin/dev/lleo132/tiktok_login_android/Messages.g.kt \
  --kotlin_package dev.lleo132.tiktok_login_android

dart run pigeon \
  --input pigeons/tiktok_login_api.dart \
  --package_name tiktok_login_ios \
  --dart_out packages/tiktok_login_ios/lib/src/messages.g.dart \
  --swift_out packages/tiktok_login_ios/ios/tiktok_login_ios/Sources/tiktok_login_ios/Messages.g.swift

dart run tool/redact_pigeon_output.dart

dart format \
  pigeons/tiktok_login_api.dart \
  packages/tiktok_login_android/lib/src/messages.g.dart \
  packages/tiktok_login_ios/lib/src/messages.g.dart
