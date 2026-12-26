import AppKit
import ServiceManagement
import SwiftUI
import BarPinCore

func tr(_ zh: String, _ en: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("zh") == true ? zh : en
}

extension Rule {
    var label: String {
        switch self {
        case .system: return tr("跟随系统", "System")
        case .show: return tr("始终显示", "Show")
        case .hide: return tr("自动隐藏", "Auto-hide")
        }
    }
}

struct Entry: Identifiable, Equatable {
    let id: ApplicationID
    let name: String
    let icon: NSImage
    let url: URL?
    let rule: Rule?
    let pending: Bool
}

@MainActor
final class Model: ObservableObject {
    @Published var targeted = false
    @Published var removing: Entry?
    @Published var entries: [Entry] = []
    @Published var global = Rule.hide
    @Published var search = ""
    @Published var error: String?
    @Published var showingSettings = false
    @Published private(set) var loginStatus: SMAppService.Status = .notRegistered
    @Published var running: [URL] = []
    private let store = Rules()
    private let defaults: UserDefaults
    private let workspace = NSWorkspace.shared
    private var ids: [ApplicationID] = []
    private var changes: [String: Date] = [:]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        for value in defaults.stringArray(forKey: "applications") ?? [] {
            if let id = try? ApplicationID(value), !ids.contains(id) { ids.append(id) }
        }
        changes = defaults.dictionary(forKey: "changes") as? [String: Date] ?? [:]
        refresh()
    }

    var filtered: [Entry] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return entries.filter {
            query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
                || $0.id.value.localizedCaseInsensitiveContains(query)
        }
    }

    func refresh(reloadIcons: Bool = false) {
        let systemRule = store.globalRule
        if global != systemRule { global = systemRule }
        let apps = workspace.runningApplications
        var seen = Set<ApplicationID>()
        let available = apps.compactMap { app -> URL? in
            guard app.activationPolicy == .regular, let url = app.bundleURL,
                  let key = app.bundleIdentifier, let id = try? ApplicationID(key),
                  !ids.contains(id), seen.insert(id).inserted else { return nil }
            return url
        }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        if running != available { running = available }

        // Reuse unchanged icons and avoid rebuilding SwiftUI rows on every click.
        let previous = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
        let updated = ids.map { id in
            let url = workspace.urlForApplication(withBundleIdentifier: id.value)
            let icon: NSImage
            if !reloadIcons, let entry = previous[id], entry.url == url {
                icon = entry.icon
            } else {
                icon = url.map { workspace.icon(forFile: $0.path) } ?? workspace.icon(for: .applicationBundle)
            }
            let name = url.map { $0.deletingPathExtension().lastPathComponent } ?? id.value
            let pending = changes[id.value].map { date in
                apps.contains { $0.bundleIdentifier == id.value && ($0.launchDate ?? .distantPast) <= date }
            } ?? false
            return Entry(id: id, name: name, icon: icon, url: url, rule: try? store.read(id), pending: pending)
        }
        if updated != entries { entries = updated }
    }

    func openSettings() {
        loginStatus = SMAppService.mainApp.status
        showingSettings = true
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        var failure: Error?
        do {
            loginStatus = try SMAppService.mainApp.setLaunchAtLogin(enabled)
        } catch {
            loginStatus = SMAppService.mainApp.status
            failure = error
        }
        if enabled && loginStatus == .requiresApproval { return }
        if loginStatus != (enabled ? .enabled : .notRegistered) {
            error = tr("无法更改开机自启动。", "Could not change Launch at Login. ")
                + (failure?.localizedDescription ?? tr("请在系统设置的「登录项」中查看 BarPin。",
                                                       "Check BarPin under Login Items in System Settings."))
        }
    }

    func choose() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.prompt = tr("添加", "Add")
        panel.message = tr("选择要管理的应用，可多选。", "Choose one or more apps to manage.")
        if panel.runModal() == .OK { add(panel.urls) }
    }

    func add(_ urls: [URL]) {
        var invalid = false
        var added: [ApplicationID] = []
        for url in urls {
            guard url.isFileURL, url.pathExtension.lowercased() == "app",
                  let bundle = Bundle(url: url), bundle.executableURL != nil,
                  let key = bundle.bundleIdentifier, let id = try? ApplicationID(key) else {
                invalid = true
                continue
            }
            if !added.contains(id) { added.append(id) }
        }
        if invalid {
            error = tr("已跳过不支持的项目。请选择有有效标识符的 .app 应用，且不能是 BarPin 自身。",
                       "Skipped unsupported items. Choose .app bundles with valid identifiers, excluding BarPin itself.")
        }
        guard !added.isEmpty else { return }
        search = ""
        ids = added + ids.filter { !added.contains($0) }
        save()
        refresh()
    }

    func change(_ entry: Entry, to rule: Rule) {
        do {
            try store.set(rule, for: entry.id)
            changes[entry.id.value] = Date()
            save()
        } catch {
            self.error = tr("无法确认对「\(entry.name)」的更改。请检查应用权限或配置描述文件。",
                            "Could not verify the change to \(entry.name). Check permissions or managed preferences.")
        }
        refresh()
    }

    func forget(_ entry: Entry) {
        ids.removeAll { $0 == entry.id }
        changes.removeValue(forKey: entry.id.value)
        save()
        refresh()
    }

    private func save() {
        defaults.set(ids.map(\.value), forKey: "applications")
        defaults.set(changes, forKey: "changes")
    }
}
