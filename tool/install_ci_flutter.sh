#!/usr/bin/env bash
# Install only the archives approved for hosted runners. SHA-256 values come
# from storage.googleapis.com/flutter_infra_release/releases/releases_{linux,macos}.json.
set -euo pipefail
version="${1:?Flutter version required}"
case "$RUNNER_OS/$RUNNER_ARCH/$version" in
  Linux/X64/3.44.0)
    archive="linux/flutter_linux_${version}-stable.tar.xz"
    sha=e1ec95e6c550458a34de93580cb85dac24da0e9bedb9bb42811f050ac5a0c7d5 ;;
  Linux/X64/3.44.8)
    archive="linux/flutter_linux_${version}-stable.tar.xz"
    sha=672089e001571a9fbb209a495c583580c0c6c73ef98999264ba07fa93ace332d ;;
  macOS/ARM64/3.44.8)
    archive="macos/flutter_macos_arm64_${version}-stable.zip"
    sha=c3d6fe95078f7001d947a31d42527de91d5bfe62e4cf444a1493a2e8f1fb199d ;;
  macOS/X64/3.44.8)
    archive="macos/flutter_macos_${version}-stable.zip"
    sha=b2f765234217327a5859d046c9f3b167387b61da5408b5866ed448d905877c66 ;;
  *) echo "Unsupported Flutter archive for $RUNNER_OS/$RUNNER_ARCH/$version" >&2; exit 1 ;;
esac
cd "$(mktemp -d "$RUNNER_TEMP/flutter-sdk.XXXXXXXX")"
file="${archive##*/}"
curl --fail --silent --show-error --retry 3 --output "$file" \
  "https://storage.googleapis.com/flutter_infra_release/releases/stable/$archive"
echo "$sha  $file" | shasum -a 256 -c -
case "$file" in
  *.zip) unzip -q "$file" ;;
  *.tar.xz) tar -xf "$file" ;;
esac
rm -- "$file"
echo "$PWD/flutter/bin" >> "$GITHUB_PATH"
echo "FLUTTER_ROOT=$PWD/flutter" >> "$GITHUB_ENV"
