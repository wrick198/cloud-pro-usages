# Claude Pro Widget

[中文](#中文说明) | [English](#english)

## 中文说明

Claude Pro Widget 是一个 macOS 菜单栏小工具，用于快速查看 Claude 用量。它会在菜单栏显示网络连通状态、当前 5 小时用量、本周用量、重置时间，以及一个紧凑的状态指示。

这是一个原生 Swift/AppKit 状态栏应用。本仓库不包含任何个人 Cookie、Org UUID、token 或本地配置文件。你的 Cookie 和 Org UUID 只会在安装后由你在本机输入，并保存到 `~/.config/claude-widget/config.json`，文件权限会设置为 `0600`。

### 功能

- 在菜单栏显示 Claude 用量百分比。
- 支持当前 5 小时窗口和 7 天窗口。
- 当 Claude API 返回重置时间时显示倒计时。
- 查询用量前先检查网络出口位置。
- 支持从菜单手动刷新。
- 可选设置登录时自动启动。

### 系统要求

- macOS 13 或更高版本。
- 已安装 Xcode 或 Command Line Tools 提供的 Swift 工具链。
- 一个可以访问 Claude 用量页面的 Claude 账号。

如果没有安装 Command Line Tools：

```sh
xcode-select --install
```

### 安装

克隆仓库并运行安装脚本：

```sh
git clone https://github.com/wrick198/cloud-pro-usages.git
cd cloud-pro-usages
./install.sh
```

安装脚本会构建 Swift 应用，将其安装到 `/Applications/Claude Pro Widget.app`，可选创建登录自启动项，并启动应用。

如果只想构建应用，不运行交互式安装：

```sh
./build_app.sh
```

默认会安装到 `/Applications/Claude Pro Widget.app`。如果想安装到其他位置：

```sh
APP_PATH="$HOME/Applications/Claude Pro Widget.app" ./build_app.sh
```

### 配置

启动后，点击菜单栏图标并配置两个本地值：

1. 选择 `设置 Cookie...`，粘贴已登录状态下 `claude.ai/settings/usage` 请求中的完整 Cookie header。
2. 选择 `设置 Org UUID...`，从 Claude 的 `/api/organizations/{uuid}/...` 请求 URL 中复制组织 UUID。
3. 选择 `立即刷新`，或等待下一次自动刷新。

这些值只会保存在本机：

```text
~/.config/claude-widget/config.json
```

不要提交、粘贴、截图或分享这个文件。Claude Cookie 是敏感凭据。

### 卸载

如果启用了登录自启动，先卸载 LaunchAgent：

```sh
launchctl bootout "gui/$(id -u)" "$HOME/Library/LaunchAgents/io.github.wrick198.cloud-pro-usages.plist"
```

删除安装文件：

```sh
rm -f "$HOME/Library/LaunchAgents/io.github.wrick198.cloud-pro-usages.plist"
sudo rm -rf "/Applications/Claude Pro Widget.app"
rm -rf "$HOME/.config/claude-widget"
```

### 隐私说明

- 没有埋点或分析。
- 仓库不内置任何凭据。
- 用量 API 使用 ephemeral `URLSession`，Cookie 只会发送到 Claude 用量请求。
- 本地配置文件权限会设置为仅当前用户可读写。

### 开发

直接构建 Swift Package：

```sh
cd ClaudeProWidget
swift build
./build.sh
```

发布用的 app bundle 由 `ClaudeProWidget/build.sh` 生成。

### 许可证

MIT

## English

macOS menu bar app for viewing Claude usage at a glance. It shows network reachability, current 5-hour usage, weekly usage, reset time, and a compact status indicator in the menu bar.

The app is a native Swift/AppKit status bar utility. It does not include any personal Cookie, Org UUID, token, or local config file in this repository. Your Cookie and Org UUID are entered locally after installation and saved only on your Mac at `~/.config/claude-widget/config.json` with `0600` permissions.

## Features

- Menu bar status for Claude usage percentage.
- 5-hour and 7-day usage windows.
- Reset countdown when the API returns reset times.
- Network location check before usage requests.
- Manual refresh from the menu.
- Optional LaunchAgent login startup.

## Requirements

- macOS 13 or newer.
- Swift toolchain from Xcode or Command Line Tools.
- A Claude account with access to the usage page.

Install Command Line Tools if needed:

```sh
xcode-select --install
```

## Install

Clone the repository and run the installer:

```sh
git clone https://github.com/wrick198/cloud-pro-usages.git
cd cloud-pro-usages
./install.sh
```

The installer builds the Swift app, installs it to `/Applications/Claude Pro Widget.app`, optionally creates a login startup LaunchAgent, and starts the app.

You can also build without running the interactive installer:

```sh
./build_app.sh
```

By default this installs to `/Applications/Claude Pro Widget.app`. To install somewhere else:

```sh
APP_PATH="$HOME/Applications/Claude Pro Widget.app" ./build_app.sh
```

## Configure

After launch, click the menu bar item and configure two local values:

1. Choose `设置 Cookie...` and paste the full Cookie header from a logged-in `claude.ai/settings/usage` request.
2. Choose `设置 Org UUID...` and paste the organization UUID from a Claude `/api/organizations/{uuid}/...` request URL.
3. Choose `立即刷新` or wait for the next refresh.

The values are stored only in:

```text
~/.config/claude-widget/config.json
```

Do not commit, paste, screenshot, or share this file. A Claude Cookie is a sensitive credential.

## Uninstall

Unload the login item if you enabled it:

```sh
launchctl bootout "gui/$(id -u)" "$HOME/Library/LaunchAgents/io.github.wrick198.cloud-pro-usages.plist"
```

Remove installed files:

```sh
rm -f "$HOME/Library/LaunchAgents/io.github.wrick198.cloud-pro-usages.plist"
sudo rm -rf "/Applications/Claude Pro Widget.app"
rm -rf "$HOME/.config/claude-widget"
```

## Privacy

- No analytics.
- No bundled credentials.
- Uses an ephemeral `URLSession` for the usage API and sends the Cookie only in the Claude usage request.
- Local config permissions are set to owner-read/write only.

## Development

Build the Swift package directly:

```sh
cd ClaudeProWidget
swift build
./build.sh
```

The release app bundle is assembled by `ClaudeProWidget/build.sh`.

## License

MIT
