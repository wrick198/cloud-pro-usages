import Cocoa
import Foundation

// MARK: - Config

struct WidgetConfig: Codable {
    var cookie: String = ""
    var orgUUID: String = ""

    enum CodingKeys: String, CodingKey {
        case cookie
        case sessionKey = "session_key"
        case orgUUID = "org_uuid"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cookie = try c.decodeIfPresent(String.self, forKey: .cookie)
            ?? c.decodeIfPresent(String.self, forKey: .sessionKey)
            ?? ""
        orgUUID = try c.decodeIfPresent(String.self, forKey: .orgUUID) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(cookie, forKey: .cookie)
        try c.encode(orgUUID, forKey: .orgUUID)
    }
}

// MARK: - API Models

struct UsageResponse: Codable {
    let fiveHour: UsageWindow?
    let sevenDay: UsageWindow?

    enum CodingKeys: String, CodingKey {
        case fiveHour = "five_hour"
        case sevenDay = "seven_day"
    }
}

struct UsageWindow: Codable {
    let utilization: Double?
    let resetsAt: String?

    enum CodingKeys: String, CodingKey {
        case utilization
        case resetsAt = "resets_at"
    }
}

// MARK: - App Delegate

@main
class AppDelegate: NSObject, NSApplicationDelegate {

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    private var statusItem: NSStatusItem!
    private var menu: NSMenu!

    private var connItem: NSMenuItem!
    private var fiveHItem: NSMenuItem!
    private var weekItem: NSMenuItem!
    private var updatedItem: NSMenuItem!

    private var config = WidgetConfig()
    private var refreshTimer: Timer?
    private var isRefreshing = false

