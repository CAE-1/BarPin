import SwiftUI
import ServiceManagement
import BarPinCore

struct MainView: View {
    @ObservedObject var model: Model
    let choose: () -> Void
    let dismiss: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var displayContrast
    @FocusState private var searching: Bool

    private var dark: Bool { scheme == .dark }
    private static let rowHeight: CGFloat = 54
    private static let logo = Bundle.main.url(forResource: "PanelIcon", withExtension: "png")
        .flatMap { NSImage(contentsOf: $0) } ?? NSApp.applicationIconImage!

    var body: some View {
        let entries = model.filtered
        VStack(spacing: 0) {
            header
            if model.showingSettings {
                settings
            } else {
                toolbar
                if entries.isEmpty {
                    placeholder.frame(height: 144)
                } else {
                    appList(entries)
                }
                footer
            }
        }
        .frame(width: 432)
        .background(WindowLight())
        .tint(dark ? .white : .black)
        .onExitCommand(perform: dismiss)
        .overlay {
            if model.targeted {
                RoundedRectangle(cornerRadius: 22).fill(.primary.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.primary, lineWidth: 2)).padding(6)
                    .allowsHitTesting(false)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !model.showingSettings, !urls.isEmpty else { return false }
            model.add(urls)
            return true
        } isTargeted: { model.targeted = $0 && !model.showingSettings }
        .alert(tr("请检查应用设置", "Check app settings"), isPresented: Binding(
            get: { model.error != nil }, set: { if !$0 { model.error = nil } }
        )) { Button(tr("好", "OK")) { model.error = nil } } message: { Text(model.error ?? "") }
        .alert(tr("移出列表？", "Remove from list?"), isPresented: Binding(
            get: { model.removing != nil }, set: { if !$0 { model.removing = nil } }
        ), presenting: model.removing) { app in
            Button(tr("仅移出列表", "Remove only")) { model.forget(app) }
            Button(tr("取消", "Cancel"), role: .cancel) {}
        } message: { app in
            Text(tr("「\(app.name)」的规则会保留。若想取消规则，请先选择「跟随系统」。",
                    "The rule for \(app.name) will stay in effect. To clear it, select System first."))
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: Self.logo).renderingMode(.original).resizable().interpolation(.high)
                .frame(width: 46, height: 46).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("BarPin").font(.system(size: 21, weight: .bold, design: .rounded))
                Text(model.showingSettings ? tr("设置", "Settings") : tr("全屏菜单栏", "Full-screen menu bar"))
                    .font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary)
            }
            Spacer()
            if model.showingSettings {
                Button { model.showingSettings = false } label: {
                    Label(tr("返回", "Back"), systemImage: "chevron.backward")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 13).frame(height: 31).contentShape(Capsule())
                }.buttonStyle(SpringButton()).barGlass().keyboardShortcut(",")
            } else {
                addButton
            }
        }.padding(.leading, 13).padding(.trailing, 17).padding(.top, 13).padding(.bottom, 11)
    }

    private var addButton: some View {
        Button(action: choose) {
            HStack(spacing: 5) {
                Image(systemName: "plus").font(.system(size: 12, weight: .semibold))
                Text(tr("添加应用", "Add apps")).font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 14).frame(height: 31)
            .foregroundStyle(dark ? .black : .white)
            .background(InkCapsule()).contentShape(Capsule())
        }
        .buttonStyle(SpringButton()).keyboardShortcut("o").help(tr("添加应用", "Add apps") + "  ⌘O")
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 7) {
                Button { searching = true } label: {
                    Image(systemName: "magnifyingglass").font(.system(size: 12, weight: .medium))
                }.buttonStyle(.plain).keyboardShortcut("f").accessibilityLabel(tr("搜索", "Search"))
                TextField("", text: $model.search,
                          prompt: Text(tr("搜索应用", "Search apps")).foregroundColor(.primary.opacity(0.63)))
                    .accessibilityLabel(tr("搜索应用或标识符", "Search apps or bundle IDs"))
                    .textFieldStyle(.plain).focused($searching).font(.system(size: 12))
                if !model.search.isEmpty {
                    Button { model.search = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel(tr("清除", "Clear"))
                } else {
                    Text("⌘F").font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 12).frame(height: 31)
            .barGlass(interactive: false)
            Menu {
                if model.running.isEmpty { Text(tr("暂无可添加的应用", "No other running apps")) }
                ForEach(model.running, id: \.self) { url in
                    Button(url.deletingPathExtension().lastPathComponent) { model.add([url]) }
                }
            } label: {
                Label(tr("运行中的应用", "Running apps"), systemImage: "square.stack.3d.up")
                    .font(.system(size: 12, weight: .medium))
            }.menuStyle(.borderlessButton).menuIndicator(.visible).fixedSize()
                .padding(.horizontal, 9).frame(height: 31).contentShape(Capsule()).barGlass()
                .help(tr("从正在运行的应用中添加", "Add a running app"))
        }.padding(.horizontal, 15).padding(.bottom, 11)
    }

    private var placeholder: some View {
        VStack(spacing: 7) {
            Image(systemName: model.entries.isEmpty ? "plus.app" : "magnifyingglass")
                .font(.system(size: 27, weight: .light)).accessibilityHidden(true)
            Text(model.entries.isEmpty ? tr("拖入应用，设置全屏规则", "Drop apps here to get started")
                 : tr("没有匹配的应用", "No matching apps")).font(.headline)
            if model.entries.isEmpty {
                Text(tr("也可以点击「添加应用」一次选择多个应用。", "Or use Add apps to select several at once."))
                    .font(.callout).foregroundStyle(.secondary)
            } else { Button(tr("清除搜索", "Clear search")) { model.search = "" } }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.secondary.opacity(0.35),
                     style: StrokeStyle(lineWidth: 1, dash: [5, 4]))).padding(.horizontal, 14)
    }

    private func appList(_ entries: [Entry]) -> some View {
        card(ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(entries) { app in
                    appRow(app)
                        .overlay(alignment: .bottom) {
                            if app.id != entries.last?.id {
                                Divider().padding(.leading, 52).padding(.trailing, 12)
                            }
                        }
                }
            }
        }
        .frame(height: CGFloat(min(entries.count, 6)) * Self.rowHeight))
    }

    private func card<Content: View>(_ content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let color = Color(white: dark ? 0.12 : 1)
        return content
            .clipShape(shape)
            .background {
                shape.fill(color.opacity(opaque || displayContrast == .increased ? 1 : 0.84))
                    .overlay(shape.strokeBorder(.white.opacity(dark ? 0.16 : 0.85), lineWidth: 0.8))
                    .shadow(color: .black.opacity(dark ? 0.16 : 0.06), radius: 4, y: 1)
            }
            .padding(.horizontal, 14)
    }

    private func appRow(_ app: Entry) -> some View {
        HStack(spacing: 6) {
            Image(nsImage: app.icon).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                .frame(width: 34, height: 34).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name).font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1).truncationMode(.middle)
                if app.url == nil {
                    Text(tr("未找到应用", "App not found")).font(.caption).foregroundStyle(.secondary)
                } else if app.pending {
                    Text(tr("重开后生效", "Reopen to apply")).font(.caption).foregroundStyle(.secondary)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
                .help(app.name + "\n" + app.id.value)
            if let rule = app.rule {
                RuleControl(app: app.name, selection: rule) { model.change(app, to: $0) }
            } else {
                Label(tr("无法读取设置", "Cannot read setting"), systemImage: "exclamationmark.triangle")
                    .font(.callout)
            }
            Menu {
                if let url = app.url {
                    Button(tr("在访达中显示", "Show in Finder")) {
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                    }
                }
                Button(tr("从列表移除", "Remove from list")) {
                    if app.rule == .system { model.forget(app) } else { model.removing = app }
                }
            } label: {
                Image(systemName: "ellipsis").font(.system(size: 12, weight: .bold))
                    .frame(width: 18, height: 28).contentShape(Rectangle())
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel(tr("更多选项", "More options") + " " + app.name)
        }.padding(.horizontal, 10).frame(height: Self.rowHeight)
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(systemName: "menubar.rectangle").font(.system(size: 13))
            Text(tr("系统默认", "System default")).foregroundStyle(.secondary)
            Text(model.global.label).fontWeight(.semibold)
            Spacer()
            Button { model.refresh(reloadIcons: true) } label: {
                Image(systemName: "arrow.clockwise").frame(width: 27, height: 27).contentShape(Circle())
            }.buttonStyle(.plain).barGlass().help(tr("刷新", "Refresh") + "  ⌘R").keyboardShortcut("r")
                .accessibilityLabel(tr("刷新", "Refresh"))
            Button { searching = false; model.openSettings() } label: {
                Image(systemName: "gearshape").font(.system(size: 13))
                    .frame(width: 27, height: 27).contentShape(Circle())
            }.buttonStyle(.plain).barGlass().keyboardShortcut(",")
                .accessibilityLabel(tr("设置", "Settings")).help(tr("设置", "Settings") + "  ⌘,")
        }.font(.system(size: 11.5)).padding(.horizontal, 18).frame(height: 49)
    }

    private var settings: some View {
        let approval = model.loginStatus == .requiresApproval
        return VStack(spacing: 0) {
            card(VStack(spacing: 12) {
                HStack(spacing: 11) {
                    Image(systemName: "power").font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(dark ? .black : .white)
                        .frame(width: 32, height: 32).background(InkCapsule()).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tr("开机自启动", "Launch at Login")).font(.system(size: 13, weight: .semibold))
                        Text(approval ? tr("请在系统设置中允许 BarPin 登录时启动。", "Allow BarPin in System Settings.")
                                      : tr("登录 Mac 后仅显示菜单栏图标", "Show only the menu bar icon after login."))
                            .font(.system(size: 11.5)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle(tr("开机自启动", "Launch at Login"), isOn: Binding(
                        get: { model.loginStatus == .enabled }, set: model.setLaunchAtLogin
                    )).labelsHidden().toggleStyle(.switch).disabled(approval)
                }
                if approval {
                    Divider()
                    HStack {
                        Button(tr("取消请求", "Cancel Request")) { model.setLaunchAtLogin(false) }
                        Spacer()
                        Button(tr("打开登录项设置…", "Open Login Items…")) {
                            SMAppService.openSystemSettingsLoginItems()
                        }
                    }.controlSize(.small)
                }
            }.padding(15))
            HStack(spacing: 10) {
                Text(tr("退出后仍保留应用规则", "Rules persist after quitting")).foregroundStyle(.secondary)
                Spacer()
                Button(tr("关于 BarPin", "About BarPin")) { NSApp.orderFrontStandardAboutPanel(nil) }
                Divider().frame(height: 11)
                Button(tr("退出 BarPin", "Quit BarPin")) { NSApp.terminate(nil) }.keyboardShortcut("q")
            }.buttonStyle(.plain).font(.system(size: 11.5)).padding(.horizontal, 19).frame(height: 46)
        }
    }
}
