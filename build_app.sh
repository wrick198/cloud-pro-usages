#!/bin/bash
# 构建原生 Swift 版 Claude Pro Widget.app
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "🔨 构建 Swift 原生 Claude Pro Widget.app ..."
"$SCRIPT_DIR/ClaudeProWidget/build.sh"

echo ""
echo "✅ 已创建：${APP_PATH:-/Applications/Claude Pro Widget.app}"
echo ""
echo "现在可以："
echo "  • 在 Finder 中双击 /Applications/Claude Pro Widget.app 启动"
echo "  • 用 Spotlight（⌘Space）搜索 Claude Pro Widget 启动"