    private let configURL: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/claude-widget")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("config.json")
    }()

    private let usageSession: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpCookieAcceptPolicy = .never
        cfg.httpShouldSetCookies = false
        return URLSession(configuration: cfg)
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        loadConfig()
        setupStatusItem()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.refresh() }
    }

    // MARK: - Setup

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = statusItem.button { btn.title = "🟡" }

        connItem    = makeInfoItem("连接状态: --")
        fiveHItem   = makeInfoItem("当前会话: --")
        weekItem    = makeInfoItem("本周用量: --")
        updatedItem = makeInfoItem("上次更新: --")

        menu = NSMenu()
        menu.addItem(connItem)
        menu.addItem(fiveHItem)
        menu.addItem(weekItem)
        menu.addItem(.separator())
        menu.addItem(updatedItem)
        menu.addItem(.separator())

        let refresh = NSMenuItem(title: "立即刷新", action: #selector(cmdRefresh), keyEquivalent: "r")
        refresh.target = self
        menu.addItem(refresh)
        menu.addItem(.separator())

        let setCookie = NSMenuItem(title: "设置 Cookie...", action: #selector(cmdSetCookie), keyEquivalent: "")
        setCookie.target = self
        let setOrg = NSMenuItem(title: "设置 Org UUID...", action: #selector(cmdSetOrgUUID), keyEquivalent: "")
        setOrg.target = self
        menu.addItem(setCookie)
        menu.addItem(setOrg)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)

        statusItem.menu = menu
    }

    private func makeInfoItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    // MARK: - Config

    private func loadConfig() {
        guard let data = try? Data(contentsOf: configURL),
              let decoded = try? JSONDecoder().decode(WidgetConfig.self, from: data) else { return }
        config = decoded
    }

    private func saveConfig() {
        try? FileManager.default.createDirectory(at: configURL.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(config) else { return }
        try? data.write(to: configURL, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600 as NSNumber],
                                               ofItemAtPath: configURL.path)
    }

    // MARK: - Refresh

    @objc private func cmdRefresh() { refresh() }

    private func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true
        Task { await doRefresh() }
    }

    private func doRefresh() async {
        // All UI updates happen once at the end — no intermediate title changes (fixes flashing)
        defer { Task { @MainActor in self.isRefreshing = false } }

        guard let loc = await fetchLoc() else {
            await update(conn: "连接状态: ❌ 无法连接 claude.ai",
                         fiveH: "当前会话: --",
                         week: "本周用量: --",
                         title: "❌ -- --·--",
                         scheduleNext: false)
            return
        }

        guard loc != "CN" else {
            await update(conn: "连接状态: ✅ 网络正常 (出口: \(loc))",
                         fiveH: "当前会话: -- (国内网络，跳过用量查询)",
                         week: "本周用量: --",
                         title: "🚫 \(loc) --·--",
                         scheduleNext: false)
            return
        }

        let cookie  = config.cookie.trimmingCharacters(in: .whitespacesAndNewlines)
        let orgUUID = config.orgUUID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cookie.isEmpty, !orgUUID.isEmpty else {
            await update(conn: "连接状态: ✅ 网络正常 (出口: \(loc))",
                         fiveH: "当前会话: -- (请配置 Cookie 和 Org UUID)",
                         week: "本周用量: --",
                         title: "🔑 \(loc) --·--",
                         scheduleNext: false)
            return
        }

        guard let usage = await fetchUsage(orgUUID: orgUUID, cookie: cookie) else {
            await update(conn: "连接状态: ✅ 网络正常 (出口: \(loc)) | ❌ Cookie 已过期",
                         fiveH: "当前会话: --",
                         week: "本周用量: --",
                         title: "🔑 \(loc) --·--",
                         scheduleNext: false)
            return
        }

        let p5 = usage.fiveHour?.utilization ?? 0
        let p7 = usage.sevenDay?.utilization ?? 0
        await update(conn: "连接状态: ✅ 网络正常 (出口: \(loc))",
                     fiveH: fmtLine("当前会话", pct: p5, resetsAt: usage.fiveHour?.resetsAt),
                     week: fmtLine("本周用量", pct: p7, resetsAt: usage.sevenDay?.resetsAt),
                     title: "\(icon(p5, p7)) \(loc) \(Int(p5))%·\(Int(p7))%",
                     updatedAt: timeString(),
                     scheduleNext: true)
    }

    @MainActor
    private func update(conn: String, fiveH: String, week: String, title: String,
                        updatedAt: String? = nil, scheduleNext: Bool) {
        connItem.title  = conn
        fiveHItem.title = fiveH
        weekItem.title  = week
        statusItem.button?.title = title
        if let t = updatedAt { updatedItem.title = "上次更新: \(t)" }

        cancelTimer()
        if scheduleNext {
            let interval = Double.random(in: 600...900)
            refreshTimer = Timer.scheduledTimer(timeInterval: interval,
                                                target: self,
                                                selector: #selector(refreshFromTimer(_:)),
                                                userInfo: nil,
                                                repeats: false)
        }
    }

    @objc private func refreshFromTimer(_ timer: Timer) {
        refresh()
    }

    private func cancelTimer() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    // MARK: - Network

    private func fetchLoc() async -> String? {
        guard let url = URL(string: "https://claude.ai/cdn-cgi/trace") else { return nil }
        var req = URLRequest(url: url, timeoutInterval: 8)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let text = String(data: data, encoding: .utf8) else { return nil }
        return parseTrace(text)["loc"]
    }

    private func fetchUsage(orgUUID: String, cookie: String) async -> UsageResponse? {
        guard let url = URL(string: "https://claude.ai/api/organizations/\(orgUUID)/usage") else { return nil }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue(cookie, forHTTPHeaderField: "Cookie")
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/148.0.0.0 Safari/537.36",
                     forHTTPHeaderField: "User-Agent")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        req.setValue("https://claude.ai/settings/usage", forHTTPHeaderField: "Referer")
        req.setValue("web_claude_ai", forHTTPHeaderField: "Anthropic-Client-Platform")
        guard let (data, resp) = try? await usageSession.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode(UsageResponse.self, from: data)
    }

    // MARK: - Formatting

    private func parseTrace(_ text: String) -> [String: String] {
        var out: [String: String] = [:]
        for line in text.split(separator: "\n") {
            let p = line.split(separator: "=", maxSplits: 1)
            if p.count == 2 { out[String(p[0])] = String(p[1]) }
        }
        return out
    }

    private func fmtBar(_ pct: Double) -> String {
        let n = max(0, min(10, Int(pct / 10)))
        return String(repeating: "█", count: n) + String(repeating: "░", count: 10 - n)
    }

    private func fmtReset(_ iso: String) -> String {
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = fmt.date(from: iso)
        if date == nil {
            fmt.formatOptions = [.withInternetDateTime]
            date = fmt.date(from: iso)
        }
        guard let d = date else { return "" }
        let s = Int(d.timeIntervalSinceNow)
        if s <= 0 { return "即将重置" }
        let h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? "\(h)h\(String(format: "%02d", m))m 后重置" : "\(m)m 后重置"
    }

    private func icon(_ p5: Double, _ p7: Double) -> String {
        let top = max(p5, p7)
        if top >= 90 { return "🔴" }
        if top >= 70 { return "🟡" }
        return "🟢"
    }

    private func fmtLine(_ label: String, pct: Double, resetsAt: String?) -> String {
        let bar   = fmtBar(pct)
        let reset = resetsAt.map { "  \(fmtReset($0))" } ?? ""
        return "\(label): \(Int(pct))%  [\(bar)]\(reset)"
    }

    private func timeString() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: Date())
    }

    // MARK: - Menu Commands

    @objc private func cmdSetCookie() {
        let alert = NSAlert()
        alert.messageText = "设置 Cookie"
        alert.informativeText = """
            如何获取完整 Cookie：
              1. 打开 claude.ai/settings/usage（需已登录）
              2. 按 ⌥⌘I 打开开发者工具，切换到 Network 标签
              3. 刷新页面，找到 "usage" 请求
              4. 点击该请求 → Headers → Request Headers
              5. 复制 Cookie 字段的完整值（很长，包含多个 k=v）
            """
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")
        let tf = NSTextField(frame: NSRect(x: 0, y: 0, width: 500, height: 22))
        tf.stringValue = config.cookie
        tf.placeholderString = "粘贴 Cookie..."
        alert.accessoryView = tf
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let val = tf.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !val.isEmpty {
            config.cookie = val
            saveConfig()
            refresh()
        }
    }

    @objc private func cmdSetOrgUUID() {
        let alert = NSAlert()
        alert.messageText = "设置 Org UUID"
        alert.informativeText = """
            如何获取 Org UUID：
              1. 打开 claude.ai，按 ⌥⌘I 打开开发者工具
              2. 切换到 Network 标签，刷新页面
              3. 找到任意 /api/organizations/{uuid}/... 请求
              4. 复制 URL 中的 UUID（格式：xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx）
            """
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")
        let tf = NSTextField(frame: NSRect(x: 0, y: 0, width: 420, height: 22))
        tf.stringValue = config.orgUUID
        tf.placeholderString = "粘贴 Org UUID..."
        alert.accessoryView = tf
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let val = tf.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !val.isEmpty {
            config.orgUUID = val
            saveConfig()
            refresh()
        }
    }
}
