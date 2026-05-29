#!/bin/bash
# Claude Pro 状态栏插件安装脚本（原生 Swift 版）
set -euo pipefail

APP_PATH="/Applications/Claude Pro Widget.app"
PLIST_FILE="$HOME/Library/LaunchAgents/io.github.wrick198.cloud-pro-usages.plist"
CONFIG_DIR="$HOME/.config/claude-widget"
OLD_INSTALL_DIR="$HOME/.local/share/claude-widget"

echo "=== Claude Pro 状态栏插件 安装脚本 ==="
echo ""

# 检查系统
if [[ "$(uname)" != "Darwin" ]]; then
    echo "❌ 本脚本仅支持 macOS"
    exit 1
fi

if ! command -v swift &>/dev/null; then
    echo "❌ 未找到 Swift 工具链，请先安装 Xcode 或 Command Line Tools："
    echo "   xcode-select --install"
    exit 1
fi

echo "✅ Swift: $(swift --version | head -n 1)"
echo ""

mkdir -p "$CONFIG_DIR"

if [[ -d "$OLD_INSTALL_DIR/venv" || -f "$OLD_INSTALL_DIR/claude_widget.py" ]]; then
    echo "🧹 清理旧 Python 运行时..."
    rm -rf "$OLD_INSTALL_DIR/venv" "$OLD_INSTALL_DIR/claude_widget.py"
fi
echo ""

echo "📦 构建并安装原生 Swift App..."
bash "$(dirname "$0")/build_app.sh"
echo ""

# 询问是否设置开机自启
read -rp "是否设置登录时自动启动？(y/n) [y]: " choice
choice="${choice:-y}"

if [[ "$choice" == "y" ]]; then
    mkdir -p "$(dirname "$PLIST_FILE")"
    cat > "$PLIST_FILE" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
    "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>io.github.wrick198.cloud-pro-usages</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/open</string>
        <string>-gj</string>
        <string>$APP_PATH</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$CONFIG_DIR/widget.log</string>
    <key>StandardErrorPath</key>
    <string>$CONFIG_DIR/widget.error.log</string>
</dict>
</plist>
EOF

    launchctl bootout "gui/$(id -u)" "$PLIST_FILE" 2>/dev/null || true
    launchctl unload "$PLIST_FILE" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$PLIST_FILE" 2>/dev/null \
        || launchctl load "$PLIST_FILE" 2>/dev/null \
        || echo "⚠️  LaunchAgent 加载失败，可手动双击 App 启动"

    echo "✅ 已设置开机自启（LaunchAgent）"
    echo ""
fi

# 启动
echo "🚀 正在启动 Claude Widget..."
open "$APP_PATH"
sleep 1

echo ""
echo "============================================"
echo "✅ 安装完成！请查看菜单栏右上角的图标。"
echo ""
echo "首次使用需要配置 Cookie："
echo "  1. 点击菜单栏图标 → 设置 Cookie..."
echo "  2. 按照提示从浏览器复制完整 Cookie"
echo "  3. 点击菜单栏图标 → 设置 Org UUID..."
echo ""
echo "以后启动方式（无需再跑 install.sh）："
echo "  双击 /Applications/Claude Pro Widget.app"
echo "  或 Spotlight 搜索 Claude Pro Widget"
echo ""
echo "卸载方法："
echo "  launchctl bootout gui/$(id -u) $PLIST_FILE"
echo "  sudo rm -rf $PLIST_FILE /Applications/\"Claude Pro Widget.app\""
echo "============================================"
