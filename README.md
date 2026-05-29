# Claude Pro Widget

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
