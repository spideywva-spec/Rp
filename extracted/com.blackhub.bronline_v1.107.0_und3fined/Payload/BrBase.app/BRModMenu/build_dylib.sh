#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${ROOT}/build"
mkdir -p "${OUT}"

if ! command -v xcrun >/dev/null 2>&1; then
  echo "ERROR: xcrun is unavailable. This iOS arm64 dylib must be built on macOS with Xcode." >&2
  exit 2
fi

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
CLANG="$(xcrun --find clang++)"

"${CLANG}" -x objective-c++ -std=c++17 \
  -isysroot "${SDK}" -arch arm64 -mios-version-min=15.0 \
  -fobjc-arc -fmodules \
  -framework UIKit -framework QuartzCore -framework CoreGraphics -framework Foundation \
  -dynamiclib \
  "${ROOT}/BRModMenu.mm" "${ROOT}/BRVisualHUD.mm" "${ROOT}/BRModLoader.mm" \
  -o "${OUT}/BRModMenu.dylib"

codesign -s "-" "${OUT}/BRModMenu.dylib"
"${CLANG}" -### 2>/dev/null >/dev/null || true
echo "Built ${OUT}/BRModMenu.dylib"
