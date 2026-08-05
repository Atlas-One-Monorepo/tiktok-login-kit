#!/usr/bin/env bash

set -euo pipefail
umask 077

script_directory="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repository_root="$(cd -- "$script_directory/.." && pwd)"
temporary_parent="${TMPDIR:-/tmp}"
temporary_root=""

cleanup() {
  local status=$?

  if [[ -n "$temporary_root" ]]; then
    case "$temporary_root" in
      "$temporary_parent"/tiktok-login-ios-native.*)
        rm -rf -- "$temporary_root"
        ;;
      *)
        printf 'Refusing to remove an unexpected temporary path: %s\n' "$temporary_root" >&2
        status=1
        ;;
    esac
  fi

  exit "$status"
}

trap cleanup EXIT

flutter_root="${FLUTTER_ROOT:-}"
if [[ -z "$flutter_root" ]]; then
  flutter_executable="$(command -v flutter || true)"
  if [[ -z "$flutter_executable" ]]; then
    printf 'FLUTTER_ROOT is unset and flutter is not available on PATH.\n' >&2
    exit 1
  fi
  while [[ -L "$flutter_executable" ]]; do
    flutter_link="$(readlink "$flutter_executable")"
    if [[ "$flutter_link" = /* ]]; then
      flutter_executable="$flutter_link"
    else
      flutter_executable="$(
        cd -- "$(dirname -- "$flutter_executable")"
        cd -- "$(dirname -- "$flutter_link")"
        printf '%s/%s\n' "$(pwd)" "$(basename -- "$flutter_link")"
      )"
    fi
  done
  flutter_root="$(cd -- "$(dirname -- "$flutter_executable")/.." && pwd)"
fi

flutter_xcframework="$flutter_root/bin/cache/artifacts/engine/ios/Flutter.xcframework"
if [[ ! -d "$flutter_xcframework" ]]; then
  if ! command -v flutter >/dev/null 2>&1; then
    printf 'Flutter.xcframework is missing and flutter is not available to precache it.\n' >&2
    exit 1
  fi
  flutter precache --ios
fi
if [[ ! -d "$flutter_xcframework" ]]; then
  printf 'Flutter.xcframework not found under FLUTTER_ROOT: %s\n' "$flutter_xcframework" >&2
  exit 1
fi

simulator_record="$(
  xcrun simctl list devices available |
    sed -nE 's/^[[:space:]]+(iPhone[^()]*) \(([0-9A-F-]{36})\) \([^)]*\)[[:space:]]*$/\1|\2/p' |
    head -n 1
)"
if [[ -z "$simulator_record" ]]; then
  printf 'No available iPhone Simulator was found.\n' >&2
  exit 1
fi

simulator_name="${simulator_record%%|*}"
simulator_udid="${simulator_record#*|}"
printf 'Running native iOS tests on %s (%s).\n' "$simulator_name" "$simulator_udid"

temporary_root="$(mktemp -d "$temporary_parent/tiktok-login-ios-native.XXXXXX")"
temporary_packages="$temporary_root/.packages"
temporary_frameworks="$temporary_root/.frameworks"
temporary_plugin="$temporary_packages/tiktok_login_ios"
temporary_flutter_package="$temporary_packages/FlutterFramework"
temporary_result_bundle="$temporary_root/TestResults.xcresult"

mkdir -p "$temporary_packages" "$temporary_frameworks"
rsync -a --delete \
  "$repository_root/packages/tiktok_login_ios/ios/tiktok_login_ios/" \
  "$temporary_plugin/"

ln -s "$flutter_xcframework" "$temporary_frameworks/Flutter.xcframework"
mkdir -p "$temporary_flutter_package/Sources/FlutterFramework"

cat > "$temporary_flutter_package/Package.swift" <<'EOF'
// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.
//
// Generated file. Do not edit.
//

import PackageDescription

let package = Package(
    name: "FlutterFramework",
    products: [
    .library(name: "FlutterFramework", targets: ["FlutterFramework"])
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "FlutterFramework",
            dependencies: [
                .target(name: "Flutter")
            ]
        ),
        .binaryTarget(
            name: "Flutter",
            path: "../../.frameworks/Flutter.xcframework"
        )
    ]
)
EOF

cat > "$temporary_flutter_package/Sources/FlutterFramework/FlutterFramework.swift" <<'EOF'
//
// Generated file. Do not edit.
//
EOF

(
  cd -- "$temporary_plugin"
  xcodebuild test \
    -scheme tiktok_login_ios \
    -destination "platform=iOS Simulator,id=$simulator_udid" \
    -derivedDataPath "$temporary_root/DerivedData" \
    -clonedSourcePackagesDirPath "$temporary_root/SourcePackages" \
    -resultBundlePath "$temporary_result_bundle" \
    CODE_SIGNING_ALLOWED=NO
)

summary_json="$(xcrun xcresulttool get test-results summary --path "$temporary_result_bundle" --compact)"
test_count="$(printf '%s\n' "$summary_json" | sed -nE 's/.*"totalTestCount"[[:space:]]*:[[:space:]]*([0-9]+).*/\1/p')"
failure_count="$(printf '%s\n' "$summary_json" | sed -nE 's/.*"failedTests"[[:space:]]*:[[:space:]]*([0-9]+).*/\1/p')"

if [[ "$test_count" != "19" || "$failure_count" != "0" ]]; then
  printf 'Expected exactly 19 XCTest tests and 0 failures; got %s tests and %s failures.\n' \
    "$test_count" "$failure_count" >&2
  printf '%s\n' "$summary_json" >&2
  exit 1
fi

printf 'Native iOS XCTest gate passed: %s tests, %s failures.\n' "$test_count" "$failure_count"
