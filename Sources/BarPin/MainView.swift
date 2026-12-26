import SwiftUI
import BarPinCore

struct MainView: View {
    @ObservedObject var model: Model
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var displayContrast
    @FocusState private var searching: Bool

    private var dark: Bool { scheme == .dark }

    var body: some View {
        VStack(spacing: 0) {
            header
            toolbar
            let entries = model.filtered
            if entries.isEmpty {
                placeholder
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(entries) { app in
                            appRow(app)
                            if app.id != entries.last?.id { Divider().padding(.leading, 75).padding(.trailing, 18) }
                        }
                    }
                    .background {
                        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
                        let color = Color(white: dark ? 0.12 : 1)
                        shape.fill(color.opacity(opaque || displayContrast == .increased ? 1 : 0.86))
                            .overlay(shape.strokeBorder(.white.opacity(dark ? 0.18 : 0.95), lineWidth: 1))
                            .shadow(color: .black.opacity(dark ? 0.20 : 0.065), radius: 5, y: 1)
                    }
                    .padding(.horizontal, 22).padding(.vertical, 6)
                }
            }
            footer
        }
        .frame(minWidth: 610, idealWidth: 680, minHeight: 400, idealHeight: 528)
        .ignoresSafeArea()
        .background(WindowLight())
        .tint(dark ? .white : .black)
        .overlay {
            if model.targeted {
                RoundedRectangle(cornerRadius: 22).fill(.primary.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.primary, lineWidth: 2)).padding(6)
                    .allowsHitTesting(false)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !urls.isEmpty else { return false }
            model.add(urls)
            return true
        } isTargeted: { model.targeted = $0 }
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
        HStack(spacing: 11) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 60, height: 60)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("BarPin").font(.system(size: 27, weight: .bold, design: .rounded))
                Text(tr("全屏菜单栏", "Full-screen menu bar"))
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: model.choose) {
                HStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 14, weight: .semibold))
                    Text(tr("添加应用", "Add apps")).font(.system(size: 13, weight: .semibold))
                }
                .padding(.horizontal, 20).frame(height: 38)
                .foregroundStyle(dark ? .black : .white)
                .background(InkCapsule()).contentShape(Capsule())
            }
            .buttonStyle(SpringButton()).keyboardShortcut("o").help(tr("添加应用", "Add apps") + "  ⌘O")
        }.padding(.leading, 20).padding(.trailing, 24).padding(.top, 33).padding(.bottom, 18)
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 9) {
                Button { searching = true } label: {
                    Image(systemName: "magnifyingglass").font(.system(size: 14, weight: .medium))
                }.buttonStyle(.plain).keyboardShortcut("f").accessibilityLabel(tr("搜索", "Search"))
                TextField("", text: $model.search,
                          prompt: Text(tr("搜索应用或标识符", "Search apps or bundle IDs")).foregroundColor(.primary.opacity(0.63)))
                    .accessibilityLabel(tr("搜索应用或标识符", "Search apps or bundle IDs"))
                    .textFieldStyle(.plain).focused($searching)
                if !model.search.isEmpty {
                    Button { model.search = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel(tr("清除", "Clear"))
                } else {
                    Text("⌘F").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 15).frame(height: 37)
            .barGlass(interactive: false)
            Menu {
                if model.running.isEmpty { Text(tr("暂无可添加的应用", "No other running apps")) }
                ForEach(model.running, id: \.self) { url in
                    Button(url.deletingPathExtension().lastPathComponent) { model.add([url]) }
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "square.stack.3d.up")
                    Text(tr("运行中的应用", "Running apps"))
                }.font(.system(size: 13, weight: .medium))
                    .contentShape(Capsule())
            }.menuStyle(.borderlessButton).menuIndicator(.visible).fixedSize()
                .padding(.horizontal, 12).frame(height: 37).contentShape(Capsule()).barGlass()
            .help(tr("从正在运行的应用中添加", "Add a running app"))
        }.padding(.horizontal, 23).padding(.bottom, 10)
    }

    private var placeholder: some View {
        VStack(spacing: 10) {
            Image(systemName: model.entries.isEmpty ? "plus.app" : "magnifyingglass")
                .font(.system(size: 36, weight: .light)).foregroundStyle(.primary)
            Text(model.entries.isEmpty ? tr("拖入应用，设置全屏规则", "Drop apps here to get started")
                 : tr("没有匹配的应用", "No matching apps")).font(.headline)
            if model.entries.isEmpty {
                Text(tr("也可以点击「添加应用」一次选择多个应用。", "Or use Add apps to select several at once."))
                    .foregroundStyle(.secondary)
            } else { Button(tr("清除搜索", "Clear search")) { model.search = "" } }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.secondary.opacity(0.35),
                     style: StrokeStyle(lineWidth: 1, dash: [5, 4]))).padding(.horizontal, 22)
    }

    private func appRow(_ app: Entry) -> some View {
        HStack(spacing: 13) {
            Image(nsImage: app.icon).resizable().aspectRatio(contentMode: .fit).frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.system(size: 14, weight: .semibold)).lineLimit(1).truncationMode(.middle)
                Group {
                    if app.url == nil {
                        Text(tr("未找到应用", "App not found"))
                    } else if app.pending {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise").accessibilityHidden(true)
                            Text(tr("退出并重开后生效", "Quit and reopen to apply"))
                        }
                    } else {
                        Text(app.id.value)
                    }
                }.font(.system(size: 11.5)).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }.help(app.id.value)
            Spacer(minLength: 0)
            if let rule = app.rule {
                RuleControl(app: app.name, selection: rule) { model.change(app, to: $0) }
            } else {
                Label(tr("无法读取偏好设置", "Cannot read preference"), systemImage: "exclamationmark.triangle")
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
                Image(systemName: "ellipsis").font(.system(size: 14, weight: .bold))
                    .frame(width: 25, height: 30).contentShape(Rectangle())
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel(tr("更多选项", "More options") + " " + app.name)
        }.padding(.horizontal, 18).frame(height: 74)
    }

    private var footer: some View {
        HStack(spacing: 9) {
            Image(systemName: "menubar.rectangle").font(.system(size: 15))
            Text(tr("系统默认", "System default"))
            Text(model.global.label).fontWeight(.semibold)
            Spacer()
            Button { model.refresh() } label: {
                Image(systemName: "arrow.clockwise").frame(width: 32, height: 32).contentShape(Circle())
            }.buttonStyle(.plain).barGlass().help(tr("刷新", "Refresh") + "  ⌘R").keyboardShortcut("r")
                .accessibilityLabel(tr("刷新", "Refresh"))
            Menu {
                Text(tr("退出 BarPin 后规则仍会保留", "Rules persist after quitting BarPin"))
                Divider()
                Button(tr("关于 BarPin", "About BarPin")) { NSApp.orderFrontStandardAboutPanel(nil) }
                Button(tr("退出 BarPin", "Quit BarPin")) { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: {
                Image(systemName: "gearshape").font(.system(size: 15)).frame(width: 32, height: 32)
                    .contentShape(Circle())
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .frame(width: 32, height: 32).contentShape(Circle()).barGlass()
                .accessibilityLabel(tr("设置", "Settings"))
        }.font(.system(size: 12)).padding(.horizontal, 26).frame(height: 52).padding(.bottom, 6)
    }
}
