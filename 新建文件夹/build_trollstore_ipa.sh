#!/bin/bash
set -e

cd "$(dirname "$0")/ios_app"

if ! command -v xcodegen &> /dev/null; then
  echo "未检测到 xcodegen，正在尝试通过 Homebrew 安装..."
  brew install xcodegen
fi

echo "1. 生成 Xcode 工程..."
xcodegen generate

echo "2. 无证书编译 Release 版本..."
rm -rf build Payload RemoteShutdown-TrollStore.ipa
xcodebuild -project RemoteShutdown.xcodeproj \
  -scheme RemoteShutdown \
  -configuration Release \
  -sdk iphoneos \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  CONFIGURATION_BUILD_DIR="$(pwd)/build"

echo "3. 打包为巨魔可用 .ipa..."
mkdir -p Payload
cp -R build/RemoteShutdown.app Payload/
zip -qr ../RemoteShutdown-TrollStore.ipa Payload
rm -rf Payload build

echo "打包完成: RemoteShutdown-TrollStore.ipa"
