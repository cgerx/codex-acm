#!/bin/bash
set -euo pipefail

# 配置
APP_NAME="Codex ACM"
BUNDLE_NAME="CodexACM"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/.build"
APP_BUNDLE="${SCRIPT_DIR}/build/${APP_NAME}.app"

echo "==> 编译 Release 版本..."
swift build -c release --arch arm64 2>&1

EXECUTABLE="${BUILD_DIR}/release/${BUNDLE_NAME}"
if [ ! -f "$EXECUTABLE" ]; then
    echo "错误: 找不到编译产物 ${EXECUTABLE}"
    exit 1
fi

echo "==> 组装 .app 包..."
# 清理旧包
rm -rf "$APP_BUNDLE"

# 创建 .app 目录结构
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

# 复制可执行文件
cp "$EXECUTABLE" "${APP_BUNDLE}/Contents/MacOS/${BUNDLE_NAME}"

# 复制 Info.plist
cp "${SCRIPT_DIR}/Sources/CodexACM/Resources/Info.plist" "${APP_BUNDLE}/Contents/"

# 生成并复制图标
ICON_PNG="${SCRIPT_DIR}/icon.png"
if [ -f "$ICON_PNG" ]; then
    echo "==> 生成应用图标..."
    ICONSET_DIR="${SCRIPT_DIR}/build/AppIcon.iconset"
    rm -rf "$ICONSET_DIR"
    mkdir -p "$ICONSET_DIR"
    for size in 16 32 64 128 256 512 1024; do
        sips -z $size $size "$ICON_PNG" --out "${ICONSET_DIR}/icon_${size}x${size}.png" > /dev/null 2>&1
    done
    for size in 16 32 128 256 512; do
        double=$((size * 2))
        cp "${ICONSET_DIR}/icon_${double}x${double}.png" "${ICONSET_DIR}/icon_${size}x${size}@2x.png"
    done
    mv "${ICONSET_DIR}/icon_1024x1024.png" "${ICONSET_DIR}/icon_512x512@2x.png"
    rm -f "${ICONSET_DIR}/icon_64x64.png"
    iconutil -c icns "$ICONSET_DIR" -o "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
    rm -rf "$ICONSET_DIR"
fi

# 创建 PkgInfo
echo -n "APPL????" > "${APP_BUNDLE}/Contents/PkgInfo"

echo "==> 签名..."
codesign --force --deep --sign - "$APP_BUNDLE" 2>&1 || echo "警告: 签名失败（ad-hoc），应用仍可本地运行"

# 输出信息
APP_SIZE=$(du -sh "$APP_BUNDLE" | cut -f1)
echo ""
echo "====================================="
echo "  构建完成!"
echo "  输出: ${APP_BUNDLE}"
echo "  大小: ${APP_SIZE}"
echo "====================================="
echo ""
echo "使用方式:"
echo "  1. 双击 build/Codex ACM.app 打开"
echo "  2. 或拖到 /Applications 目录安装"
echo "  3. 命令行打开: open \"${APP_BUNDLE}\""
