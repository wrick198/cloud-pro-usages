# Claude Pro Widget

[中文](#中文说明) | [English](#english)

## 中文说明

此 macOS 菜单栏应用的 Claude 用量查询功能已停用，以遵守 Claude 的使用规范。

- 不调用 Claude usage 接口或其他 Claude 网络接口。
- 不读取、保存或发送 Cookie、Org UUID、token 等凭据。
- 不包含自动刷新、轮询或定时请求逻辑。

启动后菜单栏会显示该状态。旧版本留下的 `~/.config/claude-widget` 不会被应用读取；如需移除，请由你自行删除。

### 系统要求

- macOS 13 或更高版本。
- 已安装 Xcode 或 Command Line Tools 提供的 Swift 工具链。

### 安装

```sh
git clone https://github.com/wrick198/cloud-pro-usages.git
cd cloud-pro-usages
./install.sh
```

### 开发

```sh
cd ClaudeProWidget
swift build
./build.sh
```

## English

The Claude usage lookup in this macOS menu-bar app has been disabled to comply with Claude's usage policies.

This project no longer uses Claude session cookies or undocumented endpoints. Future integrations should use officially supported APIs only.

- It makes no Claude usage or other Claude network requests.
- It does not read, store, or send Cookies, organization UUIDs, tokens, or other credentials.
- It contains no automatic refresh, polling, or scheduled-request logic.

After launch, the menu-bar item displays this status. A `~/.config/claude-widget` directory left by an older version is not read by the app; remove it yourself if desired.

### Requirements

- macOS 13 or later.
- Swift toolchain from Xcode or Command Line Tools.

### Install

```sh
git clone https://github.com/wrick198/cloud-pro-usages.git
cd cloud-pro-usages
./install.sh
```

### Development

```sh
cd ClaudeProWidget
swift build
./build.sh
```

## License

MIT
